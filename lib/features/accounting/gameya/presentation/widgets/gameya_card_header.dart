import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';

class GameyaCardHeader extends StatelessWidget {
  final GameyaModel gameya;
  final int remainingMonths;

  const GameyaCardHeader({
    super.key,
    required this.gameya,
    required this.remainingMonths,
  });

  @override
  Widget build(BuildContext context) {
    final color = appColors.primary;
    final hasRemaining = remainingMonths > 0;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.groups_rounded, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                gameya.name,
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                hasRemaining ? 'اضغط لدفع الشهر التالي' : 'مكتملة',
                style: TextStyles.font12BlackLight.copyWith(
                  color: hasRemaining
                      ? appColors.textSecondary
                      : appColors.success,
                  fontWeight: hasRemaining
                      ? FontWeight.normal
                      : FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        if (gameya.myTurn != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: appColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'دوري: ${gameya.myTurn}',
              style: TextStyles.font12BlackBold.copyWith(
                color: appColors.success,
              ),
            ),
          ),
      ],
    );
  }
}
