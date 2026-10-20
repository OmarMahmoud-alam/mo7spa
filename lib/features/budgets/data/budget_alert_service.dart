import 'dart:developer';

import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';

/// Called after an expense is saved. Never blocks or fails the save: when the
/// expense takes its category past 80% / 100% of this month's budget for the
/// first time, it shows a banner ([onAlert]) and, if enabled, a notification.
class BudgetAlertService {
  final BudgetRepository _repo;
  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final ReminderNotificationService? _notifications;
  final void Function(BudgetAlert alert)? _onAlert;
  final DateTime Function() _clock;
  final BudgetCalculator _calc = const BudgetCalculator();

  BudgetAlertService({
    required BudgetRepository repo,
    required TransactionRepository transactions,
    required CategoryRepository categories,
    ReminderNotificationService? notifications,
    void Function(BudgetAlert alert)? onAlert,
    DateTime Function()? clock,
  }) : _repo = repo,
       _transactions = transactions,
       _categories = categories,
       _notifications = notifications,
       _onAlert = onAlert,
       _clock = clock ?? DateTime.now;

  /// Returns the alert that was raised, if any.
  Future<BudgetAlert?> check(TransactionModel saved) async {
    try {
      const analysis = AnalysisCalculator();
      final catId = saved.categoryId;
      if (catId == null || !analysis.isExpenseType(saved.type)) return null;

      final now = _clock();
      final inMonth =
          !saved.date.isBefore(BudgetCalculator.monthStart(now)) &&
          !saved.date.isAfter(BudgetCalculator.monthEnd(now));
      if (!inMonth || _repo.budgetOf(catId) == null) return null;

      final status = _calc.statusOf(
        catId,
        _repo.getAll(),
        _categories.getAll(),
        _transactions.getAll(),
        now,
      );
      if (status == null) return null;

      final alert = BudgetAlertPlanner.next(
        status,
        _repo.firedThreshold(catId, now),
      );
      if (alert == null) return null;

      await _repo.markFired(catId, now, alert.threshold);
      _onAlert?.call(alert);
      if (_repo.alertsEnabled) {
        await _notifications?.showBudgetAlert(
          categoryId: catId,
          threshold: alert.threshold,
          title: alert.title,
          body: alert.message,
        );
      }
      return alert;
    } catch (e) {
      log('Budget alert failed: $e');
      return null;
    }
  }
}
