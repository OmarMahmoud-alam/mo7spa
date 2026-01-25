import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';

extension HiveRegistrar on HiveInterface {
  void registerAdapters() {
    registerAdapter(PoolModelAdapter());
    registerAdapter(TransactionModelAdapter());
    registerAdapter(TransactionTypeAdapter());
    registerAdapter(AccountModelAdapter());
    registerAdapter(SubCategoryModelAdapter());
    registerAdapter(CategoryModelAdapter());
    registerAdapter(GameyaModelAdapter());
  }
}
