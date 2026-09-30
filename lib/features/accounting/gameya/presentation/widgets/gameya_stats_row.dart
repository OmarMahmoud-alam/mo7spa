import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';

/// Total / monthly / remaining figures shown under the progress bar.
class GameyaStatsRow extends StatelessWidget {
  final double totalAmount;
  final double monthlyPayment;
  final int remainingMonths;

  const GameyaStatsRow({
    super.key,
    required this.totalAmount,
    required this.monthlyPayment,
    required this.remainingMonths,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _AmountDetail(
          label: "الإجمالي",
          amount: MoneyFormat.whole(totalAmount),
          color: appColors.textSecondary,
        ),
        _AmountDetail(
          label: "الشهري",
          amount: MoneyFormat.whole(monthlyPayment),
          color: appColors.primary,
        ),
        _AmountDetail(
          label: "المتبقي",
          amount: '$remainingMonths شهر',
          color: remainingMonths == 0 ? appColors.success : appColors.error,
        ),
      ],
    );
  }
}

class _AmountDetail extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;

  const _AmountDetail({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(amount, style: TextStyles.font14BlackBold.copyWith(color: color)),
      ],
    );
  }
}
