import 'package:hive_ce/hive.dart';
import '../models/pool_model.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';

class PoolRepository implements BaseHiveRepository<PoolModel> {
  static const String boxName = 'pools_box';
  late Box<PoolModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<PoolModel>(boxName);
  }

  @override
  List<PoolModel> getAll() => _box.values.toList();

  @override
  PoolModel? get(String id) => _box.get(id);

  @override
  Future<void> add(PoolModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, PoolModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
