import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Currently applied transaction filters, shown as the sheet's initial state.
/// An empty set means "all" for that filter.
class TransactionsFilterSelection {
  final int selectedDateFilter;
  final DateTime? customStartDate;
  final DateTime? customEndDate;
  final Set<TransactionType> transactionTypes;
  final Set<String> accountIds;
  final Set<String> categoryIds;

  const TransactionsFilterSelection({
    required this.selectedDateFilter,
    required this.customStartDate,
    required this.customEndDate,
    required this.transactionTypes,
    required this.accountIds,
    required this.categoryIds,
  });
}
