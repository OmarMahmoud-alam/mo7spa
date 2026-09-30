import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/shared/screen/splashscreen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/accounting_dashboard_screen.dart';

import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loans_screen.dart';

class Routes {
  static const String splashScreen = "/";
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

      case Routes.accountingDashboard:
        return CupertinoPageRoute(
          settings: routeSettings,
          builder: (context) {
            return MultiBlocProvider(
              providers: [BlocProvider(create: (_) => locator<PoolsBloc>())],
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
