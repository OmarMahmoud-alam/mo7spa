import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

class LoanEmptyState extends StatelessWidget {
  final bool isGiven;

  const LoanEmptyState({super.key, required this.isGiven});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: (isGiven ? appColors.success : appColors.error)
                    .withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isGiven
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 56,
                color: isGiven ? appColors.success : appColors.error,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isGiven ? "لا توجد قروض مُعطاة" : "لا توجد قروض مأخوذة",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isGiven
                  ? "القروض التي أعطيتها ستظهر هنا"
                  : "القروض التي أخذتها ستظهر هنا",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
