import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Compact loan row with a progress bar; tap opens the loan details sheet.
class PersonLoanTile extends StatelessWidget {
  final TransactionModel loan;
  final int remaining;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selectionMode;
  final bool selected;

  const PersonLoanTile({
    super.key,
    required this.loan,
    required this.remaining,
    required this.onTap,
    this.onLongPress,
    this.selectionMode = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final isGiven = loan.type == TransactionType.giveLoan;
    final color = isGiven ? appColors.success : appColors.error;
    final settled = remaining <= 0;
    final paid = loan.amount - remaining;
    final progress = loan.amount == 0
        ? 1.0
        : (paid / loan.amount).clamp(0.0, 1.0);
    final title = (loan.loanTitle?.isNotEmpty ?? false)
        ? loan.loanTitle!
        : (isGiven ? "قرض مُعطى" : "قرض مأخوذ");

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? color : Colors.transparent,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    if (selectionMode)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: Icon(
                          selected ? Icons.check_circle : Icons.circle_outlined,
                          color: selected ? color : appColors.textSecondary,
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withOpacity(settled ? 0.06 : 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isGiven
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        color: settled ? appColors.textSecondary : color,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.font14BlackBold.copyWith(
                              color: appColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "${isGiven ? "مُعطى" : "مأخوذ"} • "
                            "${DateFormat('dd MMM yyyy', 'ar').format(loan.date)}",
                            style: TextStyles.font12BlackLight.copyWith(
                              color: appColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (settled)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: appColors.success.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "مسدد ✓",
                              style: TextStyles.font12BlackBold.copyWith(
                                color: appColors.success,
                              ),
                            ),
                          )
                        else ...[
                          Text(
                            MoneyFormat.decimal(remaining / 100),
                            style: TextStyles.font16BlackBold.copyWith(
                              color: color,
                            ),
                          ),
                          Text(
                            "متبقي",
                            style: TextStyles.font12BlackLight.copyWith(
                              color: appColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: color.withOpacity(0.1),
                    valueColor: AlwaysStoppedAnimation(
                      settled ? appColors.success : color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
