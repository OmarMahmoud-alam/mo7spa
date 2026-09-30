import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';

class MockAccountRepository extends Mock implements AccountRepository {}

class MockAccountingService extends Mock implements AccountingService {}

class MockTransactionRepository extends Mock implements TransactionRepository {}

class MockGameyaRepository extends Mock implements GameyaRepository {}

class MockStorage extends Mock implements StorageService {}

TransactionModel _tx(
  String id,
  TransactionType type, {
  String? from,
  String? to,
  String? related,
  List<TransactionSplit>? fromSplits,
  List<TransactionSplit>? toSplits,
}) => TransactionModel(
  id: id,
  type: type,
  amount: 100,
  date: DateTime(2024, 1, 1),
  createdAt: DateTime(2024, 1, 1),
  fromAccountId: from,
  toAccountId: to,
  relatedTransactionId: related,
  fromSplits: fromSplits,
  toSplits: toSplits,
);

class FakeGameya extends Fake implements GameyaModel {}

void main() {
  setUpAll(() => registerFallbackValue(FakeGameya()));
  late MockAccountRepository repo;
  late MockAccountingService service;
  late MockTransactionRepository txRepo;
  late MockGameyaRepository gameyaRepo;
  final acc = AccountModel(
    id: 'a1',
    name: 'Cash',
    initialBalance: 100,
    currency: 'EGP',
    createdAt: DateTime(2024, 1, 1),
  );

  setUp(() {
    repo = MockAccountRepository();
    service = MockAccountingService();
    txRepo = MockTransactionRepository();
    gameyaRepo = MockGameyaRepository();
    when(() => gameyaRepo.getAll()).thenReturn([]);
    when(() => repo.getAll()).thenReturn([acc]);
    when(() => service.getAccountBalance('a1')).thenReturn(250);
    when(() => repo.add(acc)).thenAnswer((_) async {});
    when(() => repo.update('a1', acc)).thenAnswer((_) async {});
    when(() => repo.delete('a1')).thenAnswer((_) async {});
    when(() => txRepo.getAll()).thenReturn([]);
    when(() => txRepo.delete(any())).thenAnswer((_) async {});
  });

  AccountsBloc build() => AccountsBloc(
    accountRepo: repo,
    accountingService: service,
    transactionRepo: txRepo,
    gameyaRepo: gameyaRepo,
  );

  blocTest<AccountsBloc, AccountsState>(
    'LoadAccounts emits Loading then Loaded with balances',
    build: build,
    act: (b) => b.add(LoadAccounts()),
    expect: () => [
      AccountsLoading(),
      AccountsLoaded([acc], const {'a1': 250}),
    ],
  );

  blocTest<AccountsBloc, AccountsState>(
    'LoadAccounts failure emits Error',
    setUp: () => when(() => repo.getAll()).thenThrow(Exception('x')),
    build: build,
    act: (b) => b.add(LoadAccounts()),
    expect: () => [AccountsLoading(), isA<AccountsError>()],
  );

  blocTest<AccountsBloc, AccountsState>(
    'CreateAccount adds to repo then reloads',
    build: build,
    act: (b) => b.add(CreateAccount(acc)),
    expect: () => [AccountsLoading(), isA<AccountsLoaded>()],
    verify: (_) => verify(() => repo.add(acc)).called(1),
  );

  blocTest<AccountsBloc, AccountsState>(
    'UpdateAccount updates repo then reloads',
    build: build,
    act: (b) => b.add(UpdateAccount(acc)),
    expect: () => [AccountsLoading(), isA<AccountsLoaded>()],
    verify: (_) => verify(() => repo.update('a1', acc)).called(1),
  );

  blocTest<AccountsBloc, AccountsState>(
    'DeleteAccount deletes from repo then reloads',
    build: build,
    act: (b) => b.add(const DeleteAccount('a1')),
    expect: () => [AccountsLoading(), isA<AccountsLoaded>()],
    verify: (_) {
      verify(() => repo.delete('a1')).called(1);
      verifyNever(() => txRepo.delete(any()));
    },
  );

  blocTest<AccountsBloc, AccountsState>(
    'DeleteAccount cascades to direct, split and linked transactions',
    setUp: () => when(() => txRepo.getAll()).thenReturn([
      _tx('direct_from', TransactionType.pay, from: 'a1'),
      _tx('direct_to', TransactionType.gain, to: 'a1'),
      _tx(
        'split_from',
        TransactionType.pay,
        fromSplits: const [
          TransactionSplit(accountId: 'a2', amount: 50),
          TransactionSplit(accountId: 'a1', amount: 50),
        ],
      ),
      _tx(
        'split_to',
        TransactionType.accountTransfer,
        from: 'a2',
        toSplits: const [TransactionSplit(accountId: 'a1', amount: 100)],
      ),
      _tx('loan', TransactionType.giveLoan, from: 'a1'),
      // Collected into another account, but linked to a removed loan.
      _tx('collect', TransactionType.collectLoan, to: 'a2', related: 'loan'),
      // Unrelated.
      _tx('other', TransactionType.pay, from: 'a2'),
      _tx('other_loan', TransactionType.giveLoan, from: 'a2'),
      _tx(
        'other_collect',
        TransactionType.collectLoan,
        to: 'a2',
        related: 'other_loan',
      ),
    ]),
    build: build,
    act: (b) => b.add(const DeleteAccount('a1')),
    expect: () => [AccountsLoading(), isA<AccountsLoaded>()],
    verify: (_) {
      for (final id in [
        'direct_from',
        'direct_to',
        'split_from',
        'split_to',
        'loan',
        'collect',
      ]) {
        verify(() => txRepo.delete(id)).called(1);
      }
      verifyNever(() => txRepo.delete('other'));
      verifyNever(() => txRepo.delete('other_loan'));
      verifyNever(() => txRepo.delete('other_collect'));
      verify(() => repo.delete('a1')).called(1);
    },
  );

  blocTest<AccountsBloc, AccountsState>(
    'DeleteAccount fixes gameyas: refunds received income, clears default account',
    setUp: () {
      final income = TransactionModel(
        id: 'gi',
        type: TransactionType.gameyaIncome,
        amount: 300,
        date: DateTime(2024, 1, 1),
        createdAt: DateTime(2024, 1, 1),
        toAccountId: 'a1',
        gameyaId: 'g1',
      );
      when(() => txRepo.getAll()).thenReturn([income]);
      final g = GameyaModel(
        id: 'g1',
        name: 'G',
        totalAmount: 1000,
        durationMonths: 10,
        startDate: DateTime(2024, 1, 1),
        createdAt: DateTime(2024, 1, 1),
        receivedAmount: 500,
        accountId: 'a1',
      );
      when(() => gameyaRepo.getAll()).thenReturn([g]);
      when(() => gameyaRepo.update(any(), any())).thenAnswer((_) async {});
    },
    build: build,
    act: (b) => b.add(const DeleteAccount('a1')),
    verify: (_) {
      final g =
          verify(() => gameyaRepo.update('g1', captureAny())).captured.single
              as GameyaModel;
      expect(g.receivedAmount, 200);
      expect(g.accountId, isNull);
      verify(() => txRepo.delete('gi')).called(1);
    },
  );

  test(
    'DeleteAccount cleans defaults, favorites and fee rules of the account',
    () async {
      final storage = MockStorage();
      final saved = <String, dynamic>{};
      when(
        () => storage.getData(key: 'default_pay_account_id'),
      ).thenAnswer((_) async => 'a1');
      when(
        () => storage.getData(key: 'default_gain_account_id'),
      ).thenAnswer((_) async => 'other');
      when(() => storage.getData(key: 'favorite_transfers')).thenAnswer(
        (_) async => [
          {'from': 'a1', 'to': 'b'},
          {'from': 'b', 'to': 'c'},
        ],
      );
      when(() => storage.getData(key: 'account_fees')).thenAnswer(
        (_) async => {
          'a1_4': {'amount': '5'},
          'b_4': {'amount': '1'},
        },
      );
      when(() => storage.deleteData(key: any(named: 'key'))).thenAnswer((
        i,
      ) async {
        saved[i.namedArguments[#key] as String] = null;
      });
      when(
        () => storage.saveData(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((i) async {
        saved[i.namedArguments[#key] as String] = i.namedArguments[#value];
      });

      final bloc = AccountsBloc(
        accountRepo: repo,
        accountingService: service,
        transactionRepo: txRepo,
        gameyaRepo: gameyaRepo,
        storage: storage,
      );
      bloc.add(const DeleteAccount('a1'));
      await bloc.stream.firstWhere((s) => s is AccountsLoaded);

      expect(saved.containsKey('default_pay_account_id'), isTrue);
      expect(saved['default_pay_account_id'], isNull);
      expect(
        saved.containsKey('default_gain_account_id'),
        isFalse,
        reason: 'other account untouched',
      );
      expect(saved['favorite_transfers'], [
        {'from': 'b', 'to': 'c'},
      ]);
      expect((saved['account_fees'] as Map).keys, ['b_4']);
      await bloc.close();
    },
  );

  blocTest<AccountsBloc, AccountsState>(
    'DeleteAccount failure emits Error and keeps the account',
    setUp: () => when(() => txRepo.getAll()).thenThrow(Exception('x')),
    build: build,
    act: (b) => b.add(const DeleteAccount('a1')),
    expect: () => [isA<AccountsError>()],
    verify: (b) {
      expect(
        (b.state as AccountsError).message,
        startsWith('Failed to delete account:'),
      );
      verifyNever(() => repo.delete('a1'));
    },
  );

  blocTest<AccountsBloc, AccountsState>(
    'CreateAccount failure emits Error with prefix',
    setUp: () => when(() => repo.add(acc)).thenThrow(Exception('x')),
    build: build,
    act: (b) => b.add(CreateAccount(acc)),
    expect: () => [isA<AccountsError>()],
    verify: (b) => expect(
      (b.state as AccountsError).message,
      startsWith('Failed to create account:'),
    ),
  );

  test('getAll returns repository accounts', () {
    expect(build().getAll(), [acc]);
  });
}
