import 'package:mo7spa/core/services/storage_service.dart';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mo7spa/core/Router/navigation_helper.dart';
import 'package:mo7spa/core/data_source/secure_storage.dart';
import 'package:mo7spa/core/data_source/super_interceptor.dart';
import 'package:mo7spa/features/accounting/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/data/repositories/pool_repository.dart';
import 'package:mo7spa/features/accounting/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/accounts/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/categories/categories_bloc.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/pools/pools_bloc.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/transactions/transactions_bloc.dart';

import '../Router/router.dart';
import '../data_source/dio_helper.dart';
import '../general/general_cubit.dart';
import 'package:mo7spa/core/services/location_service.dart';
import '../../features/accounting/accounting_injector.dart';

GetIt locator = GetIt.instance;

Future<void> setupLocator() async {
  locator.registerLazySingleton(() => DioService());
  locator.registerLazySingleton(() => Routes());
  locator.registerLazySingleton(() => GeneralCubit());
  locator.registerLazySingleton(() => NavigationService());
  locator.registerLazySingleton(() => SuperInterceptor());
  locator.registerLazySingleton(() => GlobalKey<NavigatorState>());
  locator.registerLazySingleton(() => SecureStorageService());
  locator.registerLazySingleton<StorageService>(() => HiveStorageService());

  await setupAccounting(locator);
}
