import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

class GoalRepository implements BaseHiveRepository<GoalModel> {
  static const String boxName = 'goals_box';
  late Box<GoalModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<GoalModel>(boxName);
  }

  @override
  List<GoalModel> getAll() => _box.values.toList();

  @override
  GoalModel? get(String id) => _box.get(id);

  @override
  Future<void> add(GoalModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, GoalModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> deleteAll(Iterable<String> ids) => _box.deleteAll(ids);

  /// Rewrites the file without deleted entries so the space is freed.
  Future<void> compact() => _box.compact();
}
