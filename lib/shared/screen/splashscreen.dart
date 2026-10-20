import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/shell/home_shell.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/goals/presentation/screens/goals_screen.dart';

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

    case 'add_gain':
      AppNavigator.transactionForm(context, TransactionType.gain);
      break;

    case 'add_transfer':
      AppNavigator.transactionForm(context, TransactionType.accountTransfer);
      break;

    case 'reminders':
      HomeShell.requested.value = HomeTab.reminders;
      break;

    case 'goals':
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const GoalsScreen()),
      );
      break;

    case 'goal':
      // The shell listens and opens the goal page (also on a cold start).
      final goalId = uri.queryParameters['id'];
      if (goalId != null && goalId.isNotEmpty) {
        ReminderNotificationService.goalOpened.value = goalId;
      }
      break;

    case 'reminder_done':
      _markReminderDone(context, uri.queryParameters['id']);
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

/// ✓ on the reminders widget: marks it done here, in the app, so the stored
/// data and the scheduled notification stay in step.
Future<void> _markReminderDone(BuildContext context, String? id) async {
  final cubit = context.read<ReminderCubit>();
  final matches = cubit.state.where((r) => r.id == id);
  if (matches.isEmpty) return;
  final reminder = matches.first;
  final messenger = ScaffoldMessenger.maybeOf(context);
  await cubit.markDone(reminder);
  messenger?.showSnackBar(
    SnackBar(
      content: Text("تم: ${reminder.title}"),
      behavior: SnackBarBehavior.floating,
      action: SnackBarAction(
        label: "تراجع",
        onPressed: () => cubit.restore(reminder),
      ),
    ),
  );
}
