import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';

part 'categories_event.dart';
part 'categories_state.dart';

class CategoriesBloc extends Bloc<CategoriesEvent, CategoriesState> {
  final CategoryRepository _categoryRepo;

  CategoriesBloc({required CategoryRepository categoryRepo})
    : _categoryRepo = categoryRepo,
      super(CategoriesInitial()) {
    on<LoadCategories>(_onLoadCategories);
    on<AddCategory>(_onAddCategory);
    on<UpdateCategory>(_onUpdateCategory);
    on<DeleteCategory>(_onDeleteCategory);

    add(LoadCategories());
  }

  Future<void> _onLoadCategories(
    LoadCategories event,
    Emitter<CategoriesState> emit,
  ) async {
    // Only show loading indicator on initial load
    if (state is CategoriesInitial) {
      emit(CategoriesLoading());
    }
    try {
      final categories = _categoryRepo.getAll();
      log("categories: $categories", name: "cat");
      emit(CategoriesLoaded(categories));
    } catch (e) {
      emit(CategoriesError(e.toString()));
    }
  }

  /// Returns all categories straight from the repository (no state change).
  List<CategoryModel> getAll() {
    final categories = _categoryRepo.getAll();
    return categories;
  }

  Future<void> _onAddCategory(
    AddCategory event,
    Emitter<CategoriesState> emit,
  ) async {
    try {
      await _categoryRepo.add(event.category);
      add(LoadCategories());
    } catch (e) {
      emit(CategoriesError(e.toString()));
    }
  }

  Future<void> _onUpdateCategory(
    UpdateCategory event,
    Emitter<CategoriesState> emit,
  ) async {
    try {
      await _categoryRepo.update(event.category.id, event.category);

      add(LoadCategories());
    } catch (e) {
      emit(CategoriesError(e.toString()));
    }
  }

  Future<void> _onDeleteCategory(
    DeleteCategory event,
    Emitter<CategoriesState> emit,
  ) async {
    try {
      await _categoryRepo.delete(event.id);
      add(LoadCategories());
    } catch (e) {
      emit(CategoriesError(e.toString()));
    }
  }
}
