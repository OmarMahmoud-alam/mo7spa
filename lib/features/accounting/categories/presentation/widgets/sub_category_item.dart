import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_action_button.dart';

class SubCategoryItem extends StatelessWidget {
  final CategoryModel category;
  final SubCategoryModel subCategory;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SubCategoryItem({
    super.key,
    required this.category,
    required this.subCategory,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: appColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: appColors.border.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Color(category.color),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                subCategory.name,
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ),
            CategoryActionButton(
              icon: Icons.edit_outlined,
              color: appColors.blue,
              onTap: onEdit,
            ),
            const SizedBox(width: 8),
            CategoryActionButton(
              icon: Icons.delete_outline_rounded,
              color: appColors.error,
              onTap: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class AddSubCategoryButton extends StatelessWidget {
  final VoidCallback onTap;

  const AddSubCategoryButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: appColors.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: appColors.primary.withOpacity(0.2),
              style: BorderStyle.solid,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 18, color: appColors.primary),
              const SizedBox(width: 8),
              Text(
                "إضافة تصنيف فرعي",
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
