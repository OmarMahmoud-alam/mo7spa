import 'package:hive_ce/hive.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';

part 'transaction_model.g.dart';

@HiveType(typeId: AccountingHiveTypes.transactionType)
// Using 0 for Enum is safe or defined a new ID? I'll use a new one or part of Transaction file.
// Actually, Enums need a TypeId too if stored.
// Let's use 6 for TransactionType.
enum TransactionType {
  @HiveField(0)
  pay,
  @HiveField(1)
  gain,
  @HiveField(2)
  giveLoan,
  @HiveField(3)
  getLoan,
  @HiveField(4)
  accountTransfer,
  @HiveField(5)
  poolToAccountTransfer,
  @HiveField(6)
  accountToPoolTransfer,
  @HiveField(7)
  repayLoan, // I pay back a loan I took
  @HiveField(8)
  collectLoan, // I get back money I lent
  @HiveField(9)
  gameyaPayment, // Monthly Gam'eya payment (expense)
  @HiveField(10)
  gameyaIncome, // Receiving amount on my turn (income)
  @HiveField(11)
  loanOffset, // Loans with the same person cancelling each other (no cash moves)
}

@HiveType(typeId: AccountingHiveTypes.transaction)
class TransactionModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final TransactionType type;

  @HiveField(2)
  final int amount; // In cents

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final String? fromAccountId;

  @HiveField(5)
  final String? toAccountId;

  @HiveField(6)
  final String? poolId;

  @HiveField(7)
  final String? categoryId;

  @HiveField(8)
  final String? subCategoryId;

  @HiveField(9)
  final String? note;

  @HiveField(10)
  final DateTime createdAt;

  @HiveField(11)
  final String? relatedTransactionId; // For linking loan repayments to the original loan transaction

  @HiveField(12)
  final String? loanTitle; // Optional title/name for loan transactions

  @HiveField(13, defaultValue: 0)
  final int expenseAmount;

  @HiveField(14)
  final String? gameyaId; // Reference to related Gam'eya

  @HiveField(15)
  final List<TransactionSplit>? fromSplits;

  @HiveField(16)
  final List<TransactionSplit>? toSplits;

  @HiveField(17)
  final String? personId; // Person a loan (or its repayment) is with

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.createdAt,
    this.fromAccountId,
    this.toAccountId,
    this.poolId,
    this.categoryId,
    this.subCategoryId,
    this.note,
    this.relatedTransactionId,
    this.loanTitle,
    this.expenseAmount = 0,
    this.gameyaId,
    this.fromSplits,
    this.toSplits,
    this.personId,
  });

  @override
  List<Object?> get props => [
    id,
    type,
    amount,
    date,
    fromAccountId,
    toAccountId,
    poolId,
    categoryId,
    subCategoryId,
    note,
    createdAt,
    relatedTransactionId,
    loanTitle,
    expenseAmount,
    expenseAmount,
    gameyaId,
    fromSplits,
    toSplits,
    personId,
  ];

  TransactionModel copyWith({
    String? id,
    TransactionType? type,
    int? amount,
    DateTime? date,
    String? fromAccountId,
    String? toAccountId,
    String? poolId,
    String? categoryId,
    String? subCategoryId,
    String? note,
    DateTime? createdAt,
    String? loanTitle,
    String? relatedTransactionId,
    int? expenseAmount,
    String? gameyaId,
    List<TransactionSplit>? fromSplits,
    List<TransactionSplit>? toSplits,
    String? personId,
    bool clearPersonId = false,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      fromAccountId: fromAccountId ?? this.fromAccountId,
      toAccountId: toAccountId ?? this.toAccountId,
      poolId: poolId ?? this.poolId,
      categoryId: categoryId ?? this.categoryId,
      subCategoryId: subCategoryId ?? this.subCategoryId,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      relatedTransactionId: relatedTransactionId ?? this.relatedTransactionId,
      loanTitle: loanTitle ?? this.loanTitle,
      expenseAmount: expenseAmount ?? this.expenseAmount,
      gameyaId: gameyaId ?? this.gameyaId,
      fromSplits: fromSplits ?? this.fromSplits,
      toSplits: toSplits ?? this.toSplits,
      personId: clearPersonId ? null : (personId ?? this.personId),
    );
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      type: TransactionType.values[json['type'] as int],
      amount: json['amount'] as int,
      date: DateTime.parse(json['date'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      fromAccountId: json['fromAccountId'] as String?,
      toAccountId: json['toAccountId'] as String?,
      poolId: json['poolId'] as String?,
      categoryId: json['categoryId'] as String?,
      subCategoryId: json['subCategoryId'] as String?,
      note: json['note'] as String?,
      relatedTransactionId: json['relatedTransactionId'] as String?,
      loanTitle: json['loanTitle'] as String?,
      expenseAmount: json['expenseAmount'] as int? ?? 0,
      gameyaId: json['gameyaId'] as String?,
      fromSplits: (json['fromSplits'] as List?)
          ?.map((e) => TransactionSplit.fromJson(e as Map<String, dynamic>))
          .toList(),
      toSplits: (json['toSplits'] as List?)
          ?.map((e) => TransactionSplit.fromJson(e as Map<String, dynamic>))
          .toList(),
      personId: json['personId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'amount': amount,
      'date': date.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'fromAccountId': fromAccountId,
      'toAccountId': toAccountId,
      'poolId': poolId,
      'categoryId': categoryId,
      'subCategoryId': subCategoryId,
      'note': note,
      'relatedTransactionId': relatedTransactionId,
      'loanTitle': loanTitle,
      'expenseAmount': expenseAmount,
      'gameyaId': gameyaId,
      'fromSplits': fromSplits?.map((e) => e.toJson()).toList(),
      'toSplits': toSplits?.map((e) => e.toJson()).toList(),
      'personId': personId,
    };
  }

  /// Whether this transaction touches [accountId], directly or via splits.
  bool involvesAccount(String accountId) {
    if (fromAccountId == accountId || toAccountId == accountId) return true;
    return (fromSplits?.any((s) => s.accountId == accountId) ?? false) ||
        (toSplits?.any((s) => s.accountId == accountId) ?? false);
  }
}
