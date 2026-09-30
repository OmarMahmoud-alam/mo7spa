import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';

Future<void> showDeleteCategoryDialog(
  BuildContext context,
  CategoryModel category,
) {
  return _showDeleteDialog(
    context,
    title: "حذف التصنيف",
    message:
        "هل أنت متأكد من حذف '${category.name}'؟ سيتم حذف جميع التصنيفات الفرعية أيضاً.",
    onConfirm: () =>
        context.read<CategoriesBloc>().add(DeleteCategory(category.id)),
  );
}

Future<void> showDeleteSubCategoryDialog(
  BuildContext context,
  CategoryModel category,
  SubCategoryModel subCategory,
) {
  return _showDeleteDialog(
    context,
    title: "حذف التصنيف الفرعي",
    message: "هل أنت متأكد من حذف '${subCategory.name}'؟",
    onConfirm: () {
      final updatedCategory = category.copyWith(
        subCategories: category.subCategories
            .where((s) => s.id != subCategory.id)
            .toList(),
      );
      context.read<CategoriesBloc>().add(UpdateCategory(updatedCategory));
    },
  );
}

Future<void> _showDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
  required VoidCallback onConfirm,
}) {
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        title,
        style: TextStyles.font16BlackBold.copyWith(
          color: appColors.textPrimary,
        ),
      ),
      content: Text(
        message,
        style: TextStyles.font14BlackMedium.copyWith(
          color: appColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            "إلغاء",
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: appColors.error,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextButton(
            onPressed: () {
              onConfirm();
              Navigator.pop(ctx);
            },
            child: Text(
              "حذف",
              style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );
}
