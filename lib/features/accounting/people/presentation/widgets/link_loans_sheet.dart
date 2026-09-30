import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Multi-select of loans that have no person yet. Returns the chosen loan ids.
Future<List<String>?> showLinkLoansSheet(
  BuildContext context,
  List<TransactionModel> loans,
  List<TransactionModel> all,
) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _LinkLoansSheet(loans: loans, all: all),
  );
}

class _LinkLoansSheet extends StatefulWidget {
  final List<TransactionModel> loans;
  final List<TransactionModel> all;

  const _LinkLoansSheet({required this.loans, required this.all});

  @override
  State<_LinkLoansSheet> createState() => _LinkLoansSheetState();
}

class _LinkLoansSheetState extends State<_LinkLoansSheet> {
  final _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: appColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  "ربط قروض موجودة",
                  style: TextStyles.font18BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  "اختر القروض التي تريد ربطها بهذا الشخص",
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [for (final l in widget.loans) _row(l)],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: _selected.isEmpty
                        ? null
                        : LinearGradient(
                            colors: [appColors.primary, appColors.primaryDark],
                          ),
                    color: _selected.isEmpty ? appColors.border : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _selected.isEmpty
                        ? null
                        : () => Navigator.pop(context, _selected.toList()),
                    child: Text(
                      _selected.isEmpty
                          ? "اختر قرضًا للربط"
                          : "ربط ${_selected.length} قرض",
                      style: TextStyles.font14BlackBold.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(TransactionModel l) {
    final isGiven = l.type == TransactionType.giveLoan;
    final color = isGiven ? appColors.success : appColors.error;
    final selected = _selected.contains(l.id);
    final remaining = calculateRemaining(l, widget.all);
    final title = (l.loanTitle?.isNotEmpty ?? false)
        ? l.loanTitle!
        : (isGiven ? "قرض مُعطى" : "قرض مأخوذ");

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(
          () => selected ? _selected.remove(l.id) : _selected.add(l.id),
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? color.withOpacity(0.07) : appColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : appColors.border.withOpacity(0.5),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isGiven
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 18,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyles.font14BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    Text(
                      "${isGiven ? "مُعطى" : "مأخوذ"} • متبقي "
                      "${MoneyFormat.decimal((remaining < 0 ? 0 : remaining) / 100)}",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? color : appColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
