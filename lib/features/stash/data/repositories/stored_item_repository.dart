import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';

class StoredItemRepository implements BaseHiveRepository<StoredItemModel> {
  static const String boxName = 'stash_box';
  late Box<StoredItemModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<StoredItemModel>(boxName);
  }

  @override
  List<StoredItemModel> getAll() => _box.values.toList();

  @override
  StoredItemModel? get(String id) => _box.get(id);

  @override
  Future<void> add(StoredItemModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, StoredItemModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
