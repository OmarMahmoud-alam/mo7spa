import 'package:hive_ce/hive.dart';
import '../models/gameya_model.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';

class GameyaRepository implements BaseHiveRepository<GameyaModel> {
  static const String boxName = 'gameya_box';
  late Box<GameyaModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<GameyaModel>(boxName);
  }

  @override
  List<GameyaModel> getAll() => _box.values.toList();

  @override
  GameyaModel? get(String id) => _box.get(id);

  @override
  Future<void> add(GameyaModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, GameyaModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  /// Get all active Gam'eyas
  List<GameyaModel> getActive() =>
      _box.values.where((g) => g.isActive).toList();

  /// Get all completed Gam'eyas
  List<GameyaModel> getCompleted() =>
      _box.values.where((g) => !g.isActive).toList();
}
