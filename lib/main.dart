import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/light_mode/light_theme_colors.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_state.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'core/Router/logging_route_observer.dart';
import 'core/Router/navigation_helper.dart';
import 'core/general/general_cubit.dart';
import 'core/localization/generated/app_localizations.dart';
import 'core/localization/localization_helper.dart';

import 'core/Router/router.dart';
import 'core/services/storage_service.dart';
import 'core/services/home_widget_service.dart';
import 'core/utils/locator.dart';
import 'core/utils/responsive_framework_widget.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  runZonedGuarded(
    () async {
      await SentryFlutter.init((options) {
        options.dsn =
            'https://9fc622f623da4d770b45e77d1ed7575a@o4510490109214720.ingest.de.sentry.io/4510490113671248';
      });
      WidgetsFlutterBinding.ensureInitialized();
      Bloc.observer = MyBlocObserver();

      await Future.wait([
        setupLocator(),
        LocalizationHelper.init(),
        initializeDateFormatting('ar_EG', null),
        //DownloadService.init()
      ]);

      await locator<StorageService>().init();

      // Initialize Home Widget
      await HomeWidgetService.init();

      // Initialize Boxes (Async)
      await initAccountingRepositories();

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
      // SentryFlutter.captureException(error, stackTrace: stack);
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
          //   BlocProvider(create: (context) => AudioCubit()),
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
            BlocListener<TransactionsBloc, TransactionsState>(
              listener: (context, state) {
                if (state is TransactionsLoaded) {
                  context.read<AccountsBloc>().add(LoadAccounts());
                }
              },
            ),
          ],
          child: BlocConsumer<GeneralCubit, GeneralState>(
            listener: (context, state) {},
            builder: (context, state) {
              final cubit = GeneralCubit.get(context);
              return MaterialApp(
                title: 'mo7spa',
                navigatorObservers: [LoggingRouteObserver()],
                themeAnimationDuration: const Duration(milliseconds: 700),
                themeAnimationCurve: Curves.easeInOutCubic,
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
                  final isDark = state.themeMode.isDark(context);
                  print('T2hemeMode: ${state.themeMode}, isDark: $isDark');

                  return AppResponsiveWrapper(child: child);
                },
                onGenerateRoute: RouteGenerator.getRoute,
                // themeMode: cubit.isLightMode ? ThemeMode.light : ThemeMode.dark,
                // theme: cubit.isLightMode ? LightTheme.getTheme() : DarkTheme.getTheme(),
                // themeMode: ThemeMode.system,
                // theme: LightTheme(), //AppThemes().theme.appTheme,
                //   darkTheme: DarkTheme.getTheme(),
                initialRoute: Routes.splashScreen,
              );
            },
          ),
        ),
      ),
    );
  }
}

class MyBlocObserver extends BlocObserver {
  @override
  void onCreate(BlocBase bloc) {
    super.onCreate(bloc);
    print('onCreate -- ${bloc.runtimeType}');
  }

  @override
  void onEvent(Bloc bloc, Object? event) {
    super.onEvent(bloc, event);
    print('onEvent -- ${bloc.runtimeType} -- $event');
  }

  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    print('onChange -- ${bloc.runtimeType} -- $change');
  }

  @override
  void onTransition(Bloc bloc, Transition transition) {
    super.onTransition(bloc, transition);
    print('onTransition -- ${bloc.runtimeType} -- $transition');
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    print('onError -- ${bloc.runtimeType} -- $error -- $stackTrace');
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase bloc) {
    print('onClose -- ${bloc.runtimeType}');
    super.onClose(bloc);
  }
}
