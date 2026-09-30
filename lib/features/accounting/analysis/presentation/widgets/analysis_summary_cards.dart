import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';

/// Income, expense and net balance cards shown side by side.
class AnalysisSummaryCards extends StatelessWidget {
  final int totalIncome;
  final int totalExpense;
  final int netBalance;

  const AnalysisSummaryCards({
    super.key,
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            title: 'الإيرادات',
            amount: totalIncome,
            color: appColors.success,
            icon: Icons.arrow_downward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            title: 'المصروفات',
            amount: totalExpense,
            color: appColors.error,
            icon: Icons.arrow_upward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            title: 'الصافي',
            amount: netBalance,
            color: netBalance >= 0 ? appColors.success : appColors.error,
            icon: Icons.account_balance_wallet_outlined,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final int amount;
  final Color color;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyles.font12BlackLight.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              MoneyFormat.whole(amount / 100),
              style: TextStyles.font16BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
