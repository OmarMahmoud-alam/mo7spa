import 'package:hive_ce/hive.dart';
import '../models/account_model.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';

class AccountRepository implements BaseHiveRepository<AccountModel> {
  static const String boxName = 'accounts_box';

  // Cache the box
  late Box<AccountModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<AccountModel>(boxName);
  }

  @override
  List<AccountModel> getAll() => _box.values.toList();

  @override
  AccountModel? get(String id) => _box.get(id);

  @override
  Future<void> add(AccountModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, AccountModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
