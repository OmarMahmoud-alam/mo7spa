// Generic Base Repository for Hive
abstract class BaseHiveRepository<T> {
  Future<void> init();
  List<T> getAll();
  T? get(String id);
  Future<void> add(T item);
  Future<void> update(String id, T item);
  Future<void> delete(String id);
}
