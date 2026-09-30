import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/analysis/data/models/analysis_models.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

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
          .where(
            (t) => t.fromAccountId == accountId || t.toAccountId == accountId,
          )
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

  bool isIncomeType(TransactionType type) {
    return type == TransactionType.gain ||
        type == TransactionType.getLoan ||
        type == TransactionType.collectLoan ||
        type == TransactionType.poolToAccountTransfer;
  }

  bool isExpenseType(TransactionType type) {
    return type == TransactionType.pay ||
        type == TransactionType.giveLoan ||
        type == TransactionType.repayLoan ||
        type == TransactionType.accountToPoolTransfer;
  }

  /// Expense totals grouped by category, sorted by amount descending.
  List<CategoryData> categoryBreakdown(
    List<TransactionModel> transactions,
    List<CategoryModel> categories,
  ) {
    final categoryMap = <String, CategoryModel>{};
    for (final c in categories) {
      categoryMap[c.id] = c;
    }

    // Group expenses by category
    final categoryTotals = <String, int>{};
    int totalExpenseForPie = 0;

    for (final t in transactions) {
      if (isExpenseType(t.type) && t.categoryId != null) {
        categoryTotals[t.categoryId!] =
            (categoryTotals[t.categoryId!] ?? 0) + t.amount;
        totalExpenseForPie += t.amount;
      }
    }

    // Convert to CategoryData list
    final result = <CategoryData>[];
    categoryTotals.forEach((categoryId, total) {
      final category = categoryMap[categoryId];
      if (category != null) {
        result.add(
          CategoryData(
            categoryId: categoryId,
            name: category.name,
            totalAmount: total,
            color: category.color,
            percentage: totalExpenseForPie > 0
                ? (total / totalExpenseForPie) * 100
                : 0,
          ),
        );
      }
    });

    // Sort by total amount descending
    result.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return result;
  }

  /// Income/expense per day for every day between [startDate] and [endDate].
  List<DailyData> dailyTrend(
    List<TransactionModel> transactions,
    DateTime startDate,
    DateTime endDate,
  ) {
    // Group by date
    final dailyMap = <String, DailyData>{};

    // Initialize all days in range
    DateTime current = startDate;
    while (!current.isAfter(endDate)) {
      final key = _dateKey(current);
      dailyMap[key] = DailyData(date: current, income: 0, expense: 0);
      current = current.add(const Duration(days: 1));
    }

    // Aggregate transactions
    for (final t in transactions) {
      final key = _dateKey(t.date);
      final existing = dailyMap[key];
      if (existing != null) {
        if (isIncomeType(t.type)) {
          dailyMap[key] = DailyData(
            date: existing.date,
            income: existing.income + t.amount,
            expense: existing.expense,
          );
        } else if (isExpenseType(t.type)) {
          dailyMap[key] = DailyData(
            date: existing.date,
            income: existing.income,
            expense: existing.expense + t.amount,
          );
        }
      }
    }

    // Convert to list and sort
    final result = dailyMap.values.toList();
    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Current balance per account (initial balance plus all transfers), sorted
  /// by balance descending.
  List<AccountBalanceData> accountBalances(
    List<AccountModel> accounts,
    List<TransactionModel> allTransactions,
  ) {
    final result = <AccountBalanceData>[];

    for (final account in accounts) {
      int balance = account.initialBalance;

      for (final t in allTransactions) {
        // Add to balance if receiving
        if (t.toAccountId == account.id) {
          balance += t.amount;
        }
        // Subtract from balance if sending
        if (t.fromAccountId == account.id) {
          balance -= t.amount;
        }
      }

      result.add(
        AccountBalanceData(
          accountId: account.id,
          name: account.name,
          balance: balance,
          color: account.color,
        ),
      );
    }

    // Sort by balance descending
    result.sort((a, b) => b.balance.compareTo(a.balance));

    return result;
  }

  /// Average daily spending, the highest spending day and its amount.
  (int avgDaily, DateTime? highestDay, int highestAmount) spendingStats(
    List<TransactionModel> transactions,
    DateTime startDate,
    DateTime endDate,
  ) {
    // Calculate daily expenses
    final dailyExpenses = <String, int>{};

    for (final t in transactions) {
      if (isExpenseType(t.type)) {
        final key = _dateKey(t.date);
        dailyExpenses[key] = (dailyExpenses[key] ?? 0) + t.amount;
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
    final daysCount = endDate.difference(startDate).inDays + 1;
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
