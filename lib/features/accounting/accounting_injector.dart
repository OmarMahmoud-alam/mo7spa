import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/platform/secure_screen.dart';
import 'package:mo7spa/features/accounting/shared/data/models/icon_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/shared/data/services/data_cleanup_service.dart';
import 'accounts/data/repositories/account_repository.dart';
import 'categories/data/repositories/category_repository.dart';
import 'pools/data/repositories/pool_repository.dart';
import 'transactions/data/repositories/transaction_repository.dart';
import 'shared/data/services/accounting_service.dart';
import 'accounts/presentation/blocs/accounts_bloc.dart';
import 'transactions/presentation/blocs/transactions_bloc.dart';
import 'categories/presentation/blocs/categories_bloc.dart';
import 'pools/presentation/blocs/pools_bloc.dart';
import 'analysis/presentation/blocs/analysis_bloc.dart';
import 'gameya/data/repositories/gameya_repository.dart';
import 'gameya/presentation/blocs/gameya_bloc.dart';

import 'package:hive_ce/hive.dart';
import 'accounts/data/models/account_model.dart';
import 'categories/data/models/category_model.dart';
import 'pools/data/models/pool_model.dart';
import 'transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'gameya/data/models/gameya_model.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/data/repositories/goal_repository.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/budgets/data/budget_alert_service.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';
import 'package:mo7spa/features/budgets/presentation/widgets/budget_alert_snack.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';
import 'package:mo7spa/features/stash/data/repositories/stored_item_repository.dart';
import 'package:mo7spa/features/stash/presentation/blocs/stash_cubit.dart';

Future<void> setupAccounting(GetIt locator) async {
  locator.registerLazySingleton<AccountRepository>(() => AccountRepository());
  locator.registerLazySingleton<CategoryRepository>(() => CategoryRepository());
  locator.registerLazySingleton<PoolRepository>(() => PoolRepository());
  locator.registerLazySingleton<TransactionRepository>(
    () => TransactionRepository(),
  );
  locator.registerLazySingleton<GameyaRepository>(() => GameyaRepository());
  locator.registerLazySingleton<PersonRepository>(() => PersonRepository());
  locator.registerLazySingleton<ReminderRepository>(() => ReminderRepository());
  locator.registerLazySingleton<StoredItemRepository>(
    () => StoredItemRepository(),
  );
  locator.registerLazySingleton<GoalRepository>(() => GoalRepository());
  locator.registerLazySingleton(() => ReminderNotificationService());
  locator.registerLazySingleton<BudgetRepository>(() => BudgetRepository());
  locator.registerLazySingleton(
    () => BudgetAlertService(
      repo: locator<BudgetRepository>(),
      transactions: locator<TransactionRepository>(),
      categories: locator<CategoryRepository>(),
      notifications: locator<ReminderNotificationService>(),
      onAlert: showBudgetAlertSnack,
    ),
  );

  locator.registerLazySingleton(
    () => BackupService(
      locator<AccountRepository>(),
      locator<TransactionRepository>(),
      locator<CategoryRepository>(),
      locator<PoolRepository>(),
      locator<GameyaRepository>(),
      locator<PersonRepository>(),
      locator.isRegistered<StorageService>() ? locator<StorageService>() : null,
      null,
      locator<ReminderRepository>(),
      locator<StoredItemRepository>(),
      locator.isRegistered<VaultService>() ? locator<VaultService>() : null,
      locator<GoalRepository>(),
      locator<BudgetRepository>(),
    ),
  );

  locator.registerLazySingleton(
    () => DataCleanupService(
      locator<TransactionRepository>(),
      locator<AccountRepository>(),
      locator<ReminderRepository>(),
      locator<BackupService>(),
    ),
  );

  // Services
  locator.registerLazySingleton(
    () => AccountingService(accountRepo: locator(), transactionRepo: locator()),
  );

  // Blocs
  locator.registerFactory(
    () => AccountsBloc(
      accountRepo: locator(),
      accountingService: locator(),
      transactionRepo: locator(),
      gameyaRepo: locator(),
      storage: locator.isRegistered<StorageService>()
          ? locator<StorageService>()
          : null,
    ),
  );
  locator.registerFactory(
    () => TransactionsBloc(
      transactionRepo: locator(),
      gameyaRepo: locator<GameyaRepository>(),
      budgetAlerts: locator<BudgetAlertService>(),
    ),
  );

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
      accountingService: locator<AccountingService>(),
    ),
  );
  locator.registerFactory(
    () => PeopleCubit(
      personRepo: locator<PersonRepository>(),
      transactionRepo: locator<TransactionRepository>(),
    ),
  );
  locator.registerFactory(
    () => ReminderCubit(
      repo: locator<ReminderRepository>(),
      personRepo: locator<PersonRepository>(),
      notifications: locator<ReminderNotificationService>(),
    ),
  );
  // One shared instance: notification actions and the UI must see the same state.
  locator.registerLazySingleton(
    () => GoalCubit(
      repo: locator<GoalRepository>(),
      notifications: locator<ReminderNotificationService>(),
      transactionRepo: locator<TransactionRepository>(),
      categoryRepo: locator<CategoryRepository>(),
    ),
  );
  locator.registerFactory(
    () => StashCubit(repo: locator<StoredItemRepository>()),
  );
  locator.registerFactory(
    () => GameyaBloc(
      gameyaRepo: locator<GameyaRepository>(),
      transactionRepo: locator<TransactionRepository>(),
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
  Hive.registerAdapter(GameyaModelAdapter());
  Hive.registerAdapter(TransactionSplitAdapter());
  Hive.registerAdapter(PersonModelAdapter());
  Hive.registerAdapter(ReminderModelAdapter());
  Hive.registerAdapter(StoredItemModelAdapter());
  Hive.registerAdapter(GoalModelAdapter());

  await GetIt.I<AccountRepository>().init();
  await GetIt.I<CategoryRepository>().init();
  await GetIt.I<TransactionRepository>().init();
  await GetIt.I<PoolRepository>().init();
  await GetIt.I<GameyaRepository>().init();
  await GetIt.I<PersonRepository>().init();
  await GetIt.I<ReminderRepository>().init();
  await GetIt.I<StoredItemRepository>().init();
  await GetIt.I<GoalRepository>().init();
  await GetIt.I<BudgetRepository>().init();

  await _initVault();
}

/// Opens the encrypted vault boxes. Never blocks or breaks startup.
Future<void> _initVault() async {
  try {
    await GetIt.I<VaultService>().init();
  } catch (_) {
    return;
  }
  try {
    if (Platform.isIOS) {
      final dir = await getApplicationDocumentsDirectory();
      for (final name in const [
        VaultService.entriesBoxName,
        VaultService.metaBoxName,
      ]) {
        await SecureScreen.excludeFromBackup('${dir.path}/$name.hive');
      }
    }
  } catch (_) {}
}
