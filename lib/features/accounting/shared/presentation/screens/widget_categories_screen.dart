import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/services/home_widget_service.dart';

class WidgetCategoriesScreen extends StatefulWidget {
  const WidgetCategoriesScreen({super.key});

  @override
  State<WidgetCategoriesScreen> createState() => _WidgetCategoriesScreenState();
}

class _WidgetCategoriesScreenState extends State<WidgetCategoriesScreen> {
  List<String> _selectedIds = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSelectedIds();
    context.read<CategoriesBloc>().add(LoadCategories());
  }

  Future<void> _loadSelectedIds() async {
    final storage = locator<StorageService>();
    final List<dynamic>? storedIds = await storage.getData(
      key: 'widget_category_ids',
    );
    if (storedIds != null) {
      setState(() {
        _selectedIds = storedIds.cast<String>();
      });
    }
    setState(() {
      _isLoading = false;
    });
  }

  void _toggleCategory(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        if (_selectedIds.length < 4) {
          _selectedIds.add(id);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("لا يمكن اختيار أكثر من ٤ تصنيفات"),
              backgroundColor: appColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    });
  }

  Future<void> _saveSelection(List<CategoryModel> categories) async {
    final storage = locator<StorageService>();
    await storage.saveData(key: 'widget_category_ids', value: _selectedIds);
    await HomeWidgetService.syncTopCategories(categories);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text("تم حفظ التصنيفات بنجاح"),
          ],
        ),
        backgroundColor: appColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "تصنيفات الويدجت",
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
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: appColors.primary))
          : BlocBuilder<CategoriesBloc, CategoriesState>(
              builder: (context, state) {
                if (state is CategoriesLoaded) {
                  final activeCategories = state.categories
                      .where((c) => c.isActive)
                      .toList();
                  if (activeCategories.isEmpty) {
                    return Center(
                      child: Text(
                        "لا توجد تصنيفات نشطة",
                        style: TextStyles.font16BlackBold.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          "اختر حتى ٤ تصنيفات للظهور في الويدجت على الشاشة الرئيسية",
                          style: TextStyles.font14BlackMedium.copyWith(
                            color: appColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          physics: const BouncingScrollPhysics(),
                          itemCount: activeCategories.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final category = activeCategories[index];
                            final isSelected = _selectedIds.contains(
                              category.id,
                            );

                            return InkWell(
                              onTap: () => _toggleCategory(category.id),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: appColors.cardBackground,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isSelected
                                        ? appColors.primary
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: appColors.shadow.withOpacity(0.06),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Color(
                                          category.color,
                                        ).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        category.iconPoint,
                                        color: Color(category.color),
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        category.name,
                                        style: TextStyles.font14BlackBold
                                            .copyWith(
                                              color: appColors.textPrimary,
                                            ),
                                      ),
                                    ),
                                    if (isSelected)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: appColors.primary,
                                      )
                                    else
                                      Icon(
                                        Icons.circle_outlined,
                                        color: appColors.border,
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                appColors.primary,
                                appColors.primaryDark,
                              ],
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
                            onPressed: () => _saveSelection(state.categories),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              "حفظ التغييرات",
                              style: TextStyles.font16BlackBold.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }
                return Center(
                  child: CircularProgressIndicator(color: appColors.primary),
                );
              },
            ),
    );
  }
}
