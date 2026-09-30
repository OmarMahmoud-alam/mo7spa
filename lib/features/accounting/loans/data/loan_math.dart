import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Remaining (unrepaid) amount of [loan], in cents.
int calculateRemaining(
  TransactionModel loan,
  List<TransactionModel> allTransactions,
) {
  int repaid = 0;
  for (final r in allTransactions) {
    if (r.relatedTransactionId == loan.id) repaid += r.amount;
  }
  return loan.amount - repaid;
}

/// Open loan totals with one person, in cents.
class PersonLoanSummary {
  /// What they still owe you (remaining on loans you gave them).
  final int owedToMe;

  /// What you still owe them (remaining on loans you took from them).
  final int iOwe;

  final List<TransactionModel> loans;

  const PersonLoanSummary({
    required this.owedToMe,
    required this.iOwe,
    required this.loans,
  });

  /// Positive: they owe you; negative: you owe them.
  int get net => owedToMe - iOwe;
}

bool isLoanType(TransactionType t) =>
    t == TransactionType.giveLoan || t == TransactionType.getLoan;

PersonLoanSummary personLoanSummary(
  String personId,
  List<TransactionModel> allTransactions,
) {
  int owedToMe = 0;
  int iOwe = 0;
  final loans = <TransactionModel>[];
  for (final t in allTransactions) {
    if (!isLoanType(t.type) || t.personId != personId) continue;
    loans.add(t);
    final remaining = calculateRemaining(t, allTransactions);
    if (remaining <= 0) continue;
    if (t.type == TransactionType.giveLoan) {
      owedToMe += remaining;
    } else {
      iOwe += remaining;
    }
  }
  loans.sort((a, b) => b.date.compareTo(a.date));
  return PersonLoanSummary(owedToMe: owedToMe, iOwe: iOwe, loans: loans);
}
