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

/// What netting a set of open loans (with one person) would do.
class NettingPreview {
  /// Open amount on loans I gave / loans I took, among the selection.
  final int owedToMe;
  final int iOwe;

  /// Amount cancelled out (min of the two sides).
  final int offset;

  /// Loans still open on the bigger side once [offset] is applied.
  final int openAfter;

  const NettingPreview({
    required this.owedToMe,
    required this.iOwe,
    required this.offset,
    required this.openAfter,
  });

  /// Positive: they owe me; negative: I owe them; 0: fully settled.
  int get resultNet => owedToMe - iOwe;

  /// True when the bigger side ends up as a single merged loan.
  bool get willMerge => openAfter > 1;
}

NettingPreview previewNetting(
  List<TransactionModel> selected,
  List<TransactionModel> all,
) {
  final open =
      selected
          .where((t) => isLoanType(t.type) && calculateRemaining(t, all) > 0)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
  final given = open.where((t) => t.type == TransactionType.giveLoan).toList();
  final taken = open.where((t) => t.type == TransactionType.getLoan).toList();
  int sum(List<TransactionModel> l) =>
      l.fold(0, (s, t) => s + calculateRemaining(t, all));
  final owedToMe = sum(given);
  final iOwe = sum(taken);
  final offset = owedToMe < iOwe ? owedToMe : iOwe;

  final bigger = owedToMe >= iOwe ? given : taken;
  var left = offset;
  var openAfter = 0;
  for (final l in bigger) {
    final rem = calculateRemaining(l, all);
    if (left >= rem) {
      left -= rem;
    } else {
      openAfter++;
      left = 0;
    }
  }
  return NettingPreview(
    owedToMe: owedToMe,
    iOwe: iOwe,
    offset: offset,
    openAfter: openAfter,
  );
}
