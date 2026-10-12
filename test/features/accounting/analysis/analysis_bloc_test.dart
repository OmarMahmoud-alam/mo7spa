import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

class MockCategoryRepository extends Mock implements CategoryRepository {}

class MockAccountRepository extends Mock implements AccountRepository {}

class MockAccountingService extends Mock implements AccountingService {}

// Fixed 3-day window: 2024-01-01 .. 2024-01-03 (end of day).
final _start = DateTime(2024, 1, 1);
final _end = DateTime(2024, 1, 3, 23, 59);
final _created = DateTime(2023, 1, 1);

TransactionModel _tx(
  String id,
  TransactionType type,
  int amount,
  DateTime date, {
  String? from,
  String? to,
  String? cat,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: date,
  createdAt: _created,
  fromAccountId: from,
  toAccountId: to,
  categoryId: cat,
);

final _accounts = [
  AccountModel(
    id: 'a1',
    name: 'Cash',
    initialBalance: 1000,
    currency: 'EGP',
    createdAt: _created,
    color: 1,
  ),
  AccountModel(
    id: 'a2',
    name: 'Bank',
    initialBalance: 500,
    currency: 'EGP',
    createdAt: _created,
    color: 2,
  ),
];

const _categories = [
  CategoryModel(
    id: 'c1',
    name: 'Food',
    color: 0xFF111111,
    iconPoint: Icons.fastfood,
  ),
  CategoryModel(
    id: 'c2',
    name: 'Transport',
    color: 0xFF222222,
    iconPoint: Icons.commute,
  ),
];

final _transactions = [
  _tx('t1', TransactionType.gain, 5000, DateTime(2024, 1, 1, 12), to: 'a1'),
  _tx(
    't2',
    TransactionType.pay,
    1000,
    DateTime(2024, 1, 1, 13),
    from: 'a1',
    cat: 'c1',
  ),
  _tx(
    't3',
    TransactionType.pay,
    4000,
    DateTime(2024, 1, 2, 10),
    from: 'a2',
    cat: 'c2',
  ),
  _tx(
    't4',
    TransactionType.pay,
    2000,
    DateTime(2024, 1, 3, 9),
    from: 'a1',
    cat: 'c1',
  ),
  _tx(
    't5',
    TransactionType.accountTransfer,
    700,
    DateTime(2024, 1, 3, 10),
    from: 'a1',
    to: 'a2',
  ),
  // A loan: moves money but is neither income nor spending.
  _tx(
    't6',
    TransactionType.giveLoan,
    500,
    DateTime(2024, 1, 3, 11),
    from: 'a2',
  ),
  // Outside the date range, but counted in account balances.
  _tx(
    't7',
    TransactionType.pay,
    999,
    DateTime(2023, 12, 20),
    from: 'a1',
    cat: 'c1',
  ),
];

void main() {
  late MockTransactionRepository txRepo;
  late MockCategoryRepository catRepo;
  late MockAccountRepository accRepo;
  late MockAccountingService service;

  setUp(() {
    txRepo = MockTransactionRepository();
    catRepo = MockCategoryRepository();
    accRepo = MockAccountRepository();
    service = MockAccountingService();
    when(() => txRepo.getAll()).thenReturn(_transactions);
    when(() => catRepo.getAll()).thenReturn(_categories);
    when(() => accRepo.getAll()).thenReturn(_accounts);
    // Ledger balances over ALL transactions (t7 included):
    // a1: 1000 + 5000 - 1000 - 2000 - 700 - 999 = 1301
    // a2: 500 - 4000 + 700 - 500 = -3300
    when(() => service.getAccountBalance('a1')).thenReturn(1301);
    when(() => service.getAccountBalance('a2')).thenReturn(-3300);
  });

  AnalysisBloc build() => AnalysisBloc(
    transactionRepo: txRepo,
    categoryRepo: catRepo,
    accountRepo: accRepo,
    accountingService: service,
  );

  AnalysisLoaded loadedFor(AnalysisBloc bloc) => bloc.state as AnalysisLoaded;

  Future<AnalysisLoaded> load(AnalysisBloc bloc, [AnalysisEvent? extra]) async {
    bloc.add(LoadAnalysis(startDate: _start, endDate: _end));
    if (extra != null) bloc.add(extra);
    await bloc.stream.firstWhere(
      (s) => s is AnalysisLoaded || s is AnalysisError,
    );
    await Future<void>.delayed(Duration.zero);
    return loadedFor(bloc);
  }

  test('initial state is AnalysisInitial', () {
    expect(build().state, AnalysisInitial());
  });

  group('LoadAnalysis (no filters)', () {
    blocTest<AnalysisBloc, AnalysisState>(
      'emits Loading then Loaded with full calculations',
      build: build,
      act: (b) => b.add(LoadAnalysis(startDate: _start, endDate: _end)),
      expect: () => [AnalysisLoading(), isA<AnalysisLoaded>()],
      verify: (b) {
        final s = b.state as AnalysisLoaded;
        expect(s.startDate, _start);
        expect(s.endDate, _end);
        expect(s.categoryId, isNull);
        expect(s.accountId, isNull);
        expect(s.transactionType, isNull);

        // Totals: the transfer and the loan (t6) count as neither; t7 is
        // out of range.
        expect(s.totalIncome, 5000);
        expect(s.totalExpense, 7000);
        expect(s.netBalance, -2000);
        expect(s.transactionCount, 6);

        // Category breakdown sorted desc (the loan isn't spending).
        expect(s.categoryBreakdown.map((c) => c.categoryId), ['c2', 'c1']);
        expect(s.categoryBreakdown.map((c) => c.totalAmount), [4000, 3000]);
        expect(s.categoryBreakdown[0].name, 'Transport');
        expect(s.categoryBreakdown[0].color, 0xFF222222);
        expect(
          s.categoryBreakdown[0].percentage,
          closeTo(4000 / 7000 * 100, 1e-9),
        );
        expect(
          s.categoryBreakdown[1].percentage,
          closeTo(3000 / 7000 * 100, 1e-9),
        );
        expect(s.topCategories.map((c) => c.categoryId), ['c2', 'c1']);

        // Daily trend: one entry per day in range, ascending.
        expect(s.dailyTrend.length, 3);
        expect(s.dailyTrend.map((d) => d.date), [
          DateTime(2024, 1, 1),
          DateTime(2024, 1, 2),
          DateTime(2024, 1, 3),
        ]);
        expect(s.dailyTrend.map((d) => d.income), [5000, 0, 0]);
        expect(s.dailyTrend.map((d) => d.expense), [1000, 4000, 2000]);

        // Account balances come from AccountingService (ledger), sorted desc.
        expect(s.accountBalances.map((a) => a.accountId), ['a1', 'a2']);
        expect(s.accountBalances.map((a) => a.balance), [1301, -3300]);
        expect(s.accountBalances[0].name, 'Cash');
        expect(s.accountBalances[0].color, 1);
        verify(() => service.getAccountBalance('a1')).called(1);
        verify(() => service.getAccountBalance('a2')).called(1);

        // Spending stats.
        expect(s.averageDailySpending, 2333); // 7000 ~/ 3 days
        expect(s.highestSpendingDay, DateTime(2024, 1, 2));
        expect(s.highestSpendingAmount, 4000);
      },
    );

    blocTest<AnalysisBloc, AnalysisState>(
      'no transactions -> zero stats and null highest day',
      setUp: () => when(() => txRepo.getAll()).thenReturn([]),
      build: build,
      act: (b) => b.add(LoadAnalysis(startDate: _start, endDate: _end)),
      verify: (b) {
        final s = b.state as AnalysisLoaded;
        expect(s.totalIncome, 0);
        expect(s.totalExpense, 0);
        expect(s.transactionCount, 0);
        expect(s.categoryBreakdown, isEmpty);
        expect(s.dailyTrend.length, 3);
        expect(s.averageDailySpending, 0);
        expect(s.highestSpendingDay, isNull);
        expect(s.highestSpendingAmount, 0);
      },
    );

    blocTest<AnalysisBloc, AnalysisState>(
      'totals include fees and gameya, exclude pool transfers',
      setUp: () => when(() => txRepo.getAll()).thenReturn([
        TransactionModel(
          id: 'f',
          type: TransactionType.pay,
          amount: 1000,
          expenseAmount: 30,
          date: DateTime(2024, 1, 1, 9),
          createdAt: _created,
          fromAccountId: 'a1',
          categoryId: 'c1',
        ),
        _tx('gp', TransactionType.gameyaPayment, 200, DateTime(2024, 1, 2)),
        _tx('gi', TransactionType.gameyaIncome, 900, DateTime(2024, 1, 2)),
        _tx(
          'ap',
          TransactionType.accountToPoolTransfer,
          5000,
          DateTime(2024, 1, 2),
        ),
        _tx(
          'pa',
          TransactionType.poolToAccountTransfer,
          4000,
          DateTime(2024, 1, 3),
        ),
      ]),
      build: build,
      act: (b) => b.add(LoadAnalysis(startDate: _start, endDate: _end)),
      verify: (b) {
        final s = b.state as AnalysisLoaded;
        expect(s.totalIncome, 900);
        expect(s.totalExpense, 1230); // 1000 + 30 + 200
        expect(s.netBalance, -330);
        expect(s.categoryBreakdown.first.totalAmount, 1030);
        expect(s.categoryBreakdown.last.categoryId, ''); // gameya, no category
        expect(s.dailyTrend.map((d) => d.expense), [1030, 200, 0]);
        expect(s.averageDailySpending, 410); // 1230 ~/ 3
      },
    );

    blocTest<AnalysisBloc, AnalysisState>(
      'repository failure -> AnalysisError',
      setUp: () => when(() => txRepo.getAll()).thenThrow(Exception('boom')),
      build: build,
      act: (b) => b.add(LoadAnalysis(startDate: _start, endDate: _end)),
      expect: () => [AnalysisLoading(), isA<AnalysisError>()],
    );
  });

  group('filters (applied after an initial LoadAnalysis)', () {
    test('FilterByDateRange narrows to one day', () async {
      final bloc = build();
      final s = await load(
        bloc,
        FilterByDateRange(
          startDate: DateTime(2024, 1, 2),
          endDate: DateTime(2024, 1, 2, 23, 59),
        ),
      );
      // Wait for the second Loaded.
      await Future<void>.delayed(Duration.zero);
      final r = loadedFor(bloc);
      expect(s, isA<AnalysisLoaded>());
      expect(r.startDate, DateTime(2024, 1, 2));
      expect(r.transactionCount, 1);
      expect(r.totalExpense, 4000);
      expect(r.totalIncome, 0);
      expect(r.dailyTrend.length, 1);
      expect(bloc.currentStartDate, DateTime(2024, 1, 2));
      await bloc.close();
    });

    test('FilterByCategory keeps only that category', () async {
      final bloc = build();
      await load(bloc, const FilterByCategory('c1'));
      await Future<void>.delayed(Duration.zero);
      final r = loadedFor(bloc);
      expect(r.categoryId, 'c1');
      expect(bloc.currentCategoryId, 'c1');
      expect(r.transactionCount, 2);
      expect(r.totalExpense, 3000);
      expect(r.totalIncome, 0);
      expect(r.categoryBreakdown.map((c) => c.categoryId), ['c1']);
      expect(r.categoryBreakdown.single.percentage, 100);
      await bloc.close();
    });

    test('FilterByCategory(null) clears the filter', () async {
      final bloc = build();
      await load(bloc, const FilterByCategory(null));
      await Future<void>.delayed(Duration.zero);
      expect(loadedFor(bloc).transactionCount, 6);
      await bloc.close();
    });

    test('FilterByAccount matches from or to account', () async {
      final bloc = build();
      await load(bloc, const FilterByAccount('a2'));
      await Future<void>.delayed(Duration.zero);
      final r = loadedFor(bloc);
      expect(r.accountId, 'a2');
      expect(bloc.currentAccountId, 'a2');
      // t3 (from a2), t5 (to a2), t6 (from a2); only t3 is spending.
      expect(r.transactionCount, 3);
      expect(r.totalExpense, 4000);
      expect(r.totalIncome, 0);
      // Account balances are not filtered.
      expect(r.accountBalances.length, 2);
      await bloc.close();
    });

    test('FilterByTransactionType(gain) keeps only gains', () async {
      final bloc = build();
      await load(bloc, const FilterByTransactionType(TransactionType.gain));
      await Future<void>.delayed(Duration.zero);
      final r = loadedFor(bloc);
      expect(r.transactionType, TransactionType.gain);
      expect(r.transactionCount, 1);
      expect(r.totalIncome, 5000);
      expect(r.totalExpense, 0);
      expect(r.categoryBreakdown, isEmpty);
      expect(r.highestSpendingDay, isNull);
      await bloc.close();
    });

    test(
      'LoadAnalysis resets category/account/type filters when omitted',
      () async {
        final bloc = build();
        await load(bloc, const FilterByCategory('c1'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(LoadAnalysis(startDate: _start, endDate: _end));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        final r = loadedFor(bloc);
        expect(r.categoryId, isNull);
        expect(r.transactionCount, 6);
        await bloc.close();
      },
    );
  });

  blocTest<AnalysisBloc, AnalysisState>(
    'each filter event emits Loading then Loaded',
    build: build,
    act: (b) async {
      b.add(FilterByCategory('c1'));
    },
    expect: () => [AnalysisLoading(), isA<AnalysisLoaded>()],
  );

  test('getAccounts/getCategories expose repository data', () {
    final bloc = build();
    expect(bloc.getAccounts(), _accounts);
    expect(bloc.getCategories(), _categories);
  });
}
