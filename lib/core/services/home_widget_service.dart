import 'dart:async';
import 'dart:developer';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';

import 'package:mo7spa/features/accounting/shared/data/models/icon_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_widget_data.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';

class HomeWidgetService {
  static const String _appGroupId = 'group.com.tech.mo7sba';
  static const String _iOSWidgetName = 'Mo7sbaWidget';
  static const String _androidWidgetName = 'Mo7sbaWidgetProvider';

  /// home_widget 0.9.3 on iOS writes a null as NSNull into UserDefaults,
  /// which throws a native exception and freezes the app on the splash.
  /// There is no iOS widget reading these keys, so nulls are skipped there.
  static Future<void> _save(String key, String? value) async {
    if (value == null && Platform.isIOS) return;
    await HomeWidget.saveWidgetData<String>(key, value);
  }

  static Future<void> init() async {
    await HomeWidget.setAppGroupId(_appGroupId);

    // Register the background callback for interactive widget actions
    await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
  }

  /// Writes the next three active reminders for the Android reminders
  /// widget. Due dates go as epoch days so the widget can say "in N days"
  /// on its own as days pass.
  static Future<void> syncReminders(Iterable<ReminderModel> reminders) async {
    if (!Platform.isAndroid) return;
    final next = ReminderSchedule.sorted(
      reminders.where((r) => r.isActive),
    ).take(3).toList();
    for (var i = 0; i < 3; i++) {
      final r = i < next.length ? next[i] : null;
      final d = r?.effectiveDate;
      await _save('reminder_${i}_id', r?.id);
      await _save('reminder_${i}_title', r?.title);
      await _save(
        'reminder_${i}_day',
        d == null
            ? null
            : (DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
                      Duration.millisecondsPerDay)
                  .toString(),
      );
    }
    await HomeWidget.updateWidget(androidName: 'RemindersWidgetProvider');
  }

  // --- Goals widget (Android) ----------------------------------------------
  // The Hive boxes are never opened from the background isolate: a tap on a
  // goal's check only appends to a queue in the widget's shared storage (and
  // redraws the widget optimistically). The app merges that queue into
  // GoalCubit on start and on resume, then writes the real data back.

  static StreamSubscription<dynamic>? _goalSub;
  static Timer? _goalDebounce;
  static Timer? _midnight;
  static _GoalWidgetLifecycle? _lifecycle;

  /// Keeps the goals widget in sync with [cubit]: now, on every goal or
  /// transaction change (the cubit emits), on resume and at midnight.
  static Future<void> bindGoals(GoalCubit cubit) async {
    if (!Platform.isAndroid) return; // no iOS widget extension in this project
    await _goalSub?.cancel();
    _goalSub = cubit.stream.listen((_) {
      _goalDebounce?.cancel();
      _goalDebounce = Timer(
        const Duration(milliseconds: 400),
        () => syncGoals(cubit),
      );
    });
    final old = _lifecycle;
    if (old != null) WidgetsBinding.instance.removeObserver(old);
    _lifecycle = _GoalWidgetLifecycle(() => syncGoals(cubit));
    WidgetsBinding.instance.addObserver(_lifecycle!);
    _armMidnight(cubit);
    await syncGoals(cubit);
  }

  static void _armMidnight(GoalCubit cubit) {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 2);
    _midnight = Timer(next.difference(now), () async {
      await syncGoals(cubit);
      _armMidnight(cubit);
    });
  }

  /// Merges the checks tapped on the widget into the goals. Returns how many
  /// days were applied.
  static Future<int> mergePendingGoals(GoalCubit cubit) async {
    if (!Platform.isAndroid) return 0;
    try {
      final raw = await HomeWidget.getWidgetData<String>(GoalWidgetKeys.pending);
      final pending = GoalWidgetQueue.parse(raw);
      if (pending.isEmpty) return 0;
      final applied = await cubit.applyPending(pending);
      // Keep taps that arrived while merging.
      final latest = GoalWidgetQueue.parse(
        await HomeWidget.getWidgetData<String>(GoalWidgetKeys.pending),
      );
      final rest = latest.where((e) => !pending.contains(e)).toList();
      await _save(
        GoalWidgetKeys.pending,
        rest.isEmpty ? null : GoalWidgetQueue.encode(rest),
      );
      return applied;
    } catch (e) {
      log('Merging widget goal taps failed: $e', name: 'HomeWidget');
      return 0;
    }
  }

  /// Writes today's goals for the Android goals widget and redraws it.
  static Future<void> syncGoals(GoalCubit cubit) async {
    if (!Platform.isAndroid) return;
    try {
      await mergePendingGoals(cubit);
      if (cubit.state.isEmpty) cubit.load();
      final data = GoalWidgetData.build(
        day: GoalStreak.keyOf(cubit.today),
        due: cubit.dueToday,
        progressOf: cubit.progressOf,
        statusOf: cubit.statusOf,
      );
      await _save(GoalWidgetKeys.data, data.encode());
      await HomeWidget.updateWidget(androidName: GoalWidgetKeys.androidProvider);
    } catch (e) {
      log('Goals widget sync failed: $e', name: 'HomeWidget');
    }
  }

  /// Updates the widget with the latest balance.
  static Future<void> updateBalanceWidget(int totalBalanceInCents) async {
    // The Android widget never shows the balance (privacy): don't store it.
    if (Platform.isAndroid) {
      await _save('total_balance', null);
      return;
    }
    final balance = totalBalanceInCents / 100.0;

    // Format the balance as needed
    final formattedBalance = balance.toStringAsFixed(2);

    // Save the data so the native side can read it
    await _save('total_balance', formattedBalance);

    // Trigger an update
    await HomeWidget.updateWidget(
      iOSName: _iOSWidgetName,
      androidName: _androidWidgetName,
    );
  }

  /// Removes default account IDs from the widget's shared preferences, so the
  /// background quick-add can't post to an account that no longer exists.
  static Future<void> clearDefaultAccounts({
    bool pay = false,
    bool gain = false,
  }) async {
    if (pay) {
      await _save('default_pay_account_id', null);
    }
    if (gain) {
      await _save('default_gain_account_id', null);
    }
  }

  /// Syncs the default account IDs to widget shared preferences.
  ///
  /// This must be called whenever the user changes their default accounts
  /// so the background callback can read them without opening the app.
  static Future<void> syncDefaultAccounts({
    String? defaultPayId,
    String? defaultGainId,
  }) async {
    if (defaultPayId != null) {
      await _save('default_pay_account_id', defaultPayId);
    }
    if (defaultGainId != null) {
      await _save('default_gain_account_id', defaultGainId);
    }
  }

  /// Syncs the top 4 active categories to the widget.
  static Future<void> syncTopCategories(List<CategoryModel> categories) async {
    final storage = locator<StorageService>();
    final List<dynamic>? storedIdsDynamic = await storage.getData(
      key: 'widget_category_ids',
    );

    List<CategoryModel> selectedCategories = [];

    if (storedIdsDynamic != null && storedIdsDynamic.isNotEmpty) {
      final storedIds = storedIdsDynamic.cast<String>();
      for (final id in storedIds) {
        try {
          final cat = categories.firstWhere((c) => c.id == id && c.isActive);
          selectedCategories.add(cat);
        } catch (_) {
          // Ignore if category not found or inactive
        }
      }
    }

    // Fallback to first 4 active categories if no custom selection
    if (selectedCategories.isEmpty) {
      selectedCategories = categories.where((c) => c.isActive).take(4).toList();
    } else {
      selectedCategories = selectedCategories.take(4).toList();
    }

    // Clear old categories first
    for (int i = 0; i < 4; i++) {
      await _save('category_id_$i', null);
      await _save('category_name_$i', null);
    }

    // Save new ones
    for (int i = 0; i < selectedCategories.length; i++) {
      await _save('category_id_$i', selectedCategories[i].id);
      await _save('category_name_$i', selectedCategories[i].name);
    }

    await HomeWidget.updateWidget(
      iOSName: _iOSWidgetName,
      androidName: _androidWidgetName,
    );
  }
}

/// Top-level background callback for widget interactions.
///
/// This runs in a **background isolate** — no UI, no BLoC, no locator.
/// We must manually initialize Hive, read accounts/transactions, and save.
///
/// Supported URIs:
/// - `mo7sba://quick_pay?amount=50` → pay 50 from default account
/// - `mo7sba://quick_gain?amount=50` → gain 50 to default account
@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  log('Widget background callback: $uri', name: 'HomeWidget');

  if (uri == null) return;
  if (uri.scheme != 'mo7sba') return;

  if (uri.host == 'goal_done') {
    await _queueGoalDone(uri.queryParameters['id']);
    return;
  }

  final host = uri.host;
  final amountStr = uri.queryParameters['amount'];

  if (amountStr == null) return;
  final amount = double.tryParse(amountStr);
  if (amount == null || amount <= 0) return;

  // Determine transaction type
  TransactionType type;
  switch (host) {
    case 'quick_pay':
    case 'quick_add_custom':
      // The keypad widget will only support 'pay' natively for simplicity
      type = TransactionType.pay;
      break;
    case 'quick_gain':
      type = TransactionType.gain;
      break;
    default:
      return;
  }

  try {
    // Initialize Hive in background isolate
    WidgetsFlutterBinding.ensureInitialized();
    final dir = await getApplicationDocumentsDirectory();
    Hive.init(dir.path);

    // Register all adapters needed
    _registerAdaptersIfNeeded();

    // Open boxes
    final transactionBox = await Hive.openBox<TransactionModel>(
      TransactionRepository.boxName,
    );
    final accountBox = await Hive.openBox<AccountModel>(
      AccountRepository.boxName,
    );

    // Get default account ID from home_widget shared preferences
    final defaultPayId = await HomeWidget.getWidgetData<String>(
      'default_pay_account_id',
    );
    final defaultGainId = await HomeWidget.getWidgetData<String>(
      'default_gain_account_id',
    );

    final accountId = type == TransactionType.pay
        ? defaultPayId
        : defaultGainId;

    // If no default account, try the first available account
    String? resolvedAccountId = accountId;
    if (resolvedAccountId == null && accountBox.isNotEmpty) {
      resolvedAccountId = accountBox.values.first.id;
    }

    if (resolvedAccountId == null) {
      log('No account available for quick add', name: 'HomeWidget');
      return;
    }

    // Create the transaction
    final amountInCents = (amount * 100).round();
    final now = DateTime.now();
    final categoryId = uri.queryParameters['category'];

    final transaction = TransactionModel(
      id: now.microsecondsSinceEpoch.toString(),
      type: type,
      amount: amountInCents,
      date: now,
      createdAt: now,
      fromAccountId: type == TransactionType.pay ? resolvedAccountId : null,
      toAccountId: type == TransactionType.gain ? resolvedAccountId : null,
      categoryId: categoryId,
      note: 'إضافة سريعة من الويدجت',
    );

    // Save transaction
    await transactionBox.put(transaction.id, transaction);
    log('Transaction saved: ${transaction.id}', name: 'HomeWidget');

    // Recalculate total balance
    final poolBox = await Hive.openBox<PoolModel>('pools_box');

    // We can't call .init() again since boxes are already open,
    // but the repos need their boxes. Let's calculate manually.
    final allAccounts = accountBox.values.toList();
    final allTransactions = transactionBox.values.toList();

    int totalBalance = 0;
    for (final account in allAccounts) {
      totalBalance += AccountingService.balanceFromLedger(
        account.id,
        account.initialBalance,
        allTransactions,
      );
    }

    // Update widget
    await HomeWidgetService.updateBalanceWidget(totalBalance);

    // Clean up
    await transactionBox.close();
    await accountBox.close();
    await poolBox.close();
  } catch (e, stack) {
    log(
      'Error in widget background callback: $e',
      name: 'HomeWidget',
      stackTrace: stack,
    );
  }
}

/// A tap on a goal's check in the widget. Shared storage only (no Hive): the
/// id goes to the pending queue and the widget data is updated optimistically.
Future<void> _queueGoalDone(String? goalId) async {
  if (goalId == null || goalId.isEmpty) return;
  try {
    final r = GoalWidgetQueue.applyTap(
      dataJson: await HomeWidget.getWidgetData<String>(GoalWidgetKeys.data),
      queueRaw: await HomeWidget.getWidgetData<String>(GoalWidgetKeys.pending),
      goalId: goalId,
      today: GoalStreak.keyOf(DateTime.now()),
    );
    if (r.changed) {
      await HomeWidget.saveWidgetData<String>(GoalWidgetKeys.pending, r.queue);
      await HomeWidget.saveWidgetData<String>(GoalWidgetKeys.data, r.data);
    }
    await HomeWidget.updateWidget(androidName: GoalWidgetKeys.androidProvider);
  } catch (e, stack) {
    log('Goal widget tap failed: $e', name: 'HomeWidget', stackTrace: stack);
  }
}

/// Merges queued widget taps and re-syncs when the app comes back.
class _GoalWidgetLifecycle with WidgetsBindingObserver {
  final Future<void> Function() onResume;
  _GoalWidgetLifecycle(this.onResume);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResume();
  }
}

/// Registers Hive adapters if not already registered.
void _registerAdaptersIfNeeded() {
  if (!Hive.isAdapterRegistered(50)) {
    Hive.registerAdapter(IconDataAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(AccountModelAdapter());
  }
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(CategoryModelAdapter());
  }
  if (!Hive.isAdapterRegistered(4)) {
    Hive.registerAdapter(SubCategoryModelAdapter());
  }
  if (!Hive.isAdapterRegistered(5)) {
    Hive.registerAdapter(PoolModelAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(TransactionModelAdapter());
  }
  if (!Hive.isAdapterRegistered(6)) {
    Hive.registerAdapter(TransactionTypeAdapter());
  }
  if (!Hive.isAdapterRegistered(7)) {
    Hive.registerAdapter(GameyaModelAdapter());
  }
  if (!Hive.isAdapterRegistered(8)) {
    Hive.registerAdapter(TransactionSplitAdapter());
  }
}
