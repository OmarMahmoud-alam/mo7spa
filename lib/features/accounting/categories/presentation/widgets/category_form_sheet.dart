import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_appearance_picker.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_sheet_parts.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';

/// Bottom sheet to add a category, or edit [category] when given.
Future<void> showCategorySheet(
  BuildContext context, {
  CategoryModel? category,
}) {
  final nameController = TextEditingController(text: category?.name ?? '');
  var color = category?.color ?? categoryColors[1];
  var iconPoint = category?.iconPoint ?? categoryIcons.first;
  final budgets = locator.isRegistered<BudgetRepository>()
      ? locator<BudgetRepository>()
      : null;
  final currentBudget = category == null
      ? null
      : budgets?.budgetOf(category.id);
  final budgetController = TextEditingController(
    text: currentBudget == null
        ? ''
        : (currentBudget % 100 == 0
              ? '${currentBudget ~/ 100}'
              : (currentBudget / 100).toStringAsFixed(2)),
  );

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
          if (budgets != null) ...[
            const SizedBox(height: 20),
            CategorySheetTextField(
              controller: budgetController,
              label: "الميزانية الشهرية (اختياري)",
              icon: Icons.account_balance_wallet_outlined,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ],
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
              // Empty (or invalid) clears the budget; it never blocks saving.
              final cents = BudgetText.parseCents(budgetController.text);
              if (budgets != null && (cents != currentBudget)) {
                if (cents == null) {
                  budgets.remove(newCategory.id);
                } else {
                  budgets.setBudget(newCategory.id, cents);
                }
              }
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    ),
  );
}
