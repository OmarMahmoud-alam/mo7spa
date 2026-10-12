import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

part 'category_model.g.dart';

@HiveType(typeId: AccountingHiveTypes.subCategory)
class SubCategoryModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String categoryId;

  @HiveField(2)
  final String name;

  const SubCategoryModel({
    required this.id,
    required this.categoryId,
    required this.name,
  });

  factory SubCategoryModel.fromJson(Map<String, dynamic> json) {
    return SubCategoryModel(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'categoryId': categoryId, 'name': name};
  }

  @override
  List<Object?> get props => [id, categoryId, name];
}

@HiveType(typeId: AccountingHiveTypes.category)
class CategoryModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int color;

  @HiveField(3)
  final IconData iconPoint;

  @HiveField(4)
  final bool isActive;

  @HiveField(5)
  final List<SubCategoryModel> subCategories;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.color,
    required this.iconPoint,
    this.isActive = true,
    this.subCategories = const [],
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      color: json['color'] as int,
      iconPoint: IconData(
        json['iconPoint'] as int,
        // Backups before custom icons only had Material icons.
        fontFamily: json['iconFamily'] as String? ?? 'MaterialIcons',
        fontPackage: json['iconPackage'] as String?,
      ),
      isActive: json['isActive'] as bool? ?? true,
      subCategories:
          (json['subCategories'] as List<dynamic>?)
              ?.map((e) => SubCategoryModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'iconPoint': iconPoint.codePoint,
      'iconFamily': iconPoint.fontFamily,
      'iconPackage': iconPoint.fontPackage,
      'isActive': isActive,
      'subCategories': subCategories.map((e) => e.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [
    id,
    name,
    color,
    iconPoint,
    isActive,
    subCategories,
  ];

  CategoryModel copyWith({
    String? id,
    String? name,
    int? color,
    IconData? iconPoint,
    bool? isActive,
    List<SubCategoryModel>? subCategories,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      iconPoint: iconPoint ?? this.iconPoint,
      isActive: isActive ?? this.isActive,
      subCategories: subCategories ?? this.subCategories,
    );
  }
}
