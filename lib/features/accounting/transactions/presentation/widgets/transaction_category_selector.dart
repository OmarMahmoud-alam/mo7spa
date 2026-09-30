import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/subcategory_search_sheet.dart';

/// Tappable field that opens the sub-category search sheet.
class TransactionCategorySelector extends StatelessWidget {
  final String? selectedCategoryId;
  final String? selectedSubCategoryId;
  final ValueChanged<SubCategoryModel> onSelected;

  const TransactionCategorySelector({
    super.key,
    required this.selectedCategoryId,
    required this.selectedSubCategoryId,
    required this.onSelected,
  });

  String _displayText(List<CategoryModel> categories) {
    if (selectedSubCategoryId != null && categories.isNotEmpty) {
      for (var c in categories) {
        try {
          final sub = c.subCategories.firstWhere(
            (s) => s.id == selectedSubCategoryId,
          );
          return "${c.name} > ${sub.name}";
        } catch (_) {}
      }
    } else if (selectedCategoryId != null && categories.isNotEmpty) {
      try {
        return categories.firstWhere((c) => c.id == selectedCategoryId).name;
      } catch (_) {}
    }
    return "اختر التصنيف";
  }

  Future<void> _pick(BuildContext context) async {
    final result = await showModalBottomSheet<SubCategoryModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: appColors.cardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SubCategorySearchSheet(),
      ),
    );
    if (result != null) onSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoriesBloc, CategoriesState>(
      builder: (context, state) {
        List<CategoryModel> categories = [];
        if (state is CategoriesLoaded) {
          categories = state.categories;
        }

        return InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(Icons.category_outlined, color: appColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "التصنيف",
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _displayText(categories),
                        style: TextStyles.font14BlackMedium.copyWith(
                          color: selectedSubCategoryId != null
                              ? appColors.textPrimary
                              : appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.search_rounded, color: appColors.textSecondary),
              ],
            ),
          ),
        );
      },
    );
  }
}
