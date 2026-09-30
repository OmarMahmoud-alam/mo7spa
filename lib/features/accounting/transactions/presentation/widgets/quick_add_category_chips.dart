import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';

/// Choice chips for the first eight categories.
class QuickAddCategoryChips extends StatelessWidget {
  final List<CategoryModel> categories;
  final String? selectedCategoryId;
  final ValueChanged<String?> onChanged;

  const QuickAddCategoryChips({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'التصنيف',
          style: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: categories.take(8).map((cat) {
            final isSelected = selectedCategoryId == cat.id;
            return ChoiceChip(
              label: Text(cat.name),
              selected: isSelected,
              onSelected: (selected) => onChanged(selected ? cat.id : null),
              selectedColor: appColors.primary.withOpacity(0.2),
              backgroundColor: appColors.cardBackground,
              labelStyle: TextStyles.font14BlackMedium.copyWith(
                color: isSelected ? appColors.primary : appColors.textPrimary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isSelected ? appColors.primary : Colors.transparent,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
