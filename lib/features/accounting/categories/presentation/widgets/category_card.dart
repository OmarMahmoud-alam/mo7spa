import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_action_button.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/sub_category_item.dart';

class CategoryCard extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddSubCategory;
  final void Function(SubCategoryModel sub) onEditSubCategory;
  final void Function(SubCategoryModel sub) onDeleteSubCategory;

  const CategoryCard({
    super.key,
    required this.category,
    required this.onEdit,
    required this.onDelete,
    required this.onAddSubCategory,
    required this.onEditSubCategory,
    required this.onDeleteSubCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Color(category.color).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              category.iconPoint,
              color: Color(category.color),
              size: 22,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  category.name,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
              ),
              CategoryActionButton(
                icon: Icons.edit_outlined,
                color: appColors.blue,
                onTap: onEdit,
              ),
              const SizedBox(width: 4),
              CategoryActionButton(
                icon: Icons.delete_outline_rounded,
                color: appColors.error,
                onTap: onDelete,
              ),
            ],
          ),
          subtitle: Text(
            "${category.subCategories.length} تصنيف فرعي",
            style: TextStyles.font12BlackLight.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          children: [
            const Divider(height: 1),
            ...category.subCategories.map(
              (sub) => SubCategoryItem(
                category: category,
                subCategory: sub,
                onEdit: () => onEditSubCategory(sub),
                onDelete: () => onDeleteSubCategory(sub),
              ),
            ),
            AddSubCategoryButton(onTap: onAddSubCategory),
          ],
        ),
      ),
    );
  }
}
