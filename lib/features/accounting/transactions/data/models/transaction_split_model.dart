import 'package:hive_ce/hive.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

part 'transaction_split_model.g.dart';

@HiveType(typeId: AccountingHiveTypes.transactionSplit)
class TransactionSplit extends Equatable {
  @HiveField(0)
  final String accountId;

  @HiveField(1)
  final int amount; // In cents

  @HiveField(2)
  final int expenseAmount; // In cents

  @HiveField(3)
  final bool? isPercentageExpense; // Was the expense calculated as percentage?

  const TransactionSplit({
    required this.accountId,
    required this.amount,
    this.expenseAmount = 0,
    this.isPercentageExpense,
  });

  @override
  List<Object?> get props => [
    accountId,
    amount,
    expenseAmount,
    isPercentageExpense,
  ];

  factory TransactionSplit.fromJson(Map<String, dynamic> json) {
    return TransactionSplit(
      accountId: json['accountId'] as String,
      amount: json['amount'] as int,
      expenseAmount: json['expenseAmount'] as int? ?? 0,
      isPercentageExpense: json['isPercentageExpense'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accountId': accountId,
      'amount': amount,
      'expenseAmount': expenseAmount,
      'isPercentageExpense': isPercentageExpense,
    };
  }
}
