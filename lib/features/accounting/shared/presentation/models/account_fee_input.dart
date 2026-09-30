import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

typedef AccountFeeInput = ({
  String accountId,
  TransactionType type,
  String amount,
  bool isPercentage,
});
