import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

class CategoriesEmptyState extends StatelessWidget {
  const CategoriesEmptyState({super.key});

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
                color: appColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.category_outlined,
                size: 56,
                color: appColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "لا توجد تصنيفات",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "ابدأ بإضافة تصنيفك الأول لتنظيم معاملاتك",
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
