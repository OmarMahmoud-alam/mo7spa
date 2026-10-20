import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';

import 'core/router/logging_route_observer.dart';
import 'core/router/navigation_helper.dart';
import 'core/general/general_cubit.dart';
import 'core/localization/generated/app_localizations.dart';
import 'core/localization/localization_helper.dart';

import 'core/router/router.dart';
import 'core/services/storage_service.dart';
import 'core/services/home_widget_service.dart';
import 'core/utils/app_bloc_observer.dart';
import 'core/utils/locator.dart';
import 'core/utils/responsive_framework_widget.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/core/services/app_lock_service.dart';
import 'package:mo7spa/core/widgets/app_lock_gate.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/core/services/quick_actions_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';
import 'package:mo7spa/features/stash/presentation/blocs/stash_cubit.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/core/style/dark_mode/dark_theme.dart';
import 'package:mo7spa/core/style/light_mode/light_theme.dart';
import 'package:mo7spa/core/widgets/app_theme_sync.dart';

Future<void> main() async {
  runZonedGuarded(
    () async {
      await SentryFlutter.init((options) {
        options.dsn =
            'https://9fc622f623da4d770b45e77d1ed7575a@o4510490109214720.ingest.de.sentry.io/4510490113671248';

        // Nothing from the vault may leave the device.
        options.attachScreenshot = false;
        // ignore: experimental_member_use
        options.attachViewHierarchy = false;
        options.sendDefaultPii = false;
        options.enableUserInteractionBreadcrumbs = false;
        options.beforeBreadcrumb = (breadcrumb, hint) {
          if (VaultGuard.isActive || breadcrumb == null) return null;
          if (breadcrumb.category == 'navigation') {
            final data = breadcrumb.data;
            for (final key in const ['from', 'to']) {
              final name = data?[key]?.toString().replaceFirst('/', '');
              if (name != null && name.startsWith('vault')) return null;
            }
          }
          return breadcrumb;
        };
        options.beforeSend = (event, hint) {
          if (!VaultGuard.isActive) return event;
          event.breadcrumbs = [];
          // ignore: deprecated_member_use
          event.extra = null;
          return event;
        };
      });
      WidgetsFlutterBinding.ensureInitialized();
      Bloc.observer = AppBlocObserver();

      await Future.wait([
        setupLocator(),
        LocalizationHelper.init(),
        initializeDateFormatting('ar_EG', null),
      ]);

      await locator<StorageService>().init();
      await locator<AppLockController>().init();

      // Initialize Home Widget
      await HomeWidgetService.init();

      // App-icon long-press shortcuts (queued until the dashboard is ready)
      await QuickActionsService.init();

      // Initialize Boxes (Async)
      await initAccountingRepositories();

      // Reminder notifications: set up, then re-sync scheduled ones.
      ReminderNotificationService.onGoalDone = (id) async {
        await locator<GoalCubit>().markDoneToday(id);
        ReminderNotificationService.goalOpened.value = id;
      };
      locator<GoalCubit>().load();
      await locator<ReminderNotificationService>().init();
      unawaited(locator<ReminderCubit>().rescheduleAll());
      unawaited(locator<GoalCubit>().rescheduleAll());
      unawaited(HomeWidgetService.bindGoals(locator<GoalCubit>()));
      unawaited(
        HomeWidgetService.syncReminders(locator<ReminderRepository>().getAll()),
      );

      // Daily on-device backup (if enabled); never blocks or breaks startup.
      unawaited(
        locator<BackupService>()
            .autoBackupIfDue()
            .then<void>((_) {})
            .catchError((Object e) => log('Auto backup failed: $e')),
      );

      // Sync default accounts to widget shared prefs
      final storage = locator<StorageService>();
      final defaultPayId = await storage.getData(key: 'default_pay_account_id');
      final defaultGainId = await storage.getData(
        key: 'default_gain_account_id',
      );
      await HomeWidgetService.syncDefaultAccounts(
        defaultPayId: defaultPayId,
        defaultGainId: defaultGainId,
      );

      runApp(const MyApp());
    },
    (error, stack) async {
      await Sentry.captureException(error, stackTrace: stack);
      log('Uncaught async error: $error', stackTrace: stack);
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (context) => locator<GeneralCubit>()),
          BlocProvider(create: (context) => locator<AccountsBloc>()),
          BlocProvider(create: (context) => locator<TransactionsBloc>()),
          BlocProvider(create: (context) => locator<CategoriesBloc>()),
          BlocProvider(create: (context) => locator<PeopleCubit>()..load()),
          BlocProvider(create: (context) => locator<ReminderCubit>()..load()),
          BlocProvider(create: (context) => locator<StashCubit>()..load()),
          BlocProvider.value(value: locator<GoalCubit>()..load()),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<CategoriesBloc, CategoriesState>(
              listener: (context, state) {
                if (state is CategoriesLoaded) {
                  HomeWidgetService.syncTopCategories(state.categories);
                }
              },
            ),
            BlocListener<ReminderCubit, List<ReminderModel>>(
              listener: (context, state) =>
                  HomeWidgetService.syncReminders(state),
            ),
            BlocListener<TransactionsBloc, TransactionsState>(
              listener: (context, state) {
                if (state is TransactionsLoaded) {
                  context.read<AccountsBloc>().add(LoadAccounts());
                  // Money goals are evaluated from the transactions.
                  unawaited(locator<GoalCubit>().refreshAuto());
                }
              },
            ),
          ],
          child: BlocConsumer<GeneralCubit, GeneralState>(
            listener: (context, state) {},
            builder: (context, state) {
              return MaterialApp(
                title: 'mo7spa',
                navigatorObservers: [LoggingRouteObserver()],
                theme: lightApplicationTheme,
                darkTheme: darkApplicationTheme,
                themeMode: state.themeMode.material,
                themeAnimationDuration: const Duration(milliseconds: 250),
                themeAnimationCurve: Curves.easeOut,
                debugShowCheckedModeBanner: false,
                localizationsDelegates: [
                  ...AppLocalizations.localizationsDelegates,
                  LocalizationHelper.delegate,
                ],
                locale: Locale('ar'), //LocalizationHelper.currentLocale,
                localeResolutionCallback: (locale, supportedLocales) {
                  for (var supportedLocale in supportedLocales) {
                    if (supportedLocale.languageCode == locale?.languageCode &&
                        supportedLocale.countryCode == locale?.countryCode) {
                      return supportedLocale;
                    }
                  }
                  return supportedLocales.first;
                },
                navigatorKey: NavigationService.navigatorKey,

                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) {
                  return AppThemeSync(
                    mode: state.themeMode,
                    child: AppLockGate(
                      controller: locator<AppLockController>(),
                      child: AppResponsiveWrapper(child: child),
                    ),
                  );
                },
                onGenerateRoute: RouteGenerator.getRoute,
                initialRoute: Routes.splashScreen,
              );
            },
          ),
        ),
      ),
    );
  }
}
