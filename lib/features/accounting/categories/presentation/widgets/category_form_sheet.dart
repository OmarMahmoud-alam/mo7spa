import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_sheet_parts.dart';

/// Bottom sheet to add a category, or edit [category] when given.
Future<void> showCategorySheet(
  BuildContext context, {
  CategoryModel? category,
}) {
  final nameController = TextEditingController(text: category?.name ?? '');
  final color = category?.color ?? 0xFF2196F3;
  final iconPoint = category?.iconPoint ?? Icons.category_outlined;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CategorySheetFrame(
      children: [
        CategorySheetTitle(category == null ? "تصنيف جديد" : "تعديل التصنيف"),
        const SizedBox(height: 24),
        CategorySheetTextField(
          controller: nameController,
          label: "اسم التصنيف",
          icon: Icons.category_outlined,
        ),
        const SizedBox(height: 24),
        CategorySheetActions(
          onSave: () {
            if (nameController.text.isEmpty) return;
            final newCategory =
                category?.copyWith(name: nameController.text) ??
                CategoryModel(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  color: color,
                  iconPoint: iconPoint,
                );
            context.read<CategoriesBloc>().add(
              category == null
                  ? AddCategory(newCategory)
                  : UpdateCategory(newCategory),
            );
            Navigator.pop(ctx);
          },
        ),
      ],
    ),
  );
}
