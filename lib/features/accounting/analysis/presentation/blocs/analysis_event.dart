part of 'analysis_bloc.dart';

sealed class AnalysisEvent extends Equatable {
  const AnalysisEvent();
  @override
  List<Object?> get props => [];
}

final class LoadAnalysis extends AnalysisEvent {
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

final class FilterByDateRange extends AnalysisEvent {
  final DateTime startDate;
  final DateTime endDate;

  const FilterByDateRange({required this.startDate, required this.endDate});

  @override
  List<Object?> get props => [startDate, endDate];
}

final class FilterByCategory extends AnalysisEvent {
  final String? categoryId;
  const FilterByCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

final class FilterByAccount extends AnalysisEvent {
  final String? accountId;
  const FilterByAccount(this.accountId);

  @override
  List<Object?> get props => [accountId];
}

final class FilterByTransactionType extends AnalysisEvent {
  final TransactionType? type;
  const FilterByTransactionType(this.type);

  @override
  List<Object?> get props => [type];
}
