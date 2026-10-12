import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';

void main() {
  CategoryModel withIcon(IconData icon) =>
      CategoryModel(id: 'c1', name: 'Food', color: 0xFF0E7C66, iconPoint: icon);

  test('custom (Lucide) icon survives a JSON round trip', () {
    final c = withIcon(LucideIcons.utensils);
    expect(CategoryModel.fromJson(c.toJson()).iconPoint, LucideIcons.utensils);
  });

  test('old backups without icon font still load Material icons', () {
    final json = withIcon(Icons.fastfood).toJson()
      ..remove('iconFamily')
      ..remove('iconPackage');
    expect(CategoryModel.fromJson(json).iconPoint, Icons.fastfood);
  });
}
