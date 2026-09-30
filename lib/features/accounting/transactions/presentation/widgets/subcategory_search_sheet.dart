import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/quick_add_category_sheet.dart';

class SubCategorySearchSheet extends StatefulWidget {
  const SubCategorySearchSheet({super.key});

  @override
  State<SubCategorySearchSheet> createState() => _SubCategorySearchSheetState();
}

class _SubCategorySearchSheetState extends State<SubCategorySearchSheet> {
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  Future<void> _addNew() async {
    final created = await showQuickAddCategorySheet(
      context,
      initialName: _searchQuery.trim(),
    );
    if (created != null && mounted) Navigator.pop(context, created);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoriesBloc, CategoriesState>(
      builder: (context, state) {
        List<CategoryModel> categories = [];
        if (state is CategoriesLoaded) {
          categories = state.categories;
        }

        final List<({CategoryModel category, SubCategoryModel sub})> allItems =
            [];

        for (var cat in categories) {
          for (var sub in cat.subCategories) {
            allItems.add((category: cat, sub: sub));
          }
        }

        final filtered = allItems.where((item) {
          final q = _searchQuery.toLowerCase();
          return item.sub.name.toLowerCase().contains(q) ||
              item.category.name.toLowerCase().contains(q);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: appColors.grey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText: "البحث في التصنيفات",
                      prefixIcon: Icon(Icons.search, color: appColors.primary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: appColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: appColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: appColors.primary,
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: appColors.surface,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: filtered.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return InkWell(
                      onTap: _addNew,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: appColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: appColors.primary),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_circle_outline,
                              color: appColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _searchQuery.trim().isEmpty
                                  ? "إضافة تصنيف جديد"
                                  : "إضافة '${_searchQuery.trim()}' كتصنيف جديد",
                              style: TextStyles.font14BlackBold.copyWith(
                                color: appColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final item = filtered[index - 1];
                  return InkWell(
                    onTap: () => Navigator.pop(context, item.sub),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: appColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: appColors.border.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Color(
                                item.category.color,
                              ).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              item.category.iconPoint,
                              color: Color(item.category.color),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.sub.name,
                                  style: TextStyles.font14BlackBold.copyWith(
                                    color: appColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  item.category.name,
                                  style: TextStyles.font12BlackLight.copyWith(
                                    color: appColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_left_rounded,
                            color: appColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }
}
