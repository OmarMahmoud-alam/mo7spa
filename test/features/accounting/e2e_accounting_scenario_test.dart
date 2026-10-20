// End-to-end accounting scenario (no UI).
//
// Runs the real Hive repositories (hive_ce on a temp dir), the real
// AccountingService and the real Blocs, wired through the app's GetIt
// `locator` exactly like `setupAccounting` does. Only StorageService is
// replaced by an in-memory fake and the `home_widget` platform channel is
// stubbed.
//
// The tests in this file are ORDERED and share state: each step builds on the
// ledger produced by the previous one. All amounts are integer cents and every
// expected value was computed by hand (derivations are in the comments).
//
// Anything marked "OBSERVED" documents current behavior that is intentionally
// left unchanged; the assertion pins it so a change is noticed.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';
import 'package:mo7spa/features/stash/data/repositories/stored_item_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/goals/data/repositories/goal_repository.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loans_screen.dart'
    show calculateRemaining;
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/data/repositories/pool_repository.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class FakeStorageService implements StorageService {
  final Map<String, dynamic> _data = {};
  ThemeModeEnum _theme = ThemeModeEnum.system;

  @override
  Future<void> init() async {}

  @override
  Future<void> saveData({required String key, required dynamic value}) async {
    _data[key] = value;
  }

  @override
  Future<dynamic> getData({required String key}) async => _data[key];

  @override
  Future<void> deleteData({required String key}) async {
    _data.remove(key);
  }

  @override
  Future<void> setTheme({required ThemeModeEnum themeMode}) async {
    _theme = themeMode;
  }

  @override
  Future<ThemeModeEnum> getTheme() async => _theme;

  @override
  Future<void> clearAll() async => _data.clear();
}

// ---------------------------------------------------------------------------
// Fixtures
// ---------------------------------------------------------------------------

const _cash = 'acc_cash';
const _bank = 'acc_bank';
const _savings = 'acc_savings';
const _wallet = 'acc_wallet';
const _card = 'acc_card';
const _usd = 'acc_usd';

const _poolId = 'pool_trip';
const _gameyaId = 'gameya_family';

// Seeded by CategoryRepository._seedDefaultCategories.
const _catFood = 'c_1';
const _catTransport = 'c_2';
const _catSuppliers = 'c_4';

/// Every scenario transaction is dated March 2025 at 10:00.
DateTime _d(int day) => DateTime(2025, 3, day, 10);

final _marchStart = DateTime(2025, 3, 1);
final _marchEnd = DateTime(2025, 3, 31, 23, 59, 59);

AccountModel _account(String id, String name, int initial, {String? cur}) =>
    AccountModel(
      id: id,
      name: name,
      initialBalance: initial,
      currency: cur ?? 'EGP',
      createdAt: DateTime(2025, 2, 1),
    );

TransactionModel _tx(
  String id,
  TransactionType type,
  int amount,
  int day, {
  String? from,
  String? to,
  String? pool,
  String? cat,
  String? sub,
  int fee = 0,
  String? related,
  String? title,
  List<TransactionSplit>? fromSplits,
  List<TransactionSplit>? toSplits,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: _d(day),
  createdAt: _d(day),
  fromAccountId: from,
  toAccountId: to,
  poolId: pool,
  categoryId: cat,
  subCategoryId: sub,
  expenseAmount: fee,
  relatedTransactionId: related,
  loanTitle: title,
  fromSplits: fromSplits,
  toSplits: toSplits,
);

/// Mirrors `_TransactionFormScreenState._calculateExpense` (percentage mode).
int _percentFee(int amountInCents, double percent) =>
    (percent * amountInCents / 100).round();

/// Mirrors `_TransactionFormScreenState._mapLocalSplitToModel` (percentage).
int _splitPercentFee(double amountValue, double percent) =>
    ((percent * (amountValue * 100)) / 100).round();

/// Mirrors `_AllTransactionsScreenState._filterTransactions` for the custom
/// date range option (`_selectedDateFilter == 4`).
List<TransactionModel> _screenFilter(
  List<TransactionModel> transactions, {
  required DateTime customStart,
  required DateTime customEnd,
  TransactionType? type,
  String? accountId,
  String? categoryId,
}) {
  final startDate = customStart;
  final endDate = DateTime(
    customEnd.year,
    customEnd.month,
    customEnd.day,
    23,
    59,
    59,
  );
  return transactions.where((t) {
    if (t.date.isBefore(startDate) || t.date.isAfter(endDate)) return false;
    if (type != null && t.type != type) return false;
    if (accountId != null && !t.involvesAccount(accountId)) return false;
    if (categoryId != null && t.categoryId != categoryId) return false;
    return true;
  }).toList();
}

/// Hive's DateTime adapter only stores milliseconds, so values created with
/// `DateTime.now()` (merge loans, gameya transactions) lose microseconds on
/// reopen. Normalize before comparing.
DateTime _ms(DateTime d) =>
    DateTime.fromMillisecondsSinceEpoch(d.millisecondsSinceEpoch);

// Hive also returns its own `DateTimeWithoutTZ` subclass after a reopen, and
// Equatable compares runtimeTypes, so every model is normalized to plain
// DateTime values.
TransactionModel _norm(TransactionModel t) =>
    t.copyWith(date: _ms(t.date), createdAt: _ms(t.createdAt));

AccountModel _normAccount(AccountModel a) =>
    a.copyWith(createdAt: _ms(a.createdAt));

PoolModel _normPool(PoolModel p) => p.copyWith(startDate: _ms(p.startDate));

GameyaModel _normGameya(GameyaModel g) =>
    g.copyWith(startDate: _ms(g.startDate), createdAt: _ms(g.createdAt));

/// Adds [event] and waits for the first state matching [done].
Future<S> _dispatch<E, S>(Bloc<E, S> bloc, E event, bool Function(S) done) {
  final future = bloc.stream
      .firstWhere(done)
      .timeout(const Duration(seconds: 10));
  bloc.add(event);
  return future;
}

class _Snapshot {
  final Map<String, AccountModel> accounts;
  final Map<String, TransactionModel> transactions;
  final Map<String, PoolModel> pools;
  final Map<String, GameyaModel> gameyas;
  final Map<String, CategoryModel> categories;
  final Map<String, int> balances;
  final int poolBalance;
  final int total;

  _Snapshot({
    required this.accounts,
    required this.transactions,
    required this.pools,
    required this.gameyas,
    required this.categories,
    required this.balances,
    required this.poolBalance,
    required this.total,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory hiveDir;

  late AccountsBloc accountsBloc;
  late TransactionsBloc txBloc;
  late PoolsBloc poolsBloc;
  late GameyaBloc gameyaBloc;
  late AnalysisBloc analysisBloc;

  AccountingService service() => locator<AccountingService>();
  TransactionRepository txRepo() => locator<TransactionRepository>();

  Future<void> closeBlocs() async {
    await accountsBloc.close();
    await txBloc.close();
    await poolsBloc.close();
    await gameyaBloc.close();
    await analysisBloc.close();
  }

  /// Resets the locator, (re)opens Hive on [hiveDir] and builds fresh Blocs.
  Future<void> bootstrap() async {
    await locator.reset();
    Hive.init(hiveDir.path);
    locator.registerLazySingleton<StorageService>(() => FakeStorageService());
    await setupAccounting(locator);

    if (!Hive.isAdapterRegistered(AccountingHiveTypes.account)) {
      // First run: registers every adapter and opens every box.
      await initAccountingRepositories();
    } else {
      // Adapters survive Hive.close(); only reopen the boxes.
      await locator<AccountRepository>().init();
      await locator<CategoryRepository>().init();
      await locator<TransactionRepository>().init();
      await locator<PoolRepository>().init();
      await locator<GameyaRepository>().init();
      await locator<PersonRepository>().init();
      await locator<ReminderRepository>().init();
      await locator<StoredItemRepository>().init();
      await locator<GoalRepository>().init();
    }

    accountsBloc = locator<AccountsBloc>();
    txBloc = locator<TransactionsBloc>();
    poolsBloc = locator<PoolsBloc>();
    gameyaBloc = locator<GameyaBloc>();
    analysisBloc = locator<AnalysisBloc>();
  }

  Future<void> addTx(TransactionModel t) async {
    final state = await _dispatch(
      txBloc,
      AddTransaction(t),
      (s) => s is TransactionsLoaded || s is TransactionsError,
    );
    expect(state, isA<TransactionsLoaded>(), reason: 'adding ${t.id}');
  }

  /// Checks every balance in [expected] through the service and, when it
  /// covers every account, through AccountsBloc as well.
  Future<void> expectLedger(Map<String, int> expected) async {
    for (final e in expected.entries) {
      expect(service().getAccountBalance(e.key), e.value, reason: e.key);
    }
    final state = await _dispatch(
      accountsBloc,
      const LoadAccounts(),
      (s) => s is AccountsLoaded || s is AccountsError,
    );
    expect(state, isA<AccountsLoaded>());
    final loaded = state as AccountsLoaded;
    if (loaded.accounts.length == expected.length) {
      expect(loaded.balances, expected);
    }
  }

  _Snapshot takeSnapshot() {
    final accounts = {
      for (final a in locator<AccountRepository>().getAll())
        a.id: _normAccount(a),
    };
    return _Snapshot(
      accounts: accounts,
      transactions: {for (final t in txRepo().getAll()) t.id: _norm(t)},
      pools: {
        for (final p in locator<PoolRepository>().getAll()) p.id: _normPool(p),
      },
      gameyas: {
        for (final g in locator<GameyaRepository>().getAll())
          g.id: _normGameya(g),
      },
      categories: {
        for (final c in locator<CategoryRepository>().getAll()) c.id: c,
      },
      balances: {
        for (final id in accounts.keys) id: service().getAccountBalance(id),
      },
      poolBalance: service().getPoolBalance(_poolId),
      total: service().getTotalBalance(),
    );
  }

  void expectSameSnapshot(_Snapshot a, _Snapshot b, {bool gameyas = true}) {
    expect(b.accounts, a.accounts);
    expect(b.transactions, a.transactions);
    expect(b.pools, a.pools);
    if (gameyas) expect(b.gameyas, a.gameyas);
    expect(b.categories, a.categories);
    expect(b.balances, a.balances);
    expect(b.poolBalance, a.poolBalance);
    expect(b.total, a.total);
  }

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('home_widget'),
          (call) async => null,
        );
    hiveDir = await Directory.systemTemp.createTemp('mo7spa_e2e_');
    await bootstrap();
  });

  tearDownAll(() async {
    await closeBlocs();
    await Hive.close();
    await locator.reset();
    if (hiveDir.existsSync()) await hiveDir.delete(recursive: true);
  });

  // Merged loan id, discovered after MergeLoans.
  late String mergedLoanId;
  // Snapshot taken right before the persistence / backup checks.
  late _Snapshot beforeReopen;

  group('E2E accounting scenario', () {
    // -----------------------------------------------------------------------
    // 1. Accounts
    // -----------------------------------------------------------------------
    test('01 creates 6 accounts (3 funded, 3 zero-balance)', () async {
      final accounts = [
        _account(_cash, 'Cash', 500000), // 5,000.00
        _account(_bank, 'Bank', 2000000), // 20,000.00
        _account(_savings, 'Savings', 1000000), // 10,000.00
        _account(_wallet, 'Wallet', 0),
        _account(_card, 'Card', 0),
        _account(_usd, 'USD', 0, cur: 'USD'),
      ];
      for (final a in accounts) {
        final s = await _dispatch(
          accountsBloc,
          CreateAccount(a),
          (s) => s is AccountsLoaded || s is AccountsError,
        );
        expect(s, isA<AccountsLoaded>());
      }

      expect(locator<AccountRepository>().getAll(), hasLength(6));
      expect(locator<CategoryRepository>().getAll(), hasLength(5));
      await expectLedger({
        _cash: 500000,
        _bank: 2000000,
        _savings: 1000000,
        _wallet: 0,
        _card: 0,
        _usd: 0,
      });
      expect(service().getTotalBalance(), 3500000);
    });

    test('02 zero-balance accounts: deposit, transfer in, overdraft, '
        'transfer out, loan in', () async {
      // Deposit into an empty account first.
      await addTx(_tx('t_z1', TransactionType.gain, 30000, 2, to: _wallet));
      expect(service().getAccountBalance(_wallet), 30000);

      // Transfer INTO an empty account.
      await addTx(
        _tx(
          't_z2',
          TransactionType.accountTransfer,
          100000,
          3,
          from: _bank,
          to: _card,
        ),
      );
      expect(service().getAccountBalance(_bank), 1900000);
      expect(service().getAccountBalance(_card), 100000);

      // OBSERVED: withdrawing from an empty account is accepted (no
      // validation in Bloc/repo/service) and the balance goes NEGATIVE.
      await addTx(
        _tx('t_z3', TransactionType.pay, 5000, 4, from: _usd, cat: _catFood),
      );
      expect(service().getAccountBalance(_usd), -5000);

      // OBSERVED: transferring OUT of an overdrawn account is also accepted.
      await addTx(
        _tx(
          't_z4',
          TransactionType.accountTransfer,
          2000,
          4,
          from: _usd,
          to: _wallet,
        ),
      );
      expect(service().getAccountBalance(_usd), -7000);
      expect(service().getAccountBalance(_wallet), 32000);

      // Top it back up to exactly zero.
      await addTx(
        _tx(
          't_z5',
          TransactionType.accountTransfer,
          7000,
          5,
          from: _savings,
          to: _usd,
        ),
      );
      expect(service().getAccountBalance(_usd), 0);

      // A received loan lands in the (now empty) account.
      await addTx(
        _tx(
          't_lget',
          TransactionType.getLoan,
          80000,
          5,
          to: _usd,
          title: 'Bank loan',
        ),
      );

      await expectLedger({
        _cash: 500000,
        _bank: 1900000,
        _savings: 993000,
        _wallet: 32000,
        _card: 100000,
        _usd: 80000,
      });
    });

    // -----------------------------------------------------------------------
    // 2. Deposits / withdrawals
    // -----------------------------------------------------------------------
    test(
      '03 deposits and withdrawals with/without category and fees',
      () async {
        // Percentage fees exactly as the form computes them.
        expect(_percentFee(200000, 1.5), 3000); // 1.5% of 2,000.00
        expect(_percentFee(12345, 2.5), 309); // 308.625 -> 309

        // Salary, no category.
        await addTx(_tx('t_d1', TransactionType.gain, 300000, 6, to: _bank));
        // Groceries, category + sub-category, no fee.
        await addTx(
          _tx(
            't_d2',
            TransactionType.pay,
            25000,
            6,
            from: _cash,
            cat: _catFood,
            sub: 'S_1',
          ),
        );
        // Fuel, fixed fee 5.00 -> 500.
        await addTx(
          _tx(
            't_d3',
            TransactionType.pay,
            150000,
            7,
            from: _bank,
            cat: _catTransport,
            sub: 'S_6',
            fee: 500,
          ),
        );
        // Income with 1.5% fee: account receives amount - fee.
        await addTx(
          _tx('t_d4', TransactionType.gain, 200000, 8, to: _savings, fee: 3000),
        );
        // Expense with 2.5% fee: account pays amount + fee.
        await addTx(
          _tx(
            't_d5',
            TransactionType.pay,
            12345,
            9,
            from: _cash,
            cat: _catFood,
            fee: 309,
          ),
        );

        // cash    500000 - 25000 - (12345 + 309)      = 462346
        // bank    1900000 + 300000 - (150000 + 500)   = 2049500
        // savings 993000 + (200000 - 3000)            = 1190000
        await expectLedger({
          _cash: 462346,
          _bank: 2049500,
          _savings: 1190000,
          _wallet: 32000,
          _card: 100000,
          _usd: 80000,
        });
      },
    );

    // -----------------------------------------------------------------------
    // 3. Transfers + splits
    // -----------------------------------------------------------------------
    test('04 transfers charge the fee on the source only', () async {
      await addTx(
        _tx(
          't_tr1',
          TransactionType.accountTransfer,
          500000,
          10,
          from: _bank,
          to: _savings,
          fee: 1000,
        ),
      );
      // bank 2049500 - 501000 = 1548500 ; savings 1190000 + 500000 = 1690000
      expect(service().getAccountBalance(_bank), 1548500);
      expect(service().getAccountBalance(_savings), 1690000);

      await addTx(
        _tx(
          't_tr2',
          TransactionType.accountTransfer,
          10000,
          11,
          from: _savings,
          to: _usd,
        ),
      );
      expect(service().getAccountBalance(_savings), 1680000);
      expect(service().getAccountBalance(_usd), 90000);
    });

    test('05 multi-account (splits) pay and transfer', () async {
      // 1% on a 400.00 split, as _mapLocalSplitToModel computes it.
      expect(_splitPercentFee(400, 1), 400);

      // Multi-account mode: top-level ids null, top-level expense 0.
      await addTx(
        _tx(
          't_sp1',
          TransactionType.pay,
          100000,
          12,
          cat: _catSuppliers,
          fromSplits: const [
            TransactionSplit(accountId: _cash, amount: 60000),
            TransactionSplit(
              accountId: _bank,
              amount: 40000,
              expenseAmount: 400,
              isPercentageExpense: true,
            ),
          ],
        ),
      );
      // cash 462346 - 60000 = 402346 ; bank 1548500 - 40400 = 1508100
      expect(service().getAccountBalance(_cash), 402346);
      expect(service().getAccountBalance(_bank), 1508100);

      await addTx(
        _tx(
          't_sp2',
          TransactionType.accountTransfer,
          50000,
          13,
          fromSplits: const [
            TransactionSplit(accountId: _savings, amount: 50000),
          ],
          toSplits: const [
            TransactionSplit(accountId: _wallet, amount: 30000),
            TransactionSplit(accountId: _card, amount: 20000),
          ],
        ),
      );

      await expectLedger({
        _cash: 402346,
        _bank: 1508100,
        _savings: 1630000,
        _wallet: 62000,
        _card: 120000,
        _usd: 90000,
      });
    });

    // -----------------------------------------------------------------------
    // 4. Pools
    // -----------------------------------------------------------------------
    test('06 pools: deposit, withdraw, getPoolBalance', () async {
      final pool = PoolModel(
        id: _poolId,
        name: 'Trip',
        amount: 300000, // target
        startDate: DateTime(2025, 3, 1),
      );
      final added = await _dispatch(
        poolsBloc,
        AddPool(pool),
        (s) => s is PoolsLoaded || s is PoolsError,
      );
      expect(added, PoolsLoaded([pool], const {_poolId: 0}));

      await addTx(
        _tx(
          't_pl1',
          TransactionType.accountToPoolTransfer,
          100000,
          14,
          from: _cash,
          pool: _poolId,
        ),
      );
      // The fee is charged to the account but NOT added to the pool.
      await addTx(
        _tx(
          't_pl2',
          TransactionType.accountToPoolTransfer,
          50000,
          15,
          from: _bank,
          pool: _poolId,
          fee: 200,
        ),
      );
      expect(service().getPoolBalance(_poolId), 150000);

      // The pool->account fee is charged to the pool only: the pool loses
      // amount + fee (40300) and the account receives the full amount.
      await addTx(
        _tx(
          't_pl3',
          TransactionType.poolToAccountTransfer,
          40000,
          16,
          to: _wallet,
          pool: _poolId,
          fee: 300,
        ),
      );
      expect(service().getPoolBalance(_poolId), 109700);

      final loaded = await _dispatch(
        poolsBloc,
        const LoadPools(),
        (s) => s is PoolsLoaded || s is PoolsError,
      );
      expect((loaded as PoolsLoaded).balances, const {_poolId: 109700});

      // cash 402346 - 100000 = 302346 ; bank 1508100 - 50200 = 1457900
      // wallet 62000 + 40000 = 102000
      await expectLedger({
        _cash: 302346,
        _bank: 1457900,
        _savings: 1630000,
        _wallet: 102000,
        _card: 120000,
        _usd: 90000,
      });
    });

    // -----------------------------------------------------------------------
    // 5. Loans
    // -----------------------------------------------------------------------
    test('07 loans: give, partial and full repayment, remaining', () async {
      await addTx(
        _tx(
          't_lg1',
          TransactionType.giveLoan,
          50000,
          17,
          from: _cash,
          title: 'Ahmed',
        ),
      );
      await addTx(
        _tx(
          't_lg2',
          TransactionType.giveLoan,
          30000,
          18,
          from: _bank,
          fee: 100,
          title: 'Ahmed 2',
        ),
      );
      // Partial collection of lg1.
      await addTx(
        _tx(
          't_rc1',
          TransactionType.collectLoan,
          20000,
          19,
          to: _cash,
          related: 't_lg1',
        ),
      );
      // Full collection of lg2 (collected into a different account).
      await addTx(
        _tx(
          't_rc2',
          TransactionType.collectLoan,
          30000,
          20,
          to: _wallet,
          related: 't_lg2',
        ),
      );
      // Partial repayment of the loan I received in step 02.
      await addTx(
        _tx(
          't_rp1',
          TransactionType.repayLoan,
          30000,
          21,
          from: _bank,
          related: 't_lget',
        ),
      );

      final all = txRepo().getAll();
      TransactionModel byId(String id) => all.firstWhere((t) => t.id == id);
      expect(calculateRemaining(byId('t_lg1'), all), 30000);
      expect(calculateRemaining(byId('t_lg2'), all), 0);
      expect(calculateRemaining(byId('t_lget'), all), 50000);

      // Same filtering as LoansScreen: only loans with remaining > 0.
      final given = all
          .where(
            (t) =>
                t.type == TransactionType.giveLoan &&
                calculateRemaining(t, all) > 0,
          )
          .map((t) => t.id);
      expect(given, ['t_lg1']);

      // cash   302346 - 50000 + 20000 = 272346
      // bank   1457900 - 30100 - 30000 = 1397800
      // wallet 102000 + 30000 = 132000
      await expectLedger({
        _cash: 272346,
        _bank: 1397800,
        _savings: 1630000,
        _wallet: 132000,
        _card: 120000,
        _usd: 90000,
      });
    });

    test('08 MergeLoans sums amounts/splits and relinks repayments', () async {
      await addTx(
        _tx(
          't_lg3',
          TransactionType.giveLoan,
          10000,
          22,
          from: _savings,
          fee: 50,
          title: 'Mona',
        ),
      );
      // savings 1630000 - 10050 = 1619950
      expect(service().getAccountBalance(_savings), 1619950);
      final totalBefore = service().getTotalBalance();

      final state = await _dispatch(
        txBloc,
        const MergeLoans(
          loanIds: ['t_lg1', 't_lg3'],
          newTitle: 'Ahmed + Mona',
          newNote: 'merged',
        ),
        (s) => s is TransactionsLoaded || s is TransactionsError,
      );
      expect(state, isA<TransactionsLoaded>());

      final all = txRepo().getAll();
      expect(all.where((t) => t.id == 't_lg1'), isEmpty);
      expect(all.where((t) => t.id == 't_lg3'), isEmpty);

      final merged = all.singleWhere((t) => t.loanTitle == 'Ahmed + Mona');
      mergedLoanId = merged.id;
      expect(merged.type, TransactionType.giveLoan);
      expect(merged.amount, 60000); // 50000 + 10000
      expect(merged.expenseAmount, 50); // 0 + 50
      expect(merged.note, 'merged');
      expect(merged.toSplits, isNull);
      expect(
        merged.fromSplits,
        unorderedEquals(const [
          TransactionSplit(accountId: _cash, amount: 50000),
          TransactionSplit(
            accountId: _savings,
            amount: 10000,
            expenseAmount: 50,
          ),
        ]),
      );
      // OBSERVED: the merged loan is dated "now", not the original dates.
      expect(merged.date.isAfter(_marchEnd), isTrue);

      // Repayment rc1 now points at the merged loan.
      final rc1 = all.singleWhere((t) => t.id == 't_rc1');
      expect(rc1.relatedTransactionId, mergedLoanId);
      expect(calculateRemaining(merged, all), 40000); // 60000 - 20000

      // Balances are unchanged by the merge (splits reproduce the originals).
      expect(service().getTotalBalance(), totalBefore);
      await expectLedger({
        _cash: 272346,
        _bank: 1397800,
        _savings: 1619950,
        _wallet: 132000,
        _card: 120000,
        _usd: 90000,
      });
    });

    // -----------------------------------------------------------------------
    // 6. Gameya
    // -----------------------------------------------------------------------
    test('09 gameya: pay two months and record income', () async {
      final gameya = GameyaModel(
        id: _gameyaId,
        name: 'Family',
        totalAmount: 1200000,
        durationMonths: 12,
        myTurn: 3,
        startDate: DateTime(2025, 1, 1),
        createdAt: DateTime(2025, 1, 1),
        accountId: _bank,
      );
      expect(gameya.monthlyPayment, 100000);

      GameyaState s = await _dispatch(
        gameyaBloc,
        AddGameya(gameya),
        (s) => s is GameyaLoaded || s is GameyaError,
      );
      expect((s as GameyaLoaded).paidMonthsCount, const {_gameyaId: 0});

      s = await _dispatch<GameyaEvent, GameyaState>(
        gameyaBloc,
        PayGameyaMonth(
          gameyaId: _gameyaId,
          paymentDate: _d(23),
          accountId: _bank,
        ),
        (s) => s is GameyaLoaded || s is GameyaError,
      );
      expect(s, isA<GameyaLoaded>());
      s = await _dispatch<GameyaEvent, GameyaState>(
        gameyaBloc,
        PayGameyaMonth(
          gameyaId: _gameyaId,
          paymentDate: _d(24),
          accountId: _cash,
        ),
        (s) => s is GameyaLoaded || s is GameyaError,
      );
      final paid = s as GameyaLoaded;
      expect(paid.paidMonthsCount, const {_gameyaId: 2});
      final payments = paid.payments[_gameyaId]!;
      expect(payments.map((t) => t.amount), [100000, 100000]);
      // Sorted by date desc.
      expect(payments.map((t) => t.fromAccountId), [_cash, _bank]);

      s = await _dispatch<GameyaEvent, GameyaState>(
        gameyaBloc,
        RecordGameyaIncome(
          gameyaId: _gameyaId,
          amount: 1200000,
          receivedDate: _d(25),
          accountId: _savings,
        ),
        (s) => s is GameyaLoaded || s is GameyaError,
      );
      final received = s as GameyaLoaded;
      expect(received.gameyas.single.receivedAmount, 1200000);

      // bank 1397800 - 100000 = 1297800 ; cash 272346 - 100000 = 172346
      // savings 1619950 + 1200000 = 2819950
      await expectLedger({
        _cash: 172346,
        _bank: 1297800,
        _savings: 2819950,
        _wallet: 132000,
        _card: 120000,
        _usd: 90000,
      });

      // Ledger invariant: initial 3,500,000 + net external flows 1,132,096.
      expect(service().getTotalBalance(), 4632096);
      expect(txRepo().getAll(), hasLength(26));
    });

    // -----------------------------------------------------------------------
    // 7. Filters
    // -----------------------------------------------------------------------
    test(
      '10 AnalysisCalculator.applyFilters by date/account/category/type',
      () {
        const calc = AnalysisCalculator();
        final all = txRepo().getAll();
        List<String> ids(List<TransactionModel> l) =>
            l.map((t) => t.id).toList();

        // Whole March: everything except the merged loan (dated now).
        final march = calc.applyFilters(
          all,
          startDate: _marchStart,
          endDate: _marchEnd,
        );
        expect(march, hasLength(25));
        expect(ids(march), isNot(contains(mergedLoanId)));

        // Date range 1..5 March (end of day).
        final firstDays = calc.applyFilters(
          all,
          startDate: _marchStart,
          endDate: DateTime(2025, 3, 5, 23, 59, 59),
        );
        expect(
          ids(firstDays),
          unorderedEquals(['t_z1', 't_z2', 't_z3', 't_z4', 't_z5', 't_lget']),
        );

        // Inclusive boundaries: start == end == exact timestamp.
        final exact = calc.applyFilters(all, startDate: _d(6), endDate: _d(6));
        expect(ids(exact), unorderedEquals(['t_d1', 't_d2']));

        // Category.
        final food = calc.applyFilters(
          all,
          startDate: _marchStart,
          endDate: _marchEnd,
          categoryId: _catFood,
        );
        expect(ids(food), unorderedEquals(['t_z3', 't_d2', 't_d5']));
        expect(food.fold<int>(0, (s, t) => s + t.amount), 42345);

        // Account: matches direct ids AND splits, so t_sp1 (60000 paid from
        // cash via fromSplits) is returned. 6 = d2, d5, sp1, pl1, rc1 and
        // the gameya payment of the 24th.
        final cash = calc.applyFilters(
          all,
          startDate: _marchStart,
          endDate: _marchEnd,
          accountId: _cash,
        );
        expect(cash, hasLength(6));
        expect(
          ids(cash),
          containsAll(['t_d2', 't_d5', 't_sp1', 't_pl1', 't_rc1']),
        );

        // Split-only participants are found too (t_sp2 -> wallet via
        // toSplits) and, without a date cap, the merged loan (dated now) is
        // found for both of its split source accounts.
        expect(
          ids(
            calc.applyFilters(
              all,
              startDate: _marchStart,
              endDate: _marchEnd,
              accountId: _wallet,
            ),
          ),
          contains('t_sp2'),
        );
        for (final acc in [_cash, _savings]) {
          final everything = calc.applyFilters(
            all,
            startDate: _marchStart,
            endDate: DateTime(2100),
            accountId: acc,
          );
          expect(ids(everything), contains(mergedLoanId), reason: acc);
        }

        // Type.
        final pays = calc.applyFilters(
          all,
          startDate: _marchStart,
          endDate: _marchEnd,
          transactionType: TransactionType.pay,
        );
        expect(
          ids(pays),
          unorderedEquals(['t_z3', 't_d2', 't_d3', 't_d5', 't_sp1']),
        );
        expect(pays.fold<int>(0, (s, t) => s + t.amount), 292345);

        // Combined.
        final combined = calc.applyFilters(
          all,
          startDate: _marchStart,
          endDate: _marchEnd,
          categoryId: _catFood,
          accountId: _cash,
          transactionType: TransactionType.pay,
        );
        expect(ids(combined), unorderedEquals(['t_d2', 't_d5']));
      },
    );

    test('11 all-transactions screen filter matches applyFilters', () {
      const calc = AnalysisCalculator();
      final all = txRepo().getAll();
      final combos = <(TransactionType?, String?, String?)>[
        (null, null, null),
        (TransactionType.pay, null, null),
        (null, _cash, null),
        (null, null, _catFood),
        (TransactionType.pay, _cash, _catFood),
        (TransactionType.accountTransfer, _usd, null),
        (null, _wallet, null),
        (null, _savings, null),
      ];
      for (final (type, account, category) in combos) {
        final screen = _screenFilter(
          all,
          customStart: _marchStart,
          customEnd: DateTime(2025, 3, 31),
          type: type,
          accountId: account,
          categoryId: category,
        );
        final analysis = calc.applyFilters(
          all,
          startDate: _marchStart,
          endDate: _marchEnd,
          transactionType: type,
          accountId: account,
          categoryId: category,
        );
        expect(
          screen.map((t) => t.id).toList(),
          analysis.map((t) => t.id).toList(),
          reason: '$type/$account/$category',
        );
      }

      // Summary cards totals for all of March (TransactionsSummaryCards uses
      // AnalysisCalculator.totals, the same code as AnalysisBloc).
      final march = _screenFilter(
        all,
        customStart: _marchStart,
        customEnd: DateTime(2025, 3, 31),
      );
      final (income, expense) = calc.totals(march);
      // income  = gains 530000 + gameyaIncome 1200000          = 1730000
      //           (loans and pool->account 40000 are NOT income)
      // expense = pay 293154 incl. fees + t_sp1 split fee 400
      //           + gameya 200000                               = 493554
      //           (loans and account->pool 150200 are NOT expense)
      expect(income, 1730000);
      expect(expense, 493554);
    });

    test(
      '12 AnalysisBloc totals, breakdown, stats and account filter',
      () async {
        AnalysisState s = await _dispatch(
          analysisBloc,
          LoadAnalysis(startDate: _marchStart, endDate: _marchEnd),
          (s) => s is AnalysisLoaded || s is AnalysisError,
        );
        final a = s as AnalysisLoaded;
        expect(a.transactionCount, 25);
        // Same totals as the screen summary cards (test 11): fees and gameya
        // are counted, loans and pool transfers are not.
        expect(a.totalIncome, 1730000);
        expect(a.totalExpense, 493554);
        expect(a.netBalance, 1236446);
        final screenTotals = const AnalysisCalculator().totals(
          _screenFilter(
            txRepo().getAll(),
            customStart: _marchStart,
            customEnd: DateTime(2025, 3, 31),
          ),
        );
        expect((a.totalIncome, a.totalExpense), screenTotals);

        // Breakdown includes fees: transport 150000 + 500,
        // food 5000 + 25000 + (12345 + 309) = 42654, suppliers 100000.
        // Expenses without a category (loans, gameya, ...) are their own
        // "بدون تصنيف" slice so the slices add up to the total.
        expect(
          a.categoryBreakdown
              .map((c) => (c.categoryId, c.totalAmount))
              .toList(),
          [
            (AnalysisCalculator.uncategorizedId, 200000), // gameya
            (_catTransport, 150500),
            (_catSuppliers, 100400), // t_sp1 incl. its split fee
            (_catFood, 42654),
          ],
        );
        expect(
          a.categoryBreakdown.fold<int>(0, (s, c) => s + c.totalAmount),
          a.totalExpense,
        );
        expect(a.averageDailySpending, 15921); // 493554 ~/ 31
        expect(a.highestSpendingDay, DateTime(2025, 3, 7));
        expect(a.highestSpendingAmount, 150500);

        // Account balances come from the ledger (fees and splits honoured).
        expect(a.accountBalances, hasLength(6));
        for (final bar in a.accountBalances) {
          expect(
            bar.balance,
            service().getAccountBalance(bar.accountId),
            reason: bar.accountId,
          );
        }
        final cashBar = a.accountBalances.singleWhere(
          (b) => b.accountId == _cash,
        );
        expect(cashBar.balance, 172346);
        // Sorted by balance descending.
        expect(a.accountBalances.map((b) => b.accountId).toList(), [
          _savings,
          _bank,
          _cash,
          _wallet,
          _card,
          _usd,
        ]);

        s = await _dispatch<AnalysisEvent, AnalysisState>(
          analysisBloc,
          const FilterByAccount(_cash),
          (s) => s is AnalysisLoaded || s is AnalysisError,
        );
        final byCash = s as AnalysisLoaded;
        // d2, d5, sp1 (split), pl1, rc1, gameya payment of the 24th.
        expect(byCash.transactionCount, 6);
        expect(byCash.totalIncome, 0); // t_rc1 collects a loan: not income
        // 25000 + (12345 + 309) + 60000 (cash's share of t_sp1)
        // + 100000 (gameya) = 197654
        expect(byCash.totalExpense, 197654);
        expect(byCash.netBalance, -197654);

        s = await _dispatch<AnalysisEvent, AnalysisState>(
          analysisBloc,
          const FilterByTransactionType(TransactionType.pay),
          (s) => s is AnalysisLoaded || s is AnalysisError,
        );
        final cashPays = s as AnalysisLoaded;
        expect(cashPays.transactionCount, 3); // t_d2, t_d5, t_sp1
        expect(cashPays.totalExpense, 97654); // 25000 + 12654 + 60000
      },
    );

    // -----------------------------------------------------------------------
    // 8. Persistence
    // -----------------------------------------------------------------------
    test(
      '13 data survives Hive.close() and reopening the same folder',
      () async {
        beforeReopen = takeSnapshot();
        expect(beforeReopen.accounts, hasLength(6));
        expect(beforeReopen.transactions, hasLength(26));
        expect(beforeReopen.poolBalance, 109700);
        expect(beforeReopen.total, 4632096);

        await closeBlocs();
        await Hive.close();
        await bootstrap();

        final after = takeSnapshot();
        expectSameSnapshot(beforeReopen, after);

        // Splits and relinked repayments survive too.
        final merged = txRepo().get(mergedLoanId)!;
        expect(merged.fromSplits, hasLength(2));
        expect(txRepo().get('t_rc1')!.relatedTransactionId, mergedLoanId);
        expect(
          locator<GameyaRepository>().get(_gameyaId)!.receivedAmount,
          1200000,
        );

        // Fresh Blocs read the reopened boxes.
        await expectLedger(beforeReopen.balances);
        final pools = await _dispatch(
          poolsBloc,
          const LoadPools(),
          (s) => s is PoolsLoaded || s is PoolsError,
        );
        expect((pools as PoolsLoaded).balances, const {_poolId: 109700});
        final txs = await _dispatch(
          txBloc,
          const LoadTransactions(),
          (s) => s is TransactionsLoaded || s is TransactionsError,
        );
        expect((txs as TransactionsLoaded).transactions, hasLength(26));
        final g = await _dispatch(
          gameyaBloc,
          const LoadGameyas(),
          (s) => s is GameyaLoaded || s is GameyaError,
        );
        expect((g as GameyaLoaded).paidMonthsCount, const {_gameyaId: 2});
      },
    );

    // -----------------------------------------------------------------------
    // 9. Backup round trip
    // -----------------------------------------------------------------------
    test('14 backup JSON -> clear boxes -> restore via fromJson', () async {
      final before = takeSnapshot();
      final backup = locator<BackupService>();

      // Simulate writing to / reading from a file.
      final decoded =
          jsonDecode(jsonEncode(await backup.createBackupJson()))
              as Map<String, dynamic>;
      expect(decoded['version'], BackupService.formatVersion);
      expect(decoded['accounts'], hasLength(6));
      expect(decoded['transactions'], hasLength(26));
      expect(decoded['categories'], hasLength(5));
      expect(decoded['pools'], hasLength(1));
      // Gameyas are part of the backup.
      expect(decoded['gameyas'], hasLength(1));

      await Hive.box<AccountModel>(AccountRepository.boxName).clear();
      await Hive.box<TransactionModel>(TransactionRepository.boxName).clear();
      await Hive.box<CategoryModel>(CategoryRepository.boxName).clear();
      await Hive.box<PoolModel>(PoolRepository.boxName).clear();
      await Hive.box<GameyaModel>(GameyaRepository.boxName).clear();
      expect(locator<AccountRepository>().getAll(), isEmpty);
      expect(txRepo().getAll(), isEmpty);
      expect(locator<GameyaRepository>().getAll(), isEmpty);
      expect(service().getTotalBalance(), 0);
      expect(service().getPoolBalance(_poolId), 0);

      // Same order as BackupService._restoreData.
      for (final item in decoded['accounts'] as List) {
        await locator<AccountRepository>().add(
          AccountModel.fromJson(item as Map<String, dynamic>),
        );
      }
      for (final item in decoded['categories'] as List) {
        await locator<CategoryRepository>().add(
          CategoryModel.fromJson(item as Map<String, dynamic>),
        );
      }
      for (final item in decoded['pools'] as List) {
        await locator<PoolRepository>().add(
          PoolModel.fromJson(item as Map<String, dynamic>),
        );
      }
      for (final item in decoded['gameyas'] as List) {
        await locator<GameyaRepository>().add(
          GameyaModel.fromJson(item as Map<String, dynamic>),
        );
      }
      for (final item in decoded['transactions'] as List) {
        await txRepo().add(
          TransactionModel.fromJson(item as Map<String, dynamic>),
        );
      }

      final after = takeSnapshot();
      expect(
        locator<GameyaRepository>().get(_gameyaId)!.receivedAmount,
        1200000,
      );
      expectSameSnapshot(before, after);
      expectSameSnapshot(beforeReopen, after);
    });

    // -----------------------------------------------------------------------
    // 10. Edge cases
    // -----------------------------------------------------------------------
    test(
      '15 zero-amount transaction is accepted and changes nothing',
      () async {
        final totalBefore = service().getTotalBalance();
        // OBSERVED: only the form rejects amount <= 0; Bloc/repo accept it.
        await addTx(
          _tx('t_zero', TransactionType.pay, 0, 26, from: _cash, cat: _catFood),
        );
        expect(txRepo().get('t_zero'), isNotNull);
        expect(service().getAccountBalance(_cash), 172346);
        expect(service().getTotalBalance(), totalBefore);
      },
    );

    test('16 gameya edge cases', () async {
      // Integer division drops the remainder: 3 x 33333 = 99999 (1 cent lost).
      final odd = GameyaModel(
        id: 'g_odd',
        name: 'Odd',
        totalAmount: 100000,
        durationMonths: 3,
        startDate: DateTime(2025, 1, 1),
        createdAt: DateTime(2025, 1, 1),
      );
      expect(odd.monthlyPayment, 33333);

      final s = await _dispatch(
        gameyaBloc,
        RecordGameyaIncome(
          gameyaId: 'missing',
          amount: 1000,
          receivedDate: _d(26),
          accountId: _cash,
        ),
        (s) => s is GameyaLoaded || s is GameyaError,
      );
      expect(s, const GameyaError('Gam\'eya not found'));
      expect(txRepo().getAll(), hasLength(27)); // nothing added
    });

    test(
      '17 invariant: a transfer changes the grand total only by its fee',
      () async {
        final totalBefore = service().getTotalBalance();
        expect(totalBefore, 4632096);

        await addTx(
          _tx(
            't_inv',
            TransactionType.accountTransfer,
            10000,
            27,
            from: _card,
            to: _wallet,
            fee: 150,
          ),
        );
        expect(service().getTotalBalance(), totalBefore - 150);
        expect(service().getAccountBalance(_card), 109850); // 120000 - 10150
        expect(service().getAccountBalance(_wallet), 142000); // 132000 + 10000

        // Fee-less transfers (there and back) keep the total intact.
        final t2 = service().getTotalBalance();
        await addTx(
          _tx(
            't_inv2',
            TransactionType.accountTransfer,
            5000,
            27,
            from: _wallet,
            to: _card,
          ),
        );
        expect(service().getTotalBalance(), t2);
        await addTx(
          _tx(
            't_inv3',
            TransactionType.accountTransfer,
            5000,
            27,
            from: _card,
            to: _wallet,
          ),
        );
        expect(service().getTotalBalance(), t2);
      },
    );

    test('18 deleting an account cascades to its transactions', () async {
      final totalBefore = service().getTotalBalance();
      expect(totalBefore, 4631946); // 4632096 - t_inv fee 150
      expect(service().getAccountBalance(_card), 109850);
      expect(txRepo().getAll(), hasLength(30)); // 26 + t_zero + 3 x t_inv

      final s = await _dispatch(
        accountsBloc,
        const DeleteAccount(_card),
        (s) => s is AccountsLoaded || s is AccountsError,
      );
      final loaded = s as AccountsLoaded;
      expect(loaded.accounts, hasLength(5));
      expect(loaded.balances.containsKey(_card), isFalse);

      // Every transaction touching the card (direct or via splits) is gone:
      // t_z2, t_sp2 (toSplits), t_inv, t_inv2, t_inv3. No loan repayment was
      // linked to them, so nothing else is removed.
      for (final id in ['t_z2', 't_sp2', 't_inv', 't_inv2', 't_inv3']) {
        expect(txRepo().get(id), isNull, reason: id);
      }
      final remaining = txRepo().getAll();
      expect(remaining, hasLength(25));

      // No orphans: nothing references the card, and every repayment still
      // points at an existing loan.
      expect(remaining.where((t) => t.involvesAccount(_card)), isEmpty);
      expect(txRepo().getTransactionsForAccount(_card), isEmpty);
      for (final t in remaining.where((t) => t.relatedTransactionId != null)) {
        expect(
          txRepo().get(t.relatedTransactionId!),
          isNotNull,
          reason: '${t.id} -> ${t.relatedTransactionId}',
        );
      }

      // Counter-party accounts are rolled back as if the card never existed:
      // bank    1297800 + 100000 (t_z2)                     = 1397800
      // savings 2819950 + 50000 (t_sp2)                     = 2869950
      // wallet  142000 - 30000 (t_sp2) - 10000 + 5000 - 5000 = 102000
      await expectLedger({
        _cash: 172346,
        _bank: 1397800,
        _savings: 2869950,
        _wallet: 102000,
        _usd: 90000,
      });

      // Grand total stays consistent with the ledger: the card only ever held
      // internal transfers, so the total returns to the step-09 value (the
      // 150 t_inv fee is reverted with it).
      expect(service().getAccountBalance(_card), 0);
      expect(
        service().getTotalBalance(),
        172346 + 1397800 + 2869950 + 102000 + 90000,
      );
      expect(service().getTotalBalance(), 4632096);
      expect(service().getPoolBalance(_poolId), 109700);
    });
  });
}
