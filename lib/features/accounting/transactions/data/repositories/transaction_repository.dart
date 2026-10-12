import 'package:hive_ce/hive.dart';
import '../models/transaction_model.dart';
import 'package:mo7spa/features/accounting/shared/data/repositories/base_hive_repo.dart';

class TransactionRepository implements BaseHiveRepository<TransactionModel> {
  static const String boxName = 'transactions_box';
  late Box<TransactionModel> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<TransactionModel>(boxName);
  }

  @override
  List<TransactionModel> getAll() => _box.values.toList();

  @override
  TransactionModel? get(String id) => _box.get(id);

  @override
  Future<void> add(TransactionModel item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> update(String id, TransactionModel item) async {
    await _box.put(id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> deleteAll(Iterable<String> ids) => _box.deleteAll(ids);

  /// Rewrites the file without deleted entries so the space is freed.
  Future<void> compact() => _box.compact();

  List<TransactionModel> getTransactionsForAccount(String accountId) {
    return _box.values
        .where(
          (t) => t.fromAccountId == accountId || t.toAccountId == accountId,
        )
        .toList();
  }
}
