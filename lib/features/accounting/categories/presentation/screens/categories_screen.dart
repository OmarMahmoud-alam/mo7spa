import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/categories_empty_state.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_card.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_delete_dialogs.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_form_sheet.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/sub_category_form_sheet.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    _onLoadCategories();
  }

  void _onLoadCategories() {
    context.read<CategoriesBloc>().add(LoadCategories());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "التصنيفات",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: appColors.textPrimary,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: BlocBuilder<CategoriesBloc, CategoriesState>(
        builder: (context, state) {
          if (state is CategoriesLoaded) {
            if (state.categories.isEmpty) {
              return const CategoriesEmptyState();
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: state.categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final category = state.categories[index];
                return CategoryCard(
                  category: category,
                  onEdit: () => showCategorySheet(context, category: category),
                  onDelete: () => showDeleteCategoryDialog(context, category),
                  onAddSubCategory: () =>
                      showSubCategorySheet(context, category),
                  onEditSubCategory: (sub) =>
                      showSubCategorySheet(context, category, subCategory: sub),
                  onDeleteSubCategory: (sub) =>
                      showDeleteSubCategoryDialog(context, category, sub),
                );
              },
            );
          }
          return Center(
            child: CircularProgressIndicator(color: appColors.primary),
          );
        },
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [appColors.primary, appColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: appColors.primary.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () => showCategorySheet(context),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
