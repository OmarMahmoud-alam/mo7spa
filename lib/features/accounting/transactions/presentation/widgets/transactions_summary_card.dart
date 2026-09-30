import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Income / expense totals row shown above the transactions list.
class TransactionsSummaryCards extends StatelessWidget {
  final List<TransactionModel> transactions;

  const TransactionsSummaryCards({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    final (totalIncome, totalExpense) = const AnalysisCalculator().totals(
      transactions,
    );

    return Row(
      children: [
        Expanded(
          child: TransactionsSummaryCard(
            title: "إجمالي الدخل",
            amount: totalIncome,
            color: appColors.success,
            icon: Icons.arrow_downward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TransactionsSummaryCard(
            title: "إجمالي الصرف",
            amount: totalExpense,
            color: appColors.error,
            icon: Icons.arrow_upward_rounded,
          ),
        ),
      ],
    );
  }
}

class TransactionsSummaryCard extends StatelessWidget {
  final String title;
  final int amount;
  final Color color;
  final IconData icon;

  const TransactionsSummaryCard({
    super.key,
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
                Text(
                  MoneyFormat.decimal(amount / 100),
                  style: TextStyles.font14BlackBold.copyWith(color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
