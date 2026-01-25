import 'package:get_it/get_it.dart';
import 'package:mo7spa/core/services/location_service.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/features/accounting/data/models/icon_model.dart';
import 'package:mo7spa/features/accounting/data/services/backup_service.dart';
import 'data/repositories/account_repository.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/pool_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'data/services/accounting_service.dart';
import 'presentation/blocs/accounts/accounts_bloc.dart';
import 'presentation/blocs/transactions/transactions_bloc.dart';
import 'presentation/blocs/categories/categories_bloc.dart';
import 'presentation/blocs/pools/pools_bloc.dart';
import 'presentation/blocs/analysis/analysis_bloc.dart';

import 'package:hive_ce/hive.dart';
import 'data/models/account_model.dart';
import 'data/models/category_model.dart';
import 'data/models/pool_model.dart';
import 'data/models/transaction_model.dart';

Future<void> setupAccounting(GetIt locator) async {
  locator.registerLazySingleton<AccountRepository>(() => AccountRepository());
  locator.registerLazySingleton<CategoryRepository>(() => CategoryRepository());
  locator.registerLazySingleton<PoolRepository>(() => PoolRepository());
  locator.registerLazySingleton<TransactionRepository>(
    () => TransactionRepository(),
  );

  locator.registerLazySingleton(
    () => BackupService(
      locator<AccountRepository>(),
      locator<TransactionRepository>(),
      locator<CategoryRepository>(),
      locator<PoolRepository>(),
    ),
  );

  //locator.registerLazySingleton(() => LocationService());

  // Services
  locator.registerLazySingleton(
    () => AccountingService(
      accountRepo: locator(),
      transactionRepo: locator(),
      poolRepo: locator(),
    ),
  );

  // Blocs
  locator.registerFactory(
    () => AccountsBloc(accountRepo: locator(), accountingService: locator()),
  );
  locator.registerFactory(() => TransactionsBloc(transactionRepo: locator()));

  locator.registerFactory(
    () => CategoriesBloc(categoryRepo: locator<CategoryRepository>()),
  );
  locator.registerFactory(
    () => PoolsBloc(
      poolRepo: locator<PoolRepository>(),
      accountingService: locator<AccountingService>(),
    ),
  );
  locator.registerFactory(
    () => AnalysisBloc(
      transactionRepo: locator<TransactionRepository>(),
      categoryRepo: locator<CategoryRepository>(),
      accountRepo: locator<AccountRepository>(),
    ),
  );
}

Future<void> initAccountingRepositories() async {
  // Register Adapters
  Hive.registerAdapter(IconDataAdapter());
  Hive.registerAdapter(AccountModelAdapter());
  Hive.registerAdapter(CategoryModelAdapter());
  Hive.registerAdapter(SubCategoryModelAdapter());
  Hive.registerAdapter(PoolModelAdapter());
  Hive.registerAdapter(TransactionModelAdapter());
  Hive.registerAdapter(TransactionTypeAdapter());

  await GetIt.I<AccountRepository>().init();
  await GetIt.I<CategoryRepository>().init();
  await GetIt.I<TransactionRepository>().init();
  await GetIt.I<PoolRepository>().init();
}
