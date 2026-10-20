import 'package:mo7spa/core/services/app_lock_service.dart';
import 'package:mo7spa/core/services/storage_service.dart';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mo7spa/core/router/navigation_helper.dart';
import 'package:mo7spa/core/data_source/secure_storage.dart';

import 'package:mo7spa/features/vault/data/vault_service.dart';
import '../general/general_cubit.dart';
import '../../features/accounting/accounting_injector.dart';

GetIt locator = GetIt.instance;

Future<void> setupLocator() async {
  locator.registerLazySingleton(() => GeneralCubit());
  locator.registerLazySingleton(() => NavigationService());
  locator.registerLazySingleton(() => GlobalKey<NavigatorState>());
  locator.registerLazySingleton(() => SecureStorageService());
  locator.registerLazySingleton<StorageService>(() => HiveStorageService());
  locator.registerLazySingleton(
    () => AppLockController(locator<StorageService>()),
  );

  locator.registerLazySingleton<VaultService>(() => VaultService());

  await setupAccounting(locator);
}
