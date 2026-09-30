import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';

class MockCategoryRepository extends Mock implements CategoryRepository {}

void main() {
  late MockCategoryRepository repo;
  const cat = CategoryModel(
    id: 'c1',
    name: 'Food',
    color: 0xFF111111,
    iconPoint: Icons.fastfood,
  );
  const cat2 = CategoryModel(
    id: 'c2',
    name: 'Fun',
    color: 0xFF222222,
    iconPoint: Icons.games,
  );

  setUp(() {
    repo = MockCategoryRepository();
    when(() => repo.getAll()).thenReturn([cat]);
    when(() => repo.add(cat2)).thenAnswer((_) async {});
    when(() => repo.update('c1', cat)).thenAnswer((_) async {});
    when(() => repo.delete('c1')).thenAnswer((_) async {});
  });

  CategoriesBloc build() => CategoriesBloc(categoryRepo: repo);

  // The constructor auto-dispatches LoadCategories (Initial -> Loading -> Loaded).
  blocTest<CategoriesBloc, CategoriesState>(
    'auto-loads on creation: Loading then Loaded',
    build: build,
    expect: () => [
      CategoriesLoading(),
      const CategoriesLoaded([cat]),
    ],
  );

  blocTest<CategoriesBloc, CategoriesState>(
    'load failure emits Error',
    setUp: () => when(() => repo.getAll()).thenThrow(Exception('x')),
    build: build,
    expect: () => [CategoriesLoading(), isA<CategoriesError>()],
  );

  // Reload after the initial load shows no Loading state.
  blocTest<CategoriesBloc, CategoriesState>(
    'AddCategory adds to repo then reloads without Loading',
    build: build,
    act: (b) async {
      await Future<void>.delayed(Duration.zero);
      when(() => repo.getAll()).thenReturn([cat, cat2]);
      b.add(const AddCategory(cat2));
    },
    skip: 2,
    expect: () => [
      const CategoriesLoaded([cat, cat2]),
    ],
    verify: (_) => verify(() => repo.add(cat2)).called(1),
  );

  blocTest<CategoriesBloc, CategoriesState>(
    'UpdateCategory updates repo then reloads',
    build: build,
    act: (b) async {
      await Future<void>.delayed(Duration.zero);
      when(() => repo.getAll()).thenReturn([cat2]);
      b.add(const UpdateCategory(cat));
    },
    skip: 2,
    expect: () => [
      const CategoriesLoaded([cat2]),
    ],
    verify: (_) => verify(() => repo.update('c1', cat)).called(1),
  );

  blocTest<CategoriesBloc, CategoriesState>(
    'DeleteCategory deletes from repo then reloads',
    build: build,
    act: (b) async {
      await Future<void>.delayed(Duration.zero);
      when(() => repo.getAll()).thenReturn([]);
      b.add(const DeleteCategory('c1'));
    },
    skip: 2,
    expect: () => [const CategoriesLoaded([])],
    verify: (_) => verify(() => repo.delete('c1')).called(1),
  );

  test('getAll returns repository categories', () {
    expect(build().getAll(), [cat]);
  });
}
