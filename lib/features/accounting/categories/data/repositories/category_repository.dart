import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import '../models/category_model.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';

class CategoryRepository implements BaseHiveRepository<CategoryModel> {
  static const String boxName = 'categories_box';
  late Box<CategoryModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<CategoryModel>(boxName);

    // Seed data if empty (basic)
    if (_box.isEmpty) {
      await _seedDefaultCategories();
    }
  }

  @override
  List<CategoryModel> getAll() => _box.values.toList();

  @override
  CategoryModel? get(String id) => _box.get(id);

  @override
  Future<void> add(CategoryModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, CategoryModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> _seedDefaultCategories() async {
    final categories = [
      CategoryModel(
        id: 'c_1',
        name: 'Food',
        color: 0xFFFF5722,
        iconPoint: Icons.fastfood,
        subCategories: [
          SubCategoryModel(id: 'S_1', categoryId: 'c_1', name: 'Groceries'),
          SubCategoryModel(id: 'S_2', categoryId: 'c_1', name: 'Restaurant'),
          SubCategoryModel(id: 'S_3', categoryId: 'c_1', name: 'Meat'),
          SubCategoryModel(id: 'S_4', categoryId: 'c_1', name: 'Healthy Food'),
        ],
      ),
      CategoryModel(
        id: 'c_2',
        name: 'Transport',
        color: 0xFF2196F3,

        iconPoint: Icons.directions_bus,
        subCategories: [
          SubCategoryModel(id: 'S_5', categoryId: 'c_2', name: 'Bus'),
          SubCategoryModel(id: 'S_6', categoryId: 'c_2', name: 'Fuel'),
          SubCategoryModel(id: 'S_7', categoryId: 'c_2', name: 'Train'),
          SubCategoryModel(id: 'S_8', categoryId: 'c_2', name: 'taxi -toktok'),
        ],
      ),
      CategoryModel(
        id: 'c_3',
        name: '30zoma',
        color: 0xFF4CAF50,
        iconPoint: Icons.monetization_on,
        isActive: true,
        subCategories: [
          SubCategoryModel(id: 'S_9', categoryId: 'c_3', name: 'Family'),
          SubCategoryModel(id: 'S_10', categoryId: 'c_3', name: 'Friends'),
          SubCategoryModel(id: 'S_11', categoryId: 'c_3', name: 'Other'),
        ],
      ),

      CategoryModel(
        id: 'c_4',
        name: 'Suppliers',
        color: 0xFF9C27B0,
        iconPoint: Icons.shopping_cart,
        subCategories: [
          SubCategoryModel(id: 'S_12', categoryId: 'c_4', name: 'Clothing'),
          SubCategoryModel(
            id: 'S_13',
            categoryId: 'c_4',
            name: 'phone supplier',
          ),
          SubCategoryModel(id: 'S_14', categoryId: 'c_4', name: 'Books'),
          SubCategoryModel(
            id: 'S_16',
            categoryId: 'c_4',
            name: 'Home Appliances',
          ),
          SubCategoryModel(id: 'S_15', categoryId: 'c_4', name: 'OTHERS'),
        ],
      ),
      CategoryModel(
        id: 'c_5',
        name: 'HADYA',
        color: 0xFF9C27B0,
        iconPoint: Icons.shopping_cart,
        subCategories: [
          SubCategoryModel(id: 'S_17', categoryId: 'c_5', name: 'FAMILY'),
          SubCategoryModel(id: 'S_18', categoryId: 'c_5', name: 'FRIENDS'),
          SubCategoryModel(id: 'S_19', categoryId: 'c_5', name: 'OTHERS'),
        ],
      ),
    ];

    for (var c in categories) {
      await _box.put(c.id, c);
    }
  }
}
