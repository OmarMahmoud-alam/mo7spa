import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_appearance_picker.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_sheet_parts.dart';

/// Bottom sheet to add a category, or edit [category] when given.
Future<void> showCategorySheet(
  BuildContext context, {
  CategoryModel? category,
}) {
  final nameController = TextEditingController(text: category?.name ?? '');
  var color = category?.color ?? categoryColors[1];
  var iconPoint = category?.iconPoint ?? categoryIcons.first;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => CategorySheetFrame(
        children: [
          CategorySheetTitle(category == null ? "تصنيف جديد" : "تعديل التصنيف"),
          const SizedBox(height: 24),
          CategorySheetTextField(
            controller: nameController,
            label: "اسم التصنيف",
            icon: iconPoint,
          ),
          const SizedBox(height: 20),
          CategoryAppearancePicker(
            icon: iconPoint,
            color: color,
            onIcon: (v) => setSheetState(() => iconPoint = v),
            onColor: (v) => setSheetState(() => color = v),
          ),
          const SizedBox(height: 24),
          CategorySheetActions(
            onSave: () {
              if (nameController.text.isEmpty) return;
              final newCategory =
                  category?.copyWith(
                    name: nameController.text,
                    color: color,
                    iconPoint: iconPoint,
                  ) ??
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
    ),
  );
}
