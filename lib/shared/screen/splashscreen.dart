import 'dart:developer';

import 'package:flutter/material.dart';

import 'package:mo7spa/core/Router/router.dart';
import 'package:mo7spa/core/Router/navigation_helper.dart';
import 'package:home_widget/home_widget.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/quick_add_transaction_screen.dart';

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
      _handleDeepLink(ctx, clickedUri);
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      log(uri.toString(), name: 'home widget uri');
      log(uri?.host.toString() ?? '', name: 'home widget');
      log(uri?.scheme.toString() ?? '', name: 'home widget scheme');
      log(uri?.path.toString() ?? '', name: 'home widget path');
      if (mounted) {
        setState(() {
          NavigationService.pushNamedAndRemoveUntil(Routes.accountingDashboard);
          if (uri != null && uri.scheme == 'mo7sba') {
            Future.delayed(const Duration(milliseconds: 500), () {
              final ctx = NavigationService.navigatorKey.currentContext!;
              _handleDeepLink(ctx, uri);
            });
          }
        });
      }
    });
  }

  /// Routes the deep link URI to the appropriate screen.
  void _handleDeepLink(BuildContext context, Uri uri) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff2ADD88), Color(0xff17784A)],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            /*    Padding(
              padding: const EdgeInsets.only(top: 40),
              child: SvgPicture.asset(
                SvgMangment.cloud,
                // width: 400,
                // height: 200,
              ),
            ),

     */
            /*   Center(
              child: WidgetAnimator(
                incomingEffect: WidgetTransitionEffects.incomingScaleUp(
                  duration: const Duration(milliseconds: 800),
                ),
                atRestEffect: WidgetRestingEffects.none(),
                child: SvgPicture.asset(
                  SvgMangment.logo,
                  width: 200,
                  // height: 200,
                ),
              ),
            ), */
            /*  WidgetAnimator(
              incomingEffect: WidgetTransitionEffects.incomingSlideInFromRight(
                duration: const Duration(milliseconds: 800),
              ),
              atRestEffect: WidgetRestingEffects.none(),
              child: SvgPicture.asset(
                SvgMangment.splashBottom,
                //  width: 400,
                // height: 200,
              ),
            ), */
          ],
        ),
      ),
    );
  }
}
