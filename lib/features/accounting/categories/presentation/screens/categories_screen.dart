import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart'
    as cat;
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';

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
    context.read<cat.CategoriesBloc>().add(cat.LoadCategories());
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
      body: BlocBuilder<cat.CategoriesBloc, cat.CategoriesState>(
        builder: (context, state) {
          if (state is cat.CategoriesLoaded) {
            if (state.categories.isEmpty) {
              return _buildEmptyState();
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: state.categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final category = state.categories[index];
                return _buildCategoryCard(context, category);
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
          onPressed: () => _showCategoryDialog(context),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, CategoryModel category) {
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
              _buildActionButton(
                icon: Icons.edit_outlined,
                color: appColors.blue,
                onTap: () => _showCategoryDialog(context, category: category),
              ),
              const SizedBox(width: 4),
              _buildActionButton(
                icon: Icons.delete_outline_rounded,
                color: appColors.error,
                onTap: () => _deleteCategory(context, category),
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
              (sub) => _buildSubCategoryItem(context, category, sub),
            ),
            _buildAddSubCategoryButton(context, category),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }

  Widget _buildSubCategoryItem(
    BuildContext context,
    CategoryModel category,
    SubCategoryModel sub,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: appColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: appColors.border.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Color(category.color),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                sub.name,
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ),
            _buildActionButton(
              icon: Icons.edit_outlined,
              color: appColors.blue,
              onTap: () =>
                  _showSubCategoryDialog(context, category, subCategory: sub),
            ),
            const SizedBox(width: 8),
            _buildActionButton(
              icon: Icons.delete_outline_rounded,
              color: appColors.error,
              onTap: () => _deleteSubCategory(context, category, sub),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddSubCategoryButton(
    BuildContext context,
    CategoryModel category,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: () => _showSubCategoryDialog(context, category),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: appColors.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: appColors.primary.withOpacity(0.2),
              style: BorderStyle.solid,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 18, color: appColors.primary),
              const SizedBox(width: 8),
              Text(
                "إضافة تصنيف فرعي",
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: appColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.category_outlined,
                size: 56,
                color: appColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "لا توجد تصنيفات",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "ابدأ بإضافة تصنيفك الأول لتنظيم معاملاتك",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryDialog(BuildContext context, {CategoryModel? category}) {
    final nameController = TextEditingController(text: category?.name ?? '');
    int color = category?.color ?? 0xFF2196F3;
    IconData iconPoint = category?.iconPoint ?? Icons.category_outlined;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        decoration: BoxDecoration(
          color: appColors.cardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: appColors.grey,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                category == null ? "تصنيف جديد" : "تعديل التصنيف",
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: "اسم التصنيف",
                  labelStyle: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                  prefixIcon: Icon(
                    Icons.category_outlined,
                    color: appColors.primary,
                  ),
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
                    borderSide: BorderSide(color: appColors.primary, width: 2),
                  ),
                  filled: true,
                  fillColor: appColors.surface,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: appColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        "إلغاء",
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [appColors.primary, appColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: appColors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          if (nameController.text.isNotEmpty) {
                            final newCategory =
                                category?.copyWith(name: nameController.text) ??
                                CategoryModel(
                                  id: DateTime.now().millisecondsSinceEpoch
                                      .toString(),
                                  name: nameController.text,
                                  color: color,
                                  iconPoint: iconPoint,
                                );

                            if (category == null) {
                              context.read<cat.CategoriesBloc>().add(
                                cat.AddCategory(newCategory),
                              );
                            } else {
                              context.read<cat.CategoriesBloc>().add(
                                cat.UpdateCategory(newCategory),
                              );
                            }
                            Navigator.pop(ctx);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          "حفظ",
                          style: TextStyles.font14BlackBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showSubCategoryDialog(
    BuildContext context,
    CategoryModel parentCategory, {
    SubCategoryModel? subCategory,
  }) {
    final nameController = TextEditingController(text: subCategory?.name ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        decoration: BoxDecoration(
          color: appColors.cardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: appColors.grey,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                subCategory == null
                    ? "تصنيف فرعي جديد"
                    : "تعديل التصنيف الفرعي",
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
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
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: "اسم التصنيف الفرعي",
                  labelStyle: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                  prefixIcon: Icon(
                    Icons.subdirectory_arrow_left,
                    color: appColors.primary,
                  ),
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
                    borderSide: BorderSide(color: appColors.primary, width: 2),
                  ),
                  filled: true,
                  fillColor: appColors.surface,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: appColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        "إلغاء",
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [appColors.primary, appColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: appColors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          if (nameController.text.isNotEmpty) {
                            List<SubCategoryModel> newSubCategories;
                            if (subCategory == null) {
                              final newSub = SubCategoryModel(
                                id: DateTime.now().millisecondsSinceEpoch
                                    .toString(),
                                categoryId: parentCategory.id,
                                name: nameController.text,
                              );
                              newSubCategories = [
                                ...parentCategory.subCategories,
                                newSub,
                              ];
                            } else {
                              newSubCategories = parentCategory.subCategories
                                  .map((s) {
                                    if (s.id == subCategory.id) {
                                      return SubCategoryModel(
                                        id: s.id,
                                        categoryId: s.categoryId,
                                        name: nameController.text,
                                      );
                                    }
                                    return s;
                                  })
                                  .toList();
                            }

                            final updatedCategory = parentCategory.copyWith(
                              subCategories: newSubCategories,
                            );
                            context.read<cat.CategoriesBloc>().add(
                              cat.UpdateCategory(updatedCategory),
                            );
                            Navigator.pop(ctx);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          "حفظ",
                          style: TextStyles.font14BlackBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteCategory(BuildContext context, CategoryModel category) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "حذف التصنيف",
          style: TextStyles.font16BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        content: Text(
          "هل أنت متأكد من حذف '${category.name}'؟ سيتم حذف جميع التصنيفات الفرعية أيضاً.",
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
                context.read<cat.CategoriesBloc>().add(
                  cat.DeleteCategory(category.id),
                );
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

  void _deleteSubCategory(
    BuildContext context,
    CategoryModel category,
    SubCategoryModel subCategory,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "حذف التصنيف الفرعي",
          style: TextStyles.font16BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        content: Text(
          "هل أنت متأكد من حذف '${subCategory.name}'؟",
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
                final newSubCategories = category.subCategories
                    .where((s) => s.id != subCategory.id)
                    .toList();
                final updatedCategory = category.copyWith(
                  subCategories: newSubCategories,
                );
                context.read<cat.CategoriesBloc>().add(
                  cat.UpdateCategory(updatedCategory),
                );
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
}
