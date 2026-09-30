// Editing and deleting transactions on a real Hive store.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_details_sheet.dart';

TransactionModel _tx(
  String id,
  TransactionType type,
  int amount, {
  String? from,
  String? to,
  String? related,
  String? person,
  String? gameya,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: DateTime(2026, 3, 1),
  createdAt: DateTime(2026, 3, 1),
  fromAccountId: from,
  toAccountId: to,
  relatedTransactionId: related,
  personId: person,
  gameyaId: gameya,
);

Future<void> _run(TransactionsBloc bloc, TransactionsEvent e) async {
  final done = bloc.stream
      .firstWhere((s) => s is TransactionsLoaded || s is TransactionsError)
      .timeout(const Duration(seconds: 5));
  bloc.add(e);
  expect(await done, isA<TransactionsLoaded>());
}

void main() {
  late Directory dir;
  late TransactionsBloc bloc;
  TransactionRepository txRepo() => locator<TransactionRepository>();
  int bal(String id) => locator<AccountingService>().getAccountBalance(id);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('home_widget'),
          (call) async => null,
        );
    dir = await Directory.systemTemp.createTemp('mo7spa_editdel_');
    await locator.reset();
    Hive.init(dir.path);
    await setupAccounting(locator);
    await initAccountingRepositories();
    await locator<AccountRepository>().add(
      AccountModel(
        id: 'cash',
        name: 'Cash',
        initialBalance: 100000,
        currency: 'EGP',
        createdAt: DateTime(2026, 1, 1),
      ),
    );
    bloc = locator<TransactionsBloc>();
  });

  tearDownAll(() async {
    await bloc.close();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test(
    'update changes the stored transaction and the derived balance',
    () async {
      await txRepo().add(_tx('p1', TransactionType.pay, 30000, from: 'cash'));
      expect(bal('cash'), 70000);

      final edited = txRepo().get('p1')!.copyWith(amount: 45000, note: 'fixed');
      await _run(bloc, UpdateTransaction(edited));

      expect(txRepo().get('p1')!.amount, 45000);
      expect(txRepo().get('p1')!.note, 'fixed');
      expect(txRepo().getAll().length, 1, reason: 'replaced, not duplicated');
      expect(bal('cash'), 55000);

      // Move it to income instead: balance follows.
      final asGain = _tx('p1', TransactionType.gain, 45000, to: 'cash');
      await _run(bloc, UpdateTransaction(asGain));
      expect(bal('cash'), 145000);
    },
  );

  test('delete removes it and the balance goes back', () async {
    await _run(bloc, const DeleteTransaction('p1'));
    expect(txRepo().get('p1'), isNull);
    expect(bal('cash'), 100000);
  });

  test('deleting a loan also deletes its repayments and offsets', () async {
    await txRepo().add(
      _tx('L', TransactionType.giveLoan, 50000, from: 'cash', person: 'x'),
    );
    await txRepo().add(
      _tx(
        'r1',
        TransactionType.collectLoan,
        10000,
        to: 'cash',
        related: 'L',
        person: 'x',
      ),
    );
    await txRepo().add(
      _tx('o1', TransactionType.loanOffset, 5000, related: 'L', person: 'x'),
    );
    await txRepo().add(_tx('keep', TransactionType.gain, 1000, to: 'cash'));
    expect(bal('cash'), 100000 - 50000 + 10000 + 1000);

    await _run(bloc, const DeleteTransaction('L'));
    expect(txRepo().getAll().map((t) => t.id), ['keep']);
    expect(bal('cash'), 101000);
    await _run(bloc, const DeleteTransaction('keep'));
  });

  test('deleting only a repayment reopens the loan', () async {
    await txRepo().add(_tx('L2', TransactionType.getLoan, 20000, to: 'cash'));
    await txRepo().add(
      _tx('r2', TransactionType.repayLoan, 20000, from: 'cash', related: 'L2'),
    );
    await _run(bloc, const DeleteTransaction('r2'));
    expect(txRepo().get('L2'), isNotNull);
    expect(
      txRepo().getAll().where((t) => t.relatedTransactionId == 'L2'),
      isEmpty,
    );
    await _run(bloc, const DeleteTransaction('L2'));
  });

  test('changing a loan person moves its repayments with it', () async {
    await txRepo().add(
      _tx('L3', TransactionType.giveLoan, 9000, from: 'cash', person: 'a'),
    );
    await txRepo().add(
      _tx(
        'r3',
        TransactionType.collectLoan,
        1000,
        to: 'cash',
        related: 'L3',
        person: 'a',
      ),
    );
    await _run(
      bloc,
      UpdateTransaction(txRepo().get('L3')!.copyWith(personId: 'b')),
    );
    expect(txRepo().get('L3')!.personId, 'b');
    expect(txRepo().get('r3')!.personId, 'b');
    await _run(bloc, const DeleteTransaction('L3'));
  });

  test('gameya income edit/delete keeps receivedAmount in step', () async {
    final repo = locator<GameyaRepository>();
    await repo.add(
      GameyaModel(
        id: 'g',
        name: 'G',
        totalAmount: 100000,
        durationMonths: 10,
        startDate: DateTime(2026, 1, 1),
        createdAt: DateTime(2026, 1, 1),
        receivedAmount: 30000,
      ),
    );
    await txRepo().add(
      _tx('gi', TransactionType.gameyaIncome, 30000, to: 'cash', gameya: 'g'),
    );

    await _run(
      bloc,
      UpdateTransaction(txRepo().get('gi')!.copyWith(amount: 50000)),
    );
    expect(repo.get('g')!.receivedAmount, 50000);

    await _run(bloc, const DeleteTransaction('gi'));
    expect(repo.get('g')!.receivedAmount, isNull);
  });

  test('which transactions the form can edit', () {
    expect(isTransactionEditable(_tx('a', TransactionType.pay, 1)), isTrue);
    expect(
      isTransactionEditable(_tx('a', TransactionType.repayLoan, 1)),
      isTrue,
    );
    expect(
      isTransactionEditable(_tx('a', TransactionType.loanOffset, 1)),
      isFalse,
    );
    expect(
      isTransactionEditable(_tx('a', TransactionType.gameyaPayment, 1)),
      isFalse,
    );
    expect(
      isTransactionEditable(_tx('a', TransactionType.accountToPoolTransfer, 1)),
      isFalse,
    );
  });

  test(
    'widget background balance == app balance (pool withdraw fee, splits)',
    () async {
      final pool = TransactionModel(
        id: 'pw',
        type: TransactionType.poolToAccountTransfer,
        amount: 10000,
        expenseAmount: 300,
        poolId: 'pool',
        date: DateTime(2026, 3, 2),
        createdAt: DateTime(2026, 3, 2),
        toAccountId: 'cash',
      );
      await txRepo().add(pool);
      await txRepo().add(_tx('pp', TransactionType.pay, 2500, from: 'cash'));

      final all = txRepo().getAll();
      expect(
        AccountingService.balanceFromLedger('cash', 100000, all),
        bal('cash'),
      );
      // Fee is charged to the pool only: the account receives the full 100.00.
      expect(bal('cash'), 100000 + 10000 - 2500);
      await _run(bloc, const DeleteTransaction('pw'));
      await _run(bloc, const DeleteTransaction('pp'));
    },
  );
}
