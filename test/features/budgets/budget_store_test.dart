// Budgets on a real Hive store: persistence, alert-once logic after a save,
// backup round trip (and older backups) and the chat answers.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' show IconData;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/budgets/data/budget_alert_service.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';
import 'package:mo7spa/features/stash/data/money_answerer.dart';
import 'package:mo7spa/features/stash/data/money_query_parser.dart';

TransactionModel _pay(String id, int amount, DateTime date, {String? cat}) =>
    TransactionModel(
      id: id,
      type: TransactionType.pay,
      amount: amount,
      date: date,
      createdAt: date,
      fromAccountId: 'cash',
      categoryId: cat,
    );

void main() {
  late Directory dir;
  late BudgetRepository budgets;
  late TransactionRepository txs;
  late BudgetAlertService alerts;
  late BackupService backup;
  late MoneyAnswerer answerer;
  final alertsSeen = <BudgetAlert>[];
  var now = DateTime(2026, 10, 21, 14);
  const parser = MoneyQueryParser();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('home_widget'),
          (call) async => null,
        );
    dir = await Directory.systemTemp.createTemp('mo7spa_budgets_');
    await locator.reset();
    Hive.init('${dir.path}/hive');
    await setupAccounting(locator);
    await initAccountingRepositories();

    budgets = locator<BudgetRepository>();
    txs = locator<TransactionRepository>();
    await locator<AccountRepository>().add(
      AccountModel(
        id: 'cash',
        name: 'كاش',
        initialBalance: 1000000,
        currency: 'EGP',
        createdAt: DateTime(2026),
      ),
    );
    final cats = locator<CategoryRepository>();
    await cats.add(
      const CategoryModel(
        id: 'food',
        name: 'أكل وشرب',
        color: 0xFF00AA00,
        iconPoint: IconData(0xe000),
        subCategories: [
          SubCategoryModel(id: 'cof', categoryId: 'food', name: 'قهوة'),
        ],
      ),
    );
    await cats.add(
      const CategoryModel(
        id: 'bus',
        name: 'مواصلات',
        color: 0xFF0000AA,
        iconPoint: IconData(0xe001),
      ),
    );
    alerts = BudgetAlertService(
      repo: budgets,
      transactions: txs,
      categories: cats,
      onAlert: alertsSeen.add,
      clock: () => now,
    );
    backup = BackupService(
      locator<AccountRepository>(),
      txs,
      cats,
      locator(),
      locator<GameyaRepository>(),
      locator<PersonRepository>(),
      null,
      () async => Directory('${dir.path}/backups'),
      null,
      null,
      null,
      null,
      budgets,
    );
    answerer = MoneyAnswerer(
      transactions: txs,
      accounts: locator<AccountRepository>(),
      categories: cats,
      people: locator<PersonRepository>(),
      gameyas: locator<GameyaRepository>(),
      accounting: locator<AccountingService>(),
      budgets: budgets,
      clock: () => now,
    );
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  Future<BudgetAlert?> save(
    String id,
    int amount, {
    String? cat = 'food',
  }) async {
    final t = _pay(id, amount, now, cat: cat);
    await txs.add(t);
    return alerts.check(t);
  }

  test('budgets persist across a reopened box; zero removes', () async {
    await budgets.setBudget('food', 100000);
    await budgets.setBudget('bus', 20000);
    expect(budgets.getAll(), {'food': 100000, 'bus': 20000});
    await Hive.box(BudgetRepository.boxName).close();
    await budgets.init();
    expect(budgets.getAll(), {'food': 100000, 'bus': 20000});
    await budgets.setBudget('bus', 0);
    expect(budgets.budgetOf('bus'), isNull);
    expect(budgets.alertsEnabled, isTrue);
  });

  test(
    'alert fires once per threshold, after the save, never blocks',
    () async {
      expect(await save('t1', 50000), isNull); // 50%
      final warn = await save('t2', 35000); // 85%
      expect(warn!.threshold, 80);
      expect(warn.message, '⚠️ وصلت 85% من ميزانية أكل وشرب — فاضل 150 ج.م');
      expect(await save('t3', 2000), isNull); // 87%, already warned
      final over = await save('t4', 25000); // 112%
      expect(over!.threshold, 100);
      expect(over.message, '🚨 عديت ميزانية أكل وشرب بـ 120 ج.م');
      expect(await save('t5', 5000), isNull); // still over, already announced
      expect(alertsSeen.map((a) => a.threshold), [80, 100]);
      // the expenses themselves were saved regardless
      expect(txs.getAll().where((t) => t.id.startsWith('t')).length, 5);
    },
  );

  test(
    'other categories, income, old months and no budget stay silent',
    () async {
      expect(
        await save('u1', 999999, cat: 'bus'),
        isNull,
      ); // budget was removed
      expect(await save('u2', 999999, cat: null), isNull);
      final old = _pay('u3', 999999, DateTime(2026, 9, 5), cat: 'food');
      await txs.add(old);
      expect(await alerts.check(old), isNull);
      final income = TransactionModel(
        id: 'u4',
        type: TransactionType.gain,
        amount: 999999,
        date: now,
        createdAt: now,
        toAccountId: 'cash',
        categoryId: 'food',
      );
      await txs.add(income);
      expect(await alerts.check(income), isNull);
    },
  );

  test(
    'a new month warns again; editing the budget resets the memory',
    () async {
      final before = alertsSeen.length;
      now = DateTime(2026, 11, 2, 10);
      // November starts fresh: 900 of 1000 is a first warning for the month.
      expect((await save('n1', 90000))!.threshold, 80);
      expect(alertsSeen.length, before + 1);
      expect(await save('n2', 100), isNull); // already announced in November

      await budgets.setBudget('food', 95000); // new limit, announce again
      expect((await save('n3', 100))!.threshold, 80);
    },
  );

  test(
    'backup round trip keeps budgets, toggle and announced alerts',
    () async {
      now = DateTime(2026, 10, 21, 14);
      await budgets.setBudget('food', 123400);
      await budgets.setBudget('bus', 5000);
      await budgets.setAlertsEnabled(false);
      await budgets.markFired('bus', now, 80);

      final json =
          jsonDecode(jsonEncode(await backup.createBackupJson()))
              as Map<String, dynamic>;
      expect(json['version'], BackupService.formatVersion);

      await budgets.remove('food');
      await budgets.setAlertsEnabled(true);
      await backup.restoreFromJson(json);

      expect(budgets.getAll(), {'food': 123400, 'bus': 5000});
      expect(budgets.alertsEnabled, isFalse);
      expect(budgets.firedThreshold('bus', now), 80);
    },
  );

  test(
    'an older backup without budgets is restorable and clears budgets',
    () async {
      final json = await backup.createBackupJson();
      json.remove('budgets');
      json['version'] = 5;
      BackupService.validateBackup(json);
      await backup.restoreFromJson(json);
      expect(budgets.getAll(), isEmpty);
    },
  );

  group('chat', () {
    setUpAll(() async {
      now = DateTime(2026, 10, 21, 14);
      for (final t in txs.getAll().toList()) {
        await txs.delete(t.id);
      }
      await budgets.restoreJson(null);
      await budgets.setBudget('food', 100000);
      await budgets.setBudget('bus', 20000);
      await txs.add(_pay('c1', 65000, DateTime(2026, 10, 5), cat: 'food'));
      await txs.add(_pay('c2', 23000, DateTime(2026, 10, 6), cat: 'bus'));
      await txs.add(_pay('c3', 90000, DateTime(2026, 9, 6), cat: 'food'));
    });

    MoneyAnswer ask(String q) {
      final intent = parser.parse(q, names: answerer.names(), now: now);
      expect(intent, isA<BudgetIntent>(), reason: q);
      return answerer.answer(intent!);
    }

    test('one category: remaining and pace', () {
      final a = ask('فاضلي كام في ميزانية الأكل؟');
      expect(a.text, contains('فاضلك 350 ج.م في ميزانية أكل وشرب'));
      expect(a.text, contains('صرفت 650 ج.م من 1,000 ج.م'));
      expect(a.text, contains('حوالي 31.81 ج.م في اليوم'));
      expect(a.destination, MoneyDestination.budgets);
    });

    test('over a budget', () {
      final a = ask('ميزانية المواصلات');
      expect(a.text, contains('زودت 30 ج.م عن ميزانية مواصلات'));
    });

    test('all budgets: total plus a line per category', () {
      final a = ask('الميزانية ماشية ازاي؟');
      expect(a.text, contains('فاضلك 320 ج.م من إجمالي الميزانيات'));
      expect(a.lines.map((l) => l.label), ['مواصلات', 'أكل وشرب']);
      expect(a.lines.first.value, '115% • زودت 30 ج.م');
      expect(ask('ميزانيتي').lines.length, 2);
    });

    test('no budget set / category without one', () async {
      await budgets.remove('bus');
      expect(
        ask('ميزانية المواصلات').text,
        contains('مفيش ميزانية متحطة لـ مواصلات'),
      );
      await budgets.restoreJson(null);
      expect(ask('ميزانيتي').text, contains('لسه محطتش ميزانية'));
    });
  });
}
