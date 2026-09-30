// People ↔ loans on a real Hive store (temp dir): linking, per-person
// balances, repayments, merge, assign, delete, backup and persistence.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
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
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: DateTime(2026, 3, 1),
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
}
