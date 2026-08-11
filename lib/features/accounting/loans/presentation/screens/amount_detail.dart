import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

class AmountDetail extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;

  const AmountDetail({
    super.key,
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
