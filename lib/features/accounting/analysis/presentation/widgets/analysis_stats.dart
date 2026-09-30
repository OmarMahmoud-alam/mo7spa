import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_card.dart';

/// Extra figures: average daily spending, peak day, transaction count.
class AnalysisStats extends StatelessWidget {
  final AnalysisLoaded state;

  const AnalysisStats({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnalysisCard(
      title: 'إحصائيات إضافية',
      children: [
        const SizedBox(height: 16),
        _StatRow(
          icon: Icons.calendar_today_outlined,
          label: 'متوسط الإنفاق اليومي',
          value: '${MoneyFormat.whole(state.averageDailySpending / 100)} ج.م',
          color: appColors.blue,
        ),
        const Divider(height: 24),
        _StatRow(
          icon: Icons.trending_up_rounded,
          label: 'أعلى يوم إنفاقاً',
          value: state.highestSpendingDay != null
              ? DateFormat(
                  'dd MMM yyyy',
                  'ar',
                ).format(state.highestSpendingDay!)
              : '-',
          color: appColors.orange,
        ),
        const Divider(height: 24),
        _StatRow(
          icon: Icons.attach_money_rounded,
          label: 'أعلى مبلغ يومي',
          value: '${MoneyFormat.whole(state.highestSpendingAmount / 100)} ج.م',
          color: appColors.error,
        ),
        const Divider(height: 24),
        _StatRow(
          icon: Icons.receipt_long_outlined,
          label: 'عدد المعاملات',
          value: '${state.transactionCount}',
          color: appColors.primary,
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyles.font14BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
