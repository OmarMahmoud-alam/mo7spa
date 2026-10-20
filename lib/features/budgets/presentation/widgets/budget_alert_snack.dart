import 'package:flutter/material.dart';
import 'package:mo7spa/core/router/navigation_helper.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';

/// Non-blocking banner for a crossed budget threshold, shown on whatever
/// screen is open (the save has already happened).
void showBudgetAlertSnack(BudgetAlert alert) {
  final context = NavigationService.navigatorKey.currentContext;
  if (context == null) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(alert.message),
      backgroundColor: alert.isOver ? appColors.error : appColors.orangeDark,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 5),
    ),
  );
}
