import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_sheet_parts.dart';

const _newCategoryKey = '__new__';

/// Creates a sub-category (and its parent category when needed) without leaving
/// the transaction form. Pops the created [SubCategoryModel] so the caller can
/// select it right away.
Future<SubCategoryModel?> showQuickAddCategorySheet(
  BuildContext context, {
  String initialName = '',
}) {
  final bloc = context.read<CategoriesBloc>();
  final state = bloc.state;
  final categories = state is CategoriesLoaded
      ? state.categories
      : <CategoryModel>[];

  return showModalBottomSheet<SubCategoryModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _QuickAddBody(
      bloc: bloc,
      categories: categories,
      initialName: initialName,
    ),
  );
}

class _QuickAddBody extends StatefulWidget {
  final CategoriesBloc bloc;
  final List<CategoryModel> categories;
  final String initialName;

  const _QuickAddBody({
    required this.bloc,
    required this.categories,
    required this.initialName,
  });

  @override
  State<_QuickAddBody> createState() => _QuickAddBodyState();
}

class _QuickAddBodyState extends State<_QuickAddBody> {
  late final _subController = TextEditingController(text: widget.initialName);
  final _categoryController = TextEditingController();
  late String _parentKey = widget.categories.isEmpty
      ? _newCategoryKey
      : widget.categories.first.id;

  @override
  void dispose() {
    _subController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _save() {
    final subName = _subController.text.trim();
    final isNew = _parentKey == _newCategoryKey;
    final categoryName = _categoryController.text.trim();
    if (subName.isEmpty || (isNew && categoryName.isEmpty)) return;

    final stamp = DateTime.now().millisecondsSinceEpoch;
    if (isNew) {
      final catId = stamp.toString();
      final sub = SubCategoryModel(
        id: '${stamp + 1}',
        categoryId: catId,
        name: subName,
      );
      widget.bloc.add(
        AddCategory(
          CategoryModel(
            id: catId,
            name: categoryName,
            color: 0xFF2196F3,
            iconPoint: Icons.category_outlined,
            subCategories: [sub],
          ),
        ),
      );
      Navigator.pop(context, sub);
    } else {
      final parent = widget.categories.firstWhere((c) => c.id == _parentKey);
      final sub = SubCategoryModel(
        id: stamp.toString(),
        categoryId: parent.id,
        name: subName,
      );
      widget.bloc.add(
        UpdateCategory(
          parent.copyWith(subCategories: [...parent.subCategories, sub]),
        ),
      );
      Navigator.pop(context, sub);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = _parentKey == _newCategoryKey;
    return CategorySheetFrame(
      children: [
        const CategorySheetTitle("تصنيف جديد"),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          value: _parentKey,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: "التصنيف الرئيسي",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: appColors.surface,
          ),
          items: [
            for (final c in widget.categories)
              DropdownMenuItem(value: c.id, child: Text(c.name)),
            DropdownMenuItem(
              value: _newCategoryKey,
              child: Text(
                "+ تصنيف رئيسي جديد",
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.primary,
                ),
              ),
            ),
          ],
          onChanged: (v) => setState(() => _parentKey = v ?? _parentKey),
        ),
        if (isNew) ...[
          const SizedBox(height: 16),
          CategorySheetTextField(
            controller: _categoryController,
            label: "اسم التصنيف الرئيسي",
            icon: Icons.category_outlined,
          ),
        ],
        const SizedBox(height: 16),
        CategorySheetTextField(
          controller: _subController,
          label: "اسم التصنيف",
          icon: Icons.subdirectory_arrow_left,
        ),
        const SizedBox(height: 24),
        CategorySheetActions(onSave: _save),
      ],
    );
  }
}
