import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_sheet_parts.dart';

/// Bottom sheet to add a sub-category to [parentCategory], or edit
/// [subCategory] when given.
Future<void> showSubCategorySheet(
  BuildContext context,
  CategoryModel parentCategory, {
  SubCategoryModel? subCategory,
}) {
  final nameController = TextEditingController(text: subCategory?.name ?? '');

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CategorySheetFrame(
      children: [
        CategorySheetTitle(
          subCategory == null ? "تصنيف فرعي جديد" : "تعديل التصنيف الفرعي",
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Color(parentCategory.color).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            parentCategory.name,
            style: TextStyles.font12BlackBold.copyWith(
              color: Color(parentCategory.color),
            ),
          ),
        ),
        const SizedBox(height: 24),
        CategorySheetTextField(
          controller: nameController,
          label: "اسم التصنيف الفرعي",
          icon: Icons.subdirectory_arrow_left,
        ),
        const SizedBox(height: 24),
        CategorySheetActions(
          onSave: () {
            if (nameController.text.isEmpty) return;
            final newSubCategories = subCategory == null
                ? [
                    ...parentCategory.subCategories,
                    SubCategoryModel(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      categoryId: parentCategory.id,
                      name: nameController.text,
                    ),
                  ]
                : parentCategory.subCategories
                      .map(
                        (s) => s.id == subCategory.id
                            ? SubCategoryModel(
                                id: s.id,
                                categoryId: s.categoryId,
                                name: nameController.text,
                              )
                            : s,
                      )
                      .toList();
            context.read<CategoriesBloc>().add(
              UpdateCategory(
                parentCategory.copyWith(subCategories: newSubCategories),
              ),
            );
            Navigator.pop(ctx);
          },
        ),
      ],
    ),
  );
}
