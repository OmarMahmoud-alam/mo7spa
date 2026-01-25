import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';

// ========== EVENTS ==========

abstract class AnalysisEvent extends Equatable {
  const AnalysisEvent();
  @override
  List<Object?> get props => [];
}

class LoadAnalysis extends AnalysisEvent {
  final DateTime? startDate;
  final DateTime? endDate;
  final String? categoryId;
  final String? accountId;
  final TransactionType? transactionType;

  const LoadAnalysis({
    this.startDate,
    this.endDate,
    this.categoryId,
    this.accountId,
    this.transactionType,
  });

  @override
  List<Object?> get props => [
    startDate,
    endDate,
    categoryId,
    accountId,
    transactionType,
  ];
}

class FilterByDateRange extends AnalysisEvent {
  final DateTime startDate;
  final DateTime endDate;

  const FilterByDateRange({required this.startDate, required this.endDate});

  @override
  List<Object?> get props => [startDate, endDate];
}

class FilterByCategory extends AnalysisEvent {
  final String? categoryId;
  const FilterByCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

class FilterByAccount extends AnalysisEvent {
  final String? accountId;
  const FilterByAccount(this.accountId);

  @override
  List<Object?> get props => [accountId];
}

class FilterByTransactionType extends AnalysisEvent {
  final TransactionType? type;
  const FilterByTransactionType(this.type);

  @override
  List<Object?> get props => [type];
}

// ========== DATA MODELS ==========

class CategoryData {
  final String categoryId;
  final String name;
  final int totalAmount;
  final int color;
  final double percentage;

  const CategoryData({
    required this.categoryId,
    required this.name,
    required this.totalAmount,
    required this.color,
    required this.percentage,
  });
}

class DailyData {
  final DateTime date;
  final int income;
  final int expense;

  const DailyData({
    required this.date,
    required this.income,
    required this.expense,
  });
}

class AccountBalanceData {
  final String accountId;
  final String name;
  final int balance;
  final int color;

  const AccountBalanceData({
    required this.accountId,
    required this.name,
    required this.balance,
    required this.color,
  });
}

// ========== STATE ==========

abstract class AnalysisState extends Equatable {
  const AnalysisState();
  @override
  List<Object?> get props => [];
}

class AnalysisInitial extends AnalysisState {}

class AnalysisLoading extends AnalysisState {}

class AnalysisLoaded extends AnalysisState {
  // Filter state
  final DateTime startDate;
  final DateTime endDate;
  final String? categoryId;
  final String? accountId;
  final TransactionType? transactionType;

  // Summary data
  final int totalIncome;
  final int totalExpense;
  final int netBalance;
  final int transactionCount;

  // Category breakdown for pie chart
  final List<CategoryData> categoryBreakdown;

  // Daily trend for line chart
  final List<DailyData> dailyTrend;

  // Account balances for bar chart
  final List<AccountBalanceData> accountBalances;

  // Additional stats
  final int averageDailySpending;
  final DateTime? highestSpendingDay;
  final int highestSpendingAmount;
  final List<CategoryData> topCategories;

  const AnalysisLoaded({
    required this.startDate,
    required this.endDate,
    this.categoryId,
    this.accountId,
    this.transactionType,
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.transactionCount,
    required this.categoryBreakdown,
    required this.dailyTrend,
    required this.accountBalances,
    required this.averageDailySpending,
    this.highestSpendingDay,
    required this.highestSpendingAmount,
    required this.topCategories,
  });

  @override
  List<Object?> get props => [
    startDate,
    endDate,
    categoryId,
    accountId,
    transactionType,
    totalIncome,
    totalExpense,
    netBalance,
    transactionCount,
    categoryBreakdown,
    dailyTrend,
    accountBalances,
    averageDailySpending,
    highestSpendingDay,
    highestSpendingAmount,
    topCategories,
  ];

  AnalysisLoaded copyWith({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    TransactionType? transactionType,
    int? totalIncome,
    int? totalExpense,
    int? netBalance,
    int? transactionCount,
    List<CategoryData>? categoryBreakdown,
    List<DailyData>? dailyTrend,
    List<AccountBalanceData>? accountBalances,
    int? averageDailySpending,
    DateTime? highestSpendingDay,
    int? highestSpendingAmount,
    List<CategoryData>? topCategories,
  }) {
    return AnalysisLoaded(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      transactionType: transactionType ?? this.transactionType,
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      netBalance: netBalance ?? this.netBalance,
      transactionCount: transactionCount ?? this.transactionCount,
      categoryBreakdown: categoryBreakdown ?? this.categoryBreakdown,
      dailyTrend: dailyTrend ?? this.dailyTrend,
      accountBalances: accountBalances ?? this.accountBalances,
      averageDailySpending: averageDailySpending ?? this.averageDailySpending,
      highestSpendingDay: highestSpendingDay ?? this.highestSpendingDay,
      highestSpendingAmount:
          highestSpendingAmount ?? this.highestSpendingAmount,
      topCategories: topCategories ?? this.topCategories,
    );
  }
}

class AnalysisError extends AnalysisState {
  final String message;
  const AnalysisError(this.message);

  @override
  List<Object?> get props => [message];
}

// ========== BLOC ==========

class AnalysisBloc extends Bloc<AnalysisEvent, AnalysisState> {
  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;
  final AccountRepository _accountRepo;

  // Current filter state
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  String? _categoryId;
  String? _accountId;
  TransactionType? _transactionType;

  AnalysisBloc({
    required TransactionRepository transactionRepo,
    required CategoryRepository categoryRepo,
    required AccountRepository accountRepo,
  }) : _transactionRepo = transactionRepo,
       _categoryRepo = categoryRepo,
       _accountRepo = accountRepo,
       super(AnalysisInitial()) {
    on<LoadAnalysis>(_onLoadAnalysis);
    on<FilterByDateRange>(_onFilterByDateRange);
    on<FilterByCategory>(_onFilterByCategory);
    on<FilterByAccount>(_onFilterByAccount);
    on<FilterByTransactionType>(_onFilterByTransactionType);
  }

  // Getters for filter dropdowns
  List<dynamic> getAccounts() => _accountRepo.getAll();
  List<dynamic> getCategories() => _categoryRepo.getAll();

  // Current filter getters
  DateTime get currentStartDate => _startDate;
  DateTime get currentEndDate => _endDate;
  String? get currentCategoryId => _categoryId;
  String? get currentAccountId => _accountId;

  Future<void> _onLoadAnalysis(
    LoadAnalysis event,
    Emitter<AnalysisState> emit,
  ) async {
    emit(AnalysisLoading());
    try {
      // Update filter state
      if (event.startDate != null) _startDate = event.startDate!;
      if (event.endDate != null) _endDate = event.endDate!;
      _categoryId = event.categoryId;
      _accountId = event.accountId;
      _transactionType = event.transactionType;

      final analysis = _calculateAnalysis();
      emit(analysis);
    } catch (e) {
      emit(AnalysisError(e.toString()));
    }
  }

  Future<void> _onFilterByDateRange(
    FilterByDateRange event,
    Emitter<AnalysisState> emit,
  ) async {
    emit(AnalysisLoading());
    try {
      _startDate = event.startDate;
      _endDate = event.endDate;
      final analysis = _calculateAnalysis();
      emit(analysis);
    } catch (e) {
      emit(AnalysisError(e.toString()));
    }
  }

  Future<void> _onFilterByCategory(
    FilterByCategory event,
    Emitter<AnalysisState> emit,
  ) async {
    emit(AnalysisLoading());
    try {
      _categoryId = event.categoryId;
      final analysis = _calculateAnalysis();
      emit(analysis);
    } catch (e) {
      emit(AnalysisError(e.toString()));
    }
  }

  Future<void> _onFilterByAccount(
    FilterByAccount event,
    Emitter<AnalysisState> emit,
  ) async {
    emit(AnalysisLoading());
    try {
      _accountId = event.accountId;
      final analysis = _calculateAnalysis();
      emit(analysis);
    } catch (e) {
      emit(AnalysisError(e.toString()));
    }
  }

  Future<void> _onFilterByTransactionType(
    FilterByTransactionType event,
    Emitter<AnalysisState> emit,
  ) async {
    emit(AnalysisLoading());
    try {
      _transactionType = event.type;
      final analysis = _calculateAnalysis();
      emit(analysis);
    } catch (e) {
      emit(AnalysisError(e.toString()));
    }
  }

  AnalysisLoaded _calculateAnalysis() {
    // Get all transactions
    List<TransactionModel> transactions = _transactionRepo.getAll();

    // Apply date filter
    transactions = transactions.where((t) {
      return !t.date.isBefore(_startDate) && !t.date.isAfter(_endDate);
    }).toList();

    // Apply category filter
    if (_categoryId != null) {
      transactions = transactions
          .where((t) => t.categoryId == _categoryId)
          .toList();
    }

    // Apply account filter
    if (_accountId != null) {
      transactions = transactions
          .where(
            (t) => t.fromAccountId == _accountId || t.toAccountId == _accountId,
          )
          .toList();
    }

    // Apply transaction type filter
    if (_transactionType != null) {
      transactions = transactions
          .where((t) => t.type == _transactionType)
          .toList();
    }

    // Calculate totals
    int totalIncome = 0;
    int totalExpense = 0;

    for (final t in transactions) {
      if (_isIncomeType(t.type)) {
        totalIncome += t.amount;
      } else if (_isExpenseType(t.type)) {
        totalExpense += t.amount;
      }
    }

    // Calculate category breakdown (expenses only for pie chart)
    final categoryBreakdown = _calculateCategoryBreakdown(transactions);

    // Calculate daily trend
    final dailyTrend = _calculateDailyTrend(transactions);

    // Calculate account balances
    final accountBalances = _calculateAccountBalances();

    // Calculate additional stats
    final (avgDaily, highestDay, highestAmount) = _calculateSpendingStats(
      transactions,
    );

    return AnalysisLoaded(
      startDate: _startDate,
      endDate: _endDate,
      categoryId: _categoryId,
      accountId: _accountId,
      transactionType: _transactionType,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      netBalance: totalIncome - totalExpense,
      transactionCount: transactions.length,
      categoryBreakdown: categoryBreakdown,
      dailyTrend: dailyTrend,
      accountBalances: accountBalances,
      averageDailySpending: avgDaily,
      highestSpendingDay: highestDay,
      highestSpendingAmount: highestAmount,
      topCategories: categoryBreakdown.take(5).toList(),
    );
  }

  bool _isIncomeType(TransactionType type) {
    return type == TransactionType.gain ||
        type == TransactionType.getLoan ||
        type == TransactionType.collectLoan ||
        type == TransactionType.poolToAccountTransfer;
  }

  bool _isExpenseType(TransactionType type) {
    return type == TransactionType.pay ||
        type == TransactionType.giveLoan ||
        type == TransactionType.repayLoan ||
        type == TransactionType.accountToPoolTransfer;
  }

  List<CategoryData> _calculateCategoryBreakdown(
    List<TransactionModel> transactions,
  ) {
    final categories = _categoryRepo.getAll();
    final categoryMap = <String, CategoryModel>{};
    for (final c in categories) {
      categoryMap[c.id] = c;
    }

    // Group expenses by category
    final categoryTotals = <String, int>{};
    int totalExpenseForPie = 0;

    for (final t in transactions) {
      if (_isExpenseType(t.type) && t.categoryId != null) {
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

  List<DailyData> _calculateDailyTrend(List<TransactionModel> transactions) {
    // Group by date
    final dailyMap = <String, DailyData>{};

    // Initialize all days in range
    DateTime current = _startDate;
    while (!current.isAfter(_endDate)) {
      final key = _dateKey(current);
      dailyMap[key] = DailyData(date: current, income: 0, expense: 0);
      current = current.add(const Duration(days: 1));
    }

    // Aggregate transactions
    for (final t in transactions) {
      final key = _dateKey(t.date);
      final existing = dailyMap[key];
      if (existing != null) {
        if (_isIncomeType(t.type)) {
          dailyMap[key] = DailyData(
            date: existing.date,
            income: existing.income + t.amount,
            expense: existing.expense,
          );
        } else if (_isExpenseType(t.type)) {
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

  List<AccountBalanceData> _calculateAccountBalances() {
    final accounts = _accountRepo.getAll();
    final allTransactions = _transactionRepo.getAll();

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

  (int avgDaily, DateTime? highestDay, int highestAmount)
  _calculateSpendingStats(List<TransactionModel> transactions) {
    // Calculate daily expenses
    final dailyExpenses = <String, int>{};

    for (final t in transactions) {
      if (_isExpenseType(t.type)) {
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
    final daysCount = _endDate.difference(_startDate).inDays + 1;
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
