import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/analysis/data/models/analysis_models.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_card.dart';

/// Highest-spending categories as labelled progress bars.
class AnalysisTopCategories extends StatelessWidget {
  final List<CategoryData> categories;

  const AnalysisTopCategories({super.key, required this.categories});

  @override
  Widget build(BuildContext context) {
    final maxAmount = categories.isNotEmpty ? categories.first.totalAmount : 1;

    return AnalysisCard(
      title: 'أعلى الفئات إنفاقاً',
      children: [
        const SizedBox(height: 16),
        ...categories.map((cat) {
          final percentage = (cat.totalAmount / maxAmount) * 100;
          return _TopCategoryRow(cat: cat, percentage: percentage);
        }),
      ],
    );
  }
}

class _TopCategoryRow extends StatelessWidget {
  final CategoryData cat;
  final double percentage;

  const _TopCategoryRow({required this.cat, required this.percentage});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Color(cat.color),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    cat.name,
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                MoneyFormat.whole(cat.totalAmount / 100),
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage / 100,
              backgroundColor: appColors.border.withOpacity(0.3),
              valueColor: AlwaysStoppedAnimation(Color(cat.color)),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}
