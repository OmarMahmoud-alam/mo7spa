import 'dart:developer';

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
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/utils/locator.dart';

class HomeWidgetService {
  static const String _appGroupId = 'group.com.tech.mo7sba';
  static const String _iOSWidgetName = 'Mo7sbaWidget';
  static const String _androidWidgetName = 'Mo7sbaWidgetProvider';

  static Future<void> init() async {
    await HomeWidget.setAppGroupId(_appGroupId);

    // Register the background callback for interactive widget actions
    await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
  }

  /// Updates the widget with the latest balance.
  static Future<void> updateBalanceWidget(int totalBalanceInCents) async {
    final balance = totalBalanceInCents / 100.0;

    // Format the balance as needed
    final formattedBalance = balance.toStringAsFixed(2);

    // Save the data so the native side can read it
    await HomeWidget.saveWidgetData<String>('total_balance', formattedBalance);

    // Trigger an update
    await HomeWidget.updateWidget(
      iOSName: _iOSWidgetName,
      androidName: _androidWidgetName,
    );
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
      await HomeWidget.saveWidgetData<String>(
        'default_pay_account_id',
        defaultPayId,
      );
    }
    if (defaultGainId != null) {
      await HomeWidget.saveWidgetData<String>(
        'default_gain_account_id',
        defaultGainId,
      );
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
      await HomeWidget.saveWidgetData<String>('category_id_$i', null);
      await HomeWidget.saveWidgetData<String>('category_name_$i', null);
    }

    // Save new ones
    for (int i = 0; i < selectedCategories.length; i++) {
      await HomeWidget.saveWidgetData<String>(
        'category_id_$i',
        selectedCategories[i].id,
      );
      await HomeWidget.saveWidgetData<String>(
        'category_name_$i',
        selectedCategories[i].name,
      );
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
      totalBalance += _calculateAccountBalance(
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

/// Calculates account balance from transactions (same logic as AccountingService).
int _calculateAccountBalance(
  String accountId,
  int initialBalance,
  List<TransactionModel> transactions,
) {
  int balance = initialBalance;

  for (var t in transactions) {
    final expense = t.expenseAmount;

    // Splits logic
    bool handledBySplits = false;
    if (t.fromSplits != null && t.fromSplits!.isNotEmpty) {
      for (var s in t.fromSplits!) {
        if (s.accountId == accountId) {
          balance -= (s.amount + s.expenseAmount);
        }
      }
      handledBySplits = true;
    }
    if (t.toSplits != null && t.toSplits!.isNotEmpty) {
      for (var s in t.toSplits!) {
        if (s.accountId == accountId) {
          balance += (s.amount - s.expenseAmount);
        }
      }
      handledBySplits = true;
    }
    if (handledBySplits) continue;

    // Legacy logic
    if (t.type == TransactionType.pay && t.fromAccountId == accountId) {
      balance -= (t.amount + expense);
    } else if (t.type == TransactionType.gain && t.toAccountId == accountId) {
      balance += (t.amount - expense);
    } else if (t.type == TransactionType.giveLoan &&
        t.fromAccountId == accountId) {
      balance -= (t.amount + expense);
    } else if (t.type == TransactionType.getLoan &&
        t.toAccountId == accountId) {
      balance += (t.amount - expense);
    } else if (t.type == TransactionType.accountTransfer) {
      if (t.fromAccountId == accountId) {
        balance -= (t.amount + expense);
      } else if (t.toAccountId == accountId) {
        balance += t.amount;
      }
    } else if (t.type == TransactionType.poolToAccountTransfer &&
        t.toAccountId == accountId) {
      balance += (t.amount - expense);
    } else if (t.type == TransactionType.accountToPoolTransfer &&
        t.fromAccountId == accountId) {
      balance -= (t.amount + expense);
    } else if (t.type == TransactionType.repayLoan &&
        t.fromAccountId == accountId) {
      balance -= (t.amount + expense);
    } else if (t.type == TransactionType.collectLoan &&
        t.toAccountId == accountId) {
      balance += (t.amount - expense);
    } else if (t.type == TransactionType.gameyaPayment &&
        t.fromAccountId == accountId) {
      balance -= t.amount;
    } else if (t.type == TransactionType.gameyaIncome &&
        t.toAccountId == accountId) {
      balance += t.amount;
    }
  }
  return balance;
}
