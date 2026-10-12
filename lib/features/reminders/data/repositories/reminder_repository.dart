import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';

class ReminderRepository implements BaseHiveRepository<ReminderModel> {
  static const String boxName = 'reminders_box';
  late Box<ReminderModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<ReminderModel>(boxName);
  }

  @override
  List<ReminderModel> getAll() => _box.values.toList();

  @override
  ReminderModel? get(String id) => _box.get(id);

  @override
  Future<void> add(ReminderModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, ReminderModel item) async {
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
