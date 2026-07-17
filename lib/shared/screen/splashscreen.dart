import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_svg/svg.dart';
import 'package:mo7spa/core/Router/router.dart';
import 'package:mo7spa/core/Router/navigation_helper.dart';
import 'package:mo7spa/core/generated/images.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
import 'package:home_widget/home_widget.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';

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
      if (clickedUri?.scheme == 'mo7sba' &&
          clickedUri?.host == 'add_transaction') {
        if (NavigationService.navigatorKey.currentContext != null) {
          Navigator.push(
            NavigationService.navigatorKey.currentContext!,
            MaterialPageRoute(builder: (_) => const TransactionFormScreen()),
          );
        }
      }
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() {
          NavigationService.pushNamedAndRemoveUntil(Routes.accountingDashboard);
          if (uri?.scheme == 'mo7sba' && uri?.host == 'add_transaction') {
            Future.delayed(const Duration(milliseconds: 500), () {
              Navigator.push(
                NavigationService.navigatorKey.currentContext!,
                MaterialPageRoute(
                  builder: (_) => const TransactionFormScreen(),
                ),
              );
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
