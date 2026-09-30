import 'package:hive_ce/hive.dart';
import '../models/person_model.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';

class PersonRepository implements BaseHiveRepository<PersonModel> {
  static const String boxName = 'people_box';
  late Box<PersonModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<PersonModel>(boxName);
  }

  @override
  List<PersonModel> getAll() => _box.values.toList();

  @override
  PersonModel? get(String id) => _box.get(id);

  @override
  Future<void> add(PersonModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, PersonModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
