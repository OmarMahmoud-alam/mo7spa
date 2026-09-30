// People ↔ loans on a real Hive store (temp dir): linking, per-person
// balances, repayments, merge, assign, delete, backup and persistence.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

TransactionModel _tx(
  String id,
  TransactionType type,
  int amount, {
  String? person,
  String? related,
  DateTime? date,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: date ?? DateTime(2026, 3, 1),
  createdAt: DateTime(2026, 3, 1),
  fromAccountId:
      type == TransactionType.giveLoan || type == TransactionType.repayLoan
      ? 'cash'
      : null,
  toAccountId:
      type == TransactionType.getLoan || type == TransactionType.collectLoan
      ? 'cash'
      : null,
  personId: person,
  relatedTransactionId: related,
);

Future<void> _settle(TransactionsBloc bloc, TransactionsEvent e) async {
  final done = bloc.stream
      .firstWhere((s) => s is TransactionsLoaded || s is TransactionsError)
      .timeout(const Duration(seconds: 5));
  bloc.add(e);
  expect(await done, isA<TransactionsLoaded>());
}

void main() {
  late Directory dir;
  TransactionRepository txRepo() => locator<TransactionRepository>();
  String idOf(String name) => (locator<PeopleCubit>()..load()).state
      .firstWhere((p) => p.name == name)
      .id;

  Future<void> boot({bool reopen = false}) async {
    await locator.reset();
    Hive.init(dir.path);
    await setupAccounting(locator);
    if (!reopen) {
      await initAccountingRepositories();
    } else {
      await locator<TransactionRepository>().init();
      await locator<PersonRepository>().init();
    }
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('home_widget'),
          (call) async => null,
        );
    dir = await Directory.systemTemp.createTemp('mo7spa_people_');
    await boot();
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('person summary: owes me, I owe, net, repayments reduce', () async {
    final people = locator<PeopleCubit>();
    final ahmed = await people.add('Ahmed', phone: '0100');
    final mona = await people.add('Mona');
    expect(people.state.map((p) => p.name), ['Ahmed', 'Mona']);
    expect(ahmed.phone, '0100');

    // Ahmed: I gave 1000 + 500, I took 300 -> net he owes me 1200.
    for (final t in [
      _tx('g1', TransactionType.giveLoan, 100000, person: ahmed.id),
      _tx('g2', TransactionType.giveLoan, 50000, person: ahmed.id),
      _tx('t1', TransactionType.getLoan, 30000, person: ahmed.id),
      _tx('m1', TransactionType.getLoan, 20000, person: mona.id),
      _tx('x1', TransactionType.giveLoan, 99900), // unlinked
    ]) {
      await txRepo().add(t);
    }

    var s = personLoanSummary(ahmed.id, txRepo().getAll());
    expect(s.owedToMe, 150000);
    expect(s.iOwe, 30000);
    expect(s.net, 120000);
    expect(s.loans.length, 3);

    // He pays back 400 of g1; I repay all of t1.
    await txRepo().add(
      _tx(
        'c1',
        TransactionType.collectLoan,
        40000,
        person: ahmed.id,
        related: 'g1',
      ),
    );
    await txRepo().add(
      _tx(
        'r1',
        TransactionType.repayLoan,
        30000,
        person: ahmed.id,
        related: 't1',
      ),
    );
    s = personLoanSummary(ahmed.id, txRepo().getAll());
    expect(s.owedToMe, 110000);
    expect(s.iOwe, 0);
    expect(s.net, 110000);
    expect(s.loans.length, 3, reason: 'settled loans are still listed');

    expect(personLoanSummary(mona.id, txRepo().getAll()).net, -20000);
  });

  test('assign an existing loan (and its repayments) to a person', () async {
    final bloc = locator<TransactionsBloc>();
    final monaId = idOf('Mona');
    await txRepo().add(
      _tx('xr', TransactionType.collectLoan, 9900, related: 'x1'),
    );

    await _settle(
      bloc,
      AssignLoansToPerson(loanIds: const ['x1'], personId: monaId),
    );
    expect(txRepo().get('x1')!.personId, monaId);
    expect(txRepo().get('xr')!.personId, monaId);
    // 999 - 99 = 900 owed to me, minus 200 I owe her.
    expect(personLoanSummary(monaId, txRepo().getAll()).net, 70000);

    await _settle(
      bloc,
      const AssignLoansToPerson(loanIds: ['x1'], personId: null),
    );
    expect(txRepo().get('x1')!.personId, isNull);
    expect(txRepo().get('xr')!.personId, isNull);
    await bloc.close();
  });

  test('merge keeps the person only when all loans share it', () async {
    final bloc = locator<TransactionsBloc>();
    final ahmedId = idOf('Ahmed');

    await _settle(bloc, const MergeLoans(loanIds: ['g1', 'g2'], newTitle: 'A'));
    final merged = txRepo().getAll().firstWhere((t) => t.loanTitle == 'A');
    expect(merged.personId, ahmedId);
    expect(txRepo().get('c1')!.relatedTransactionId, merged.id);
    expect(personLoanSummary(ahmedId, txRepo().getAll()).owedToMe, 110000);

    await txRepo().add(_tx('y1', TransactionType.giveLoan, 100));
    await _settle(bloc, MergeLoans(loanIds: [merged.id, 'y1'], newTitle: 'B'));
    final mixed = txRepo().getAll().firstWhere((t) => t.loanTitle == 'B');
    expect(mixed.personId, isNull);

    // Link it back to Ahmed for the next tests (110000 + 100).
    await _settle(
      bloc,
      AssignLoansToPerson(loanIds: [mixed.id], personId: ahmedId),
    );
    expect(personLoanSummary(ahmedId, txRepo().getAll()).net, 110100);
    await bloc.close();
  });

  test('backup includes people and personId; data survives reopen', () async {
    final json = await locator<BackupService>().createBackupJson();
    final people = (json['people'] as List).cast<Map<String, dynamic>>();
    expect(people.map((p) => PersonModel.fromJson(p).name).toSet(), {
      'Ahmed',
      'Mona',
    });
    expect(
      (json['transactions'] as List).any((t) => t['personId'] != null),
      isTrue,
    );

    Map<String, int> nets() => {
      for (final p in locator<PersonRepository>().getAll())
        p.name: personLoanSummary(p.id, txRepo().getAll()).net,
    };
    final before = nets();
    await Hive.close();
    await boot(reopen: true);
    expect(nets(), before);
    expect(nets(), {'Ahmed': 110100, 'Mona': -20000});
  });

  test('deleting a person unlinks their loans but keeps them', () async {
    final people = locator<PeopleCubit>()..load();
    final ahmedId = idOf('Ahmed');
    final count = txRepo().getAll().length;

    await people.delete(ahmedId);
    expect(people.state.map((p) => p.name), ['Mona']);
    expect(txRepo().getAll().length, count);
    expect(txRepo().getAll().where((t) => t.personId == ahmedId), isEmpty);
  });

  group('netting (مقاصة)', () {
    Future<void> reset() async {
      await Hive.close();
      await dir.delete(recursive: true);
      await dir.create();
      await boot(reopen: true);
    }

    test('mixed directions: offsets, merges leftover, no cash moves', () async {
      await reset();
      final p = await locator<PeopleCubit>().add('Sami');
      // gave 1000 (old) + 500, took 300 + 200  -> owed 1500, owe 500, net +1000
      final loans = [
        _tx(
          'g1',
          TransactionType.giveLoan,
          100000,
          person: p.id,
          date: DateTime(2026, 1, 1),
        ),
        _tx(
          'g2',
          TransactionType.giveLoan,
          50000,
          person: p.id,
          date: DateTime(2026, 2, 1),
        ),
        _tx(
          't1',
          TransactionType.getLoan,
          30000,
          person: p.id,
          date: DateTime(2026, 1, 5),
        ),
        _tx(
          't2',
          TransactionType.getLoan,
          20000,
          person: p.id,
          date: DateTime(2026, 2, 5),
        ),
      ];
      for (final l in loans) {
        await txRepo().add(l);
      }
      // A partial collection already happened on g1 (200).
      await txRepo().add(
        _tx(
          'c0',
          TransactionType.collectLoan,
          20000,
          person: p.id,
          related: 'g1',
        ),
      );

      final preview = previewNetting(loans, txRepo().getAll());
      expect(preview.owedToMe, 130000); // 800 + 500
      expect(preview.iOwe, 50000);
      expect(preview.offset, 50000);
      expect(preview.resultNet, 80000);
      // Oldest-first: g1 (800) absorbs all 500 -> both g1 and g2 stay open.
      expect(preview.openAfter, 2);
      expect(preview.willMerge, isTrue);

      final bloc = locator<TransactionsBloc>();
      final cashBefore = txRepo()
          .getAll()
          .where((t) => t.type != TransactionType.loanOffset)
          .length;
      await _settle(
        bloc,
        NetLoans(loanIds: ['g1', 'g2', 't1', 't2'], title: 'Merged'),
      );
      final all = txRepo().getAll();

      // Two offset txs on the taken side (300 + 200) and one on g1 (500) -> then merge.
      final offsets = all.where((t) => t.type == TransactionType.loanOffset);
      expect(
        offsets.fold<int>(0, (s, t) => s + t.amount),
        100000,
        reason: '500 on each side',
      );
      expect(
        offsets.every((t) => t.fromAccountId == null && t.toAccountId == null),
        isTrue,
      );
      expect(
        all.where((t) => t.type != TransactionType.loanOffset).length,
        lessThan(cashBefore + 1),
        reason: 'no new cash transactions',
      );

      final s = personLoanSummary(p.id, all);
      expect(s.iOwe, 0);
      expect(s.owedToMe, 80000);
      expect(s.net, 80000);
      final open = s.loans
          .where((l) => calculateRemaining(l, all) > 0)
          .toList();
      expect(open.length, 1);
      expect(open.single.loanTitle, 'Merged');
      expect(open.single.type, TransactionType.giveLoan);
      expect(open.single.personId, p.id);

      // Offsets are neither income nor expense.
      const calc = AnalysisCalculator();
      expect(calc.totals(offsets.toList()), (0, 0));
      await bloc.close();
    });

    test('equal sides settle completely', () async {
      await reset();
      final p = await locator<PeopleCubit>().add('Nour');
      await txRepo().add(
        _tx('a', TransactionType.giveLoan, 40000, person: p.id),
      );
      await txRepo().add(
        _tx('b', TransactionType.getLoan, 40000, person: p.id),
      );
      final bloc = locator<TransactionsBloc>();
      await _settle(bloc, const NetLoans(loanIds: ['a', 'b'], title: 'x'));
      final s = personLoanSummary(p.id, txRepo().getAll());
      expect(s.net, 0);
      expect(s.owedToMe, 0);
      expect(s.iOwe, 0);
      await bloc.close();
    });

    test('same direction only merges (no offsets)', () async {
      await reset();
      final p = await locator<PeopleCubit>().add('Lina');
      await txRepo().add(
        _tx('a', TransactionType.getLoan, 10000, person: p.id),
      );
      await txRepo().add(
        _tx('b', TransactionType.getLoan, 25000, person: p.id),
      );
      final bloc = locator<TransactionsBloc>();
      await _settle(bloc, const NetLoans(loanIds: ['a', 'b'], title: 'M'));
      final all = txRepo().getAll();
      expect(all.where((t) => t.type == TransactionType.loanOffset), isEmpty);
      final s = personLoanSummary(p.id, all);
      expect(s.iOwe, 35000);
      expect(s.loans.length, 1);
      await bloc.close();
    });
  });
}
