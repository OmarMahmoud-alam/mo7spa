import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/bento_tile.dart';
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

  String _subName(CategoryModel c) =>
      c.subCategories
          .where((s) => s.id == selectedSubCategoryId)
          .firstOrNull
          ?.name ??
      c.name;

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

        final category = categories
            .where((c) => c.id == selectedCategoryId)
            .firstOrNull;
        final chosen = selectedSubCategoryId != null && category != null;
        return BentoPickerTile(
          icon: category?.iconPoint ?? LucideIcons.shapes,
          label: chosen ? category.name : "التصنيف",
          value: chosen ? _subName(category) : "اختار",
          filled: chosen,
          placeholder: !chosen,
          onTap: () => _pick(context),
        );
      },
    );
  }
}
