import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/shared/screen/language_screen.dart';
import 'package:mo7spa/shared/screen/splashscreen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mo7spa/features/accounting/presentation/screens/accounting_dashboard_screen.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/accounts/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/transactions/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/categories/categories_bloc.dart';
import 'package:mo7spa/features/accounting/presentation/blocs/pools/pools_bloc.dart';
import 'package:mo7spa/features/accounting/presentation/screens/categories_screen.dart';
import 'package:mo7spa/features/accounting/presentation/screens/loans_screen.dart';

class Routes {
  static const String splashScreen = "/";
  static const String languageScreen = "/languageScreen";

  static const String inBoardingScreen = "/inBoardingScreen";

  static const String layoutScreen = "layoutScreen";
  static const String qiblaScreen = "qiblaScreen";
  static const String praiseScreen = "praiseScreen";
  static const String azkarCategoryScreen = "azkarCategoryScreen";
  static const String azkarDetailScreen = "azkarDetailScreen";
  static const String do3aCategoriesScreen = "do3aCategoriesScreen";
  static const String do3aListScreen = "do3aListScreen";
  static const String quranSurahsScreen = "quranSurahsScreen";
  static const String surahDetailScreen = "surahDetailScreen";
  static const String savedVersesScreen = "savedVersesScreen";
  static const String accountingDashboard = "/accountingDashboard";
  static const String loansScreen = "/loansScreen";
}

class RouteGenerator {
  static String currentRoute = "";

  static Route<dynamic> getRoute(RouteSettings routeSettings) {
    currentRoute = routeSettings.name.toString();
    switch (routeSettings.name) {
      case Routes.splashScreen:
        return CupertinoPageRoute(
          settings: routeSettings,
          builder: (_) {
            return const SplashScreen();
          },
        );

      case Routes.languageScreen:
        return CupertinoPageRoute(
          settings: routeSettings,
          builder: (_) {
            return const LanguageSelectionScreen();
          },
        );

      case Routes.accountingDashboard:
        return CupertinoPageRoute(
          settings: routeSettings,
          builder: (context) {
            return MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => locator<CategoriesBloc>()),
                BlocProvider(create: (_) => locator<PoolsBloc>()),
              ],
              child: Builder(
                builder: (context) {
                  return AccountingDashboardScreen();
                },
              ),
            );
          },
        );
      case Routes.loansScreen:
        return CupertinoPageRoute(
          settings: routeSettings,
          builder: (context) {
            final args = routeSettings.arguments as Map<String, dynamic>;
            return BlocProvider.value(
              value: args["transactionsBloc"],
              child: Builder(
                builder: (context) {
                  return LoansScreen();
                },
              ),
            );
          },
        );
      default:
        return unDefinedRoute();
    }
  }

  static Route<dynamic> getNestedRoute(RouteSettings routeSettings) {
    currentRoute = routeSettings.name.toString();
    switch (routeSettings.name) {
      default:
        return unDefinedRoute();
    }
  }

  static Route<dynamic> unDefinedRoute() {
    return CupertinoPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text("مسار غير موجود")),
        body: const Center(child: Text("مسار غير موجود")),
      ),
    );
  }
}

class OtpArguments {
  final String sendTo;
  final bool? init;
  final dynamic Function(String) onSubmit;
  final void Function() onReSend;

  OtpArguments({
    required this.sendTo,
    required this.onSubmit,
    required this.onReSend,
    this.init,
  });
}

class NewPasswordArgs {
  final String code;
  final String email;
  const NewPasswordArgs({required this.code, required this.email});
}
