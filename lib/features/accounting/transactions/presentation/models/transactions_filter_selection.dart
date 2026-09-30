import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Currently applied transaction filters, shown as the sheet's initial state.
class TransactionsFilterSelection {
  final int selectedDateFilter;
  final DateTime? customStartDate;
  final DateTime? customEndDate;
  final TransactionType? transactionType;
  final String? accountId;
  final String? categoryId;

  const TransactionsFilterSelection({
    required this.selectedDateFilter,
    required this.customStartDate,
    required this.customEndDate,
    required this.transactionType,
    required this.accountId,
    required this.categoryId,
  });
}
