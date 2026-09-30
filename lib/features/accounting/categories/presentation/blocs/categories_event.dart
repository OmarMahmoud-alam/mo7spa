part of 'categories_bloc.dart';

sealed class CategoriesEvent extends Equatable {
  const CategoriesEvent();
  @override
  List<Object?> get props => [];
}

final class LoadCategories extends CategoriesEvent {
  const LoadCategories();
}

final class AddCategory extends CategoriesEvent {
  final CategoryModel category;
  const AddCategory(this.category);
  @override
  List<Object> get props => [category];
}

final class UpdateCategory extends CategoriesEvent {
  final CategoryModel category;
  const UpdateCategory(this.category);
  @override
  List<Object> get props => [category];
}

final class DeleteCategory extends CategoriesEvent {
  final String id;
  const DeleteCategory(this.id);
  @override
  List<Object> get props => [id];
}
