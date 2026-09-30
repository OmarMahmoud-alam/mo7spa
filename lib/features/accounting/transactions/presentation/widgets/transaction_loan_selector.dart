import 'package:flutter/material.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_dropdown_field.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_error_banner.dart';

/// Remaining (unrepaid) amount of [loan], in cents.
int loanRemainingCents(
  TransactionModel loan,
  List<TransactionModel> allTransactions,
) {
  int repaid = 0;
  for (var r in allTransactions.where(
    (t) => t.relatedTransactionId == loan.id,
  )) {
    repaid += r.amount;
  }
  return loan.amount - repaid;
}

/// Dropdown of active loans that can be repaid / collected.
class TransactionLoanSelector extends StatelessWidget {
  final TransactionType type;
  final List<TransactionModel> allTransactions;
  final String? selectedLoanId;

  /// Called with the chosen loan id and its remaining amount in cents.
  final void Function(String loanId, int remainingCents) onSelected;

  const TransactionLoanSelector({
    super.key,
    required this.type,
    required this.allTransactions,
    required this.selectedLoanId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final neededType = type == TransactionType.repayLoan
        ? TransactionType.getLoan
        : TransactionType.giveLoan;

    final loans = allTransactions
        .where(
          (t) =>
              t.type == neededType &&
              loanRemainingCents(t, allTransactions) > 0,
        )
        .toList();

    if (loans.isEmpty) {
      return const TransactionErrorBanner(
        icon: Icons.info_outline,
        message: "لا توجد قروض نشطة",
      );
    }

    return TransactionDropdownField<String>(
      label: "اختر القرض",
      icon: Icons.receipt_long_outlined,
      value: selectedLoanId,
      items: loans.map((l) {
        final remaining = loanRemainingCents(l, allTransactions) / 100.0;
        final noteShort = (l.note != null && l.note!.isNotEmpty)
            ? " - ${l.note}"
            : "";
        return DropdownMenuItem(
          value: l.id,
          child: Text(
            "${l.amount / 100} (متبقي: $remaining)$noteShort",
            style: const TextStyle(fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (val) {
        if (val == null) return;
        final loan = loans.firstWhere((e) => e.id == val);
        onSelected(val, loanRemainingCents(loan, allTransactions));
      },
    );
  }
}
