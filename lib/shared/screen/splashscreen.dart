import 'dart:developer';

import 'package:flutter/material.dart';

import 'package:mo7spa/core/router/router.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/core/router/navigation_helper.dart';
import 'package:home_widget/home_widget.dart';
import 'package:mo7spa/core/services/quick_actions_service.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/quick_add_transaction_screen.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/models/quick_add_mode.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkDeepLinkAndNavigate();
  }

  void _checkDeepLinkAndNavigate() async {
    final uri = await HomeWidget.initiallyLaunchedFromHomeWidget();

    HomeWidget.widgetClicked.listen((Uri? clickedUri) {
      if (clickedUri == null) return;
      if (clickedUri.scheme != 'mo7sba') return;
      if (NavigationService.navigatorKey.currentContext == null) return;

      final ctx = NavigationService.navigatorKey.currentContext!;
      handleAppLink(ctx, clickedUri);
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      log(uri.toString(), name: 'home widget uri');
      log(uri?.host.toString() ?? '', name: 'home widget');
      log(uri?.scheme.toString() ?? '', name: 'home widget scheme');
      log(uri?.path.toString() ?? '', name: 'home widget path');
      if (mounted) {
        setState(() {
          NavigationService.pushNamedAndRemoveUntil(Routes.accountingDashboard);
          QuickActionsService.markReady();
          if (uri != null && uri.scheme == 'mo7sba') {
            Future.delayed(const Duration(milliseconds: 500), () {
              final ctx = NavigationService.navigatorKey.currentContext!;
              handleAppLink(ctx, uri);
            });
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: brandGradient,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'محسبة',
              style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Routes an app link (home widget / app-icon shortcut) to its screen.
void handleAppLink(BuildContext context, Uri uri) {
  // Parse amount from query params if present (e.g. ?amount=50)
  final amountStr = uri.queryParameters['amount'];
  final initialAmount = amountStr != null ? double.tryParse(amountStr) : null;

  switch (uri.host) {
    case 'add_transaction':
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TransactionFormScreen()),
      );
      break;

    case 'quick_add_pay':
      Navigator.push(
        context,
        PageRouteBuilder(
          opaque: false,
          pageBuilder: (_, __, ___) => QuickAddTransactionScreen(
            mode: QuickAddMode.payOnly,
            initialAmount: initialAmount,
          ),
        ),
      );
      break;

    case 'quick_add':
      Navigator.push(
        context,
        PageRouteBuilder(
          opaque: false,
          pageBuilder: (_, __, ___) => QuickAddTransactionScreen(
            mode: QuickAddMode.general,
            initialAmount: initialAmount,
          ),
        ),
      );
      break;

    case 'quick_add_voice':
      Navigator.push(
        context,
        PageRouteBuilder(
          opaque: false,
          pageBuilder: (_, __, ___) => QuickAddTransactionScreen(
            mode: QuickAddMode.voice,
            initialAmount: initialAmount,
          ),
        ),
      );
      break;
  }
}
