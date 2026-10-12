import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/analysis/data/models/analysis_models.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';

/// Pure analysis computations over already-loaded accounting data.
class AnalysisCalculator {
  const AnalysisCalculator();

  /// Applies the date range (inclusive) and the optional category, account and
  /// transaction type filters.
  List<TransactionModel> applyFilters(
    List<TransactionModel> all, {
    required DateTime startDate,
    required DateTime endDate,
    String? categoryId,
    String? accountId,
    TransactionType? transactionType,
  }) {
    List<TransactionModel> transactions = all;

    // Apply date filter
    transactions = transactions.where((t) {
      return !t.date.isBefore(startDate) && !t.date.isAfter(endDate);
    }).toList();

    // Apply category filter
    if (categoryId != null) {
      transactions = transactions
          .where((t) => t.categoryId == categoryId)
          .toList();
    }

    // Apply account filter
    if (accountId != null) {
      transactions = transactions
          .where((t) => t.involvesAccount(accountId))
          .toList();
    }

    // Apply transaction type filter
    if (transactionType != null) {
      transactions = transactions
          .where((t) => t.type == transactionType)
          .toList();
    }

    return transactions;
  }

  /// Real income only. Loans (taken or collected) move money but aren't
  /// income; they are tracked on the loans screen.
  bool isIncomeType(TransactionType type) {
    return type == TransactionType.gain || type == TransactionType.gameyaIncome;
  }

  /// Real spending only. Lending money or repaying a loan isn't spending.
  bool isExpenseType(TransactionType type) {
    return type == TransactionType.pay || type == TransactionType.gameyaPayment;
  }

  /// Amount counted as spent for an expense transaction (includes the fee).
  /// With [accountId], only that account's share of a split transaction.
  /// Without [accountId], a split payment counts every split's fee, so the
  /// total equals the sum of the per-account amounts.
  int expenseOf(TransactionModel t, {String? accountId}) {
    final split = _splitFor(t.fromSplits, accountId);
    if (split != null) return split.amount + split.expenseAmount;
    final splitFees = accountId == null
        ? (t.fromSplits ?? const <TransactionSplit>[]).fold<int>(
            0,
            (sum, s) => sum + s.expenseAmount,
          )
        : 0;
    return t.amount + t.expenseAmount + splitFees;
  }

  /// Amount counted as received for an income transaction. With [accountId],
  /// only that account's share of a split transaction.
  int incomeOf(TransactionModel t, {String? accountId}) {
    final split = _splitFor(t.toSplits, accountId);
    return split?.amount ?? t.amount;
  }

  TransactionSplit? _splitFor(List<TransactionSplit>? splits, String? id) {
    if (id == null || splits == null || splits.isEmpty) return null;
    for (final s in splits) {
      if (s.accountId == id) return s;
    }
    return null;
  }

  /// Income / expense totals — the single source of truth for every screen.
  (int income, int expense) totals(
    List<TransactionModel> transactions, {
    String? accountId,
  }) {
    int income = 0;
    int expense = 0;
    for (final t in transactions) {
      if (isIncomeType(t.type)) {
        income += incomeOf(t, accountId: accountId);
      } else if (isExpenseType(t.type)) {
        expense += expenseOf(t, accountId: accountId);
      }
    }
    return (income, expense);
  }

  /// Id used for expenses without a category in [categoryBreakdown].
  static const uncategorizedId = '';

  /// Expense totals grouped by category, sorted by amount descending.
  /// Expenses without a (known) category are grouped as "بدون تصنيف" so the
  /// percentages add up to the total spending.
  List<CategoryData> categoryBreakdown(
    List<TransactionModel> transactions,
    List<CategoryModel> categories, {
    String? accountId,
  }) {
    final categoryMap = {for (final c in categories) c.id: c};

    final categoryTotals = <String, int>{};
    int totalExpense = 0;
    for (final t in transactions) {
      if (!isExpenseType(t.type)) continue;
      final amount = expenseOf(t, accountId: accountId);
      final key = categoryMap.containsKey(t.categoryId)
          ? t.categoryId!
          : uncategorizedId;
      categoryTotals[key] = (categoryTotals[key] ?? 0) + amount;
      totalExpense += amount;
    }

    final result = <CategoryData>[
      for (final MapEntry(key: id, value: total) in categoryTotals.entries)
        CategoryData(
          categoryId: id,
          name: categoryMap[id]?.name ?? 'بدون تصنيف',
          totalAmount: total,
          color: categoryMap[id]?.color ?? 0xFF9A978F,
          percentage: totalExpense > 0 ? (total / totalExpense) * 100 : 0,
        ),
    ];
    result.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return result;
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Income/expense per day for every day between [startDate] and [endDate].
  /// Steps by calendar day so daylight-saving changes don't skip or repeat a
  /// day.
  List<DailyData> dailyTrend(
    List<TransactionModel> transactions,
    DateTime startDate,
    DateTime endDate, {
    String? accountId,
  }) {
    final dailyMap = <String, DailyData>{};
    final last = _day(endDate);
    for (
      var d = _day(startDate);
      !d.isAfter(last);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      dailyMap[_dateKey(d)] = DailyData(date: d, income: 0, expense: 0);
    }

    for (final t in transactions) {
      final key = _dateKey(t.date);
      final existing = dailyMap[key];
      if (existing == null) continue;
      if (isIncomeType(t.type)) {
        dailyMap[key] = DailyData(
          date: existing.date,
          income: existing.income + incomeOf(t, accountId: accountId),
          expense: existing.expense,
        );
      } else if (isExpenseType(t.type)) {
        dailyMap[key] = DailyData(
          date: existing.date,
          income: existing.income,
          expense: existing.expense + expenseOf(t, accountId: accountId),
        );
      }
    }

    final result = dailyMap.values.toList();
    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  /// Trend for the chart: per day up to a month, per week up to ~3 months,
  /// per month beyond. Each point sums its whole period (nothing is dropped).
  List<DailyData> trend(
    List<TransactionModel> transactions,
    DateTime startDate,
    DateTime endDate, {
    String? accountId,
  }) {
    final daily = dailyTrend(
      transactions,
      startDate,
      endDate,
      accountId: accountId,
    );
    if (daily.length <= 31) return daily;

    final monthly = daily.length > 92;
    final buckets = <DailyData>[];
    for (final d in daily) {
      final sameBucket =
          buckets.isNotEmpty &&
          (monthly
              ? buckets.last.date.year == d.date.year &&
                    buckets.last.date.month == d.date.month
              : d.date.difference(buckets.last.date).inDays < 7);
      if (sameBucket) {
        final b = buckets.removeLast();
        buckets.add(
          DailyData(
            date: b.date,
            income: b.income + d.income,
            expense: b.expense + d.expense,
          ),
        );
      } else {
        buckets.add(d);
      }
    }
    return buckets;
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Current balance per account, sorted by balance descending. [balanceOf]
  /// must be the ledger-based balance (AccountingService.getAccountBalance) so
  /// fees and splits are honoured.
  List<AccountBalanceData> accountBalances(
    List<AccountModel> accounts,
    int Function(String accountId) balanceOf,
  ) {
    final result = accounts
        .map(
          (account) => AccountBalanceData(
            accountId: account.id,
            name: account.name,
            balance: balanceOf(account.id),
            color: account.color,
          ),
        )
        .toList();
    result.sort((a, b) => b.balance.compareTo(a.balance));
    return result;
  }

  /// Average daily spending, the highest spending day and its amount.
  /// The average is over the calendar days from [startDate] to [endDate]
  /// (or today, if the range ends later).
  (int avgDaily, DateTime? highestDay, int highestAmount) spendingStats(
    List<TransactionModel> transactions,
    DateTime startDate,
    DateTime endDate, {
    String? accountId,
    DateTime? now,
  }) {
    // Calculate daily expenses
    final dailyExpenses = <String, int>{};

    for (final t in transactions) {
      if (isExpenseType(t.type)) {
        final key = _dateKey(t.date);
        dailyExpenses[key] =
            (dailyExpenses[key] ?? 0) + expenseOf(t, accountId: accountId);
      }
    }

    if (dailyExpenses.isEmpty) {
      return (0, null, 0);
    }

    // Find highest spending day
    String? highestKey;
    int highestAmount = 0;
    int totalExpense = 0;

    dailyExpenses.forEach((key, amount) {
      totalExpense += amount;
      if (amount > highestAmount) {
        highestAmount = amount;
        highestKey = key;
      }
    });

    // Calculate average
    final today = _day(now ?? DateTime.now());
    final lastDay = _day(endDate).isAfter(today) ? today : _day(endDate);
    // Calendar days, so a start time later than the end time doesn't lose a
    // day and DST doesn't shift the count.
    final daysCount =
        DateTime.utc(lastDay.year, lastDay.month, lastDay.day)
            .difference(
              DateTime.utc(startDate.year, startDate.month, startDate.day),
            )
            .inDays +
        1;
    final avgDaily = daysCount > 0 ? totalExpense ~/ daysCount : 0;

    // Parse highest day
    DateTime? highestDay;
    if (highestKey != null) {
      final parts = highestKey!.split('-');
      highestDay = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
    }

    return (avgDaily, highestDay, highestAmount);
  }
}
