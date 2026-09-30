part of 'analysis_bloc.dart';

sealed class AnalysisState extends Equatable {
  const AnalysisState();
  @override
  List<Object?> get props => [];
}

final class AnalysisInitial extends AnalysisState {
  const AnalysisInitial();
}

final class AnalysisLoading extends AnalysisState {
  const AnalysisLoading();
}

final class AnalysisLoaded extends AnalysisState {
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

final class AnalysisError extends AnalysisState {
  final String message;
  const AnalysisError(this.message);

  @override
  List<Object?> get props => [message];
}
