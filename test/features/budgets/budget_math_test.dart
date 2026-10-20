// Pure budget logic: thresholds, over, pace, month boundaries, fees/splits and
// sub-categories (spent must match the analysis calculator).
import 'package:flutter/material.dart' show IconData;
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';

TransactionModel _pay(
  String id,
  int amount,
  DateTime date, {
  String? cat = 'food',
  String? sub,
  int fee = 0,
  TransactionType type = TransactionType.pay,
  List<TransactionSplit>? splits,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: date,
  createdAt: date,
  fromAccountId: 'a',
  categoryId: cat,
  subCategoryId: sub,
  expenseAmount: fee,
  fromSplits: splits,
);

void main() {
  const calc = BudgetCalculator();
  final now = DateTime(2026, 10, 21, 14); // 11 days left incl. today
  const cats = [
    CategoryModel(
      id: 'food',
      name: 'الأكل',
      color: 0xFF00AA00,
      iconPoint: IconData(0xe000),
      subCategories: [
        SubCategoryModel(id: 'cof', categoryId: 'food', name: 'قهوة'),
      ],
    ),
    CategoryModel(
      id: 'bus',
      name: 'مواصلات',
      color: 0xFF0000AA,
      iconPoint: IconData(0xe001),
    ),
  ];

  BudgetStatus food(int spent, {int budget = 100000}) => BudgetStatus(
    categoryId: 'food',
    name: 'الأكل',
    budget: budget,
    spent: spent,
  );

  group('thresholds', () {
    test('ok below 80%, warning from 80%, over from 100%', () {
      expect(food(79999).level, BudgetLevel.ok);
      expect(food(80000).level, BudgetLevel.warning);
      expect(food(99999).level, BudgetLevel.warning);
      expect(food(100000).level, BudgetLevel.over);
      expect(food(150000).level, BudgetLevel.over);
    });

    test('percent, remaining and overBy', () {
      expect(food(85000).percent, 85);
      expect(food(85000).remaining, 15000);
      expect(food(85000).overBy, 0);
      expect(food(112000).overBy, 12000);
      expect(food(112000).fraction, 1.0);
      expect(food(0).fraction, 0);
    });
  });

  group('spent', () {
    test('counts only expenses this month, fees and splits like analysis', () {
      final txs = [
        _pay('a', 10000, DateTime(2026, 10, 1)), // first moment of the month
        _pay('b', 5000, DateTime(2026, 10, 31, 23, 59, 59), fee: 100),
        _pay('c', 7000, DateTime(2026, 9, 30, 23, 59, 59)), // last month
        _pay('d', 9000, DateTime(2026, 11, 1)), // next month
        _pay(
          'e',
          3000,
          DateTime(2026, 10, 10),
          splits: const [
            TransactionSplit(accountId: 'a', amount: 2000, expenseAmount: 50),
            TransactionSplit(accountId: 'b', amount: 1000, expenseAmount: 20),
          ],
        ),
        _pay('f', 4000, DateTime(2026, 10, 12), type: TransactionType.gain),
        _pay('g', 4000, DateTime(2026, 10, 12), type: TransactionType.giveLoan),
        _pay('h', 800, DateTime(2026, 10, 12), cat: 'bus'),
        _pay('i', 600, DateTime(2026, 10, 12), cat: null),
      ];
      final spent = calc.spentByCategory(txs, now);
      // 10000 + (5000+100) + (2000+50 + 1000+20)
      expect(spent['food'], 18170);
      expect(spent['bus'], 800);
    });

    test('sub-category expenses count toward the parent category', () {
      final txs = [
        _pay('a', 4000, DateTime(2026, 10, 3), sub: 'cof'),
        _pay('b', 6000, DateTime(2026, 10, 4)),
      ];
      final s = calc.statuses({'food': 100000}, cats, txs, now).single;
      expect(s.spent, 10000);
    });

    test('statuses skip deleted categories and sort by usage', () {
      final txs = [
        _pay('a', 90000, DateTime(2026, 10, 3)),
        _pay('b', 10000, DateTime(2026, 10, 3), cat: 'bus'),
      ];
      final list = calc.statuses(
        {'food': 100000, 'bus': 100000, 'gone': 5000},
        cats,
        txs,
        now,
      );
      expect(list.map((e) => e.categoryId), ['food', 'bus']);
      final sum = calc.summary(list);
      expect(sum.totalBudget, 200000);
      expect(sum.totalSpent, 100000);
      expect(sum.percent, 50);
    });
  });

  group('pace and month', () {
    test('days left includes today', () {
      expect(BudgetCalculator.daysLeft(DateTime(2026, 10, 21)), 11);
      expect(BudgetCalculator.daysLeft(DateTime(2026, 10, 31)), 1);
      expect(BudgetCalculator.daysLeft(DateTime(2026, 10, 1)), 31);
      expect(BudgetCalculator.daysLeft(DateTime(2028, 2, 10)), 20); // leap
    });

    test('per-day pace and hint text', () {
      // 55000 left over 11 days = 5000 a day = 50 ج.م
      final s = food(45000, budget: 100000);
      expect(BudgetCalculator.perDay(s.remaining, now), 5000);
      expect(
        BudgetText.paceHint(s, now),
        'عشان تكمّل الشهر، حوالي 50 ج.م في اليوم',
      );
      expect(BudgetText.paceHint(food(100000), now), isNull);
      expect(BudgetText.paceHint(food(120000), now), isNull);
    });

    test('remaining / over wording', () {
      expect(BudgetText.remainingOrOver(food(65000)), 'فاضلك 350 ج.م');
      expect(BudgetText.remainingOrOver(food(112000)), 'زودت 120 ج.م');
      expect(BudgetText.money(12050), '120.50 ج.م');
    });

    test('parseCents handles commas and Arabic digits', () {
      expect(BudgetText.parseCents('1,500'), 150000);
      expect(BudgetText.parseCents('٢٥٠.٥'), 25050);
      expect(BudgetText.parseCents(''), isNull);
      expect(BudgetText.parseCents('0'), isNull);
      expect(BudgetText.parseCents('abc'), isNull);
    });
  });

  group('alert planner (once per threshold)', () {
    test('first time at 80 and at 100 only', () {
      final warn = food(85000);
      final over = food(112000);
      expect(BudgetAlertPlanner.next(food(50000), 0), isNull);
      expect(BudgetAlertPlanner.next(warn, 0)!.threshold, 80);
      expect(BudgetAlertPlanner.next(warn, 80), isNull);
      expect(BudgetAlertPlanner.next(over, 80)!.threshold, 100);
      expect(BudgetAlertPlanner.next(over, 100), isNull);
      // jumping straight past both raises only the 100 alert
      expect(BudgetAlertPlanner.next(over, 0)!.threshold, 100);
    });

    test('messages', () {
      expect(
        BudgetAlertPlanner.next(food(85000), 0)!.message,
        '⚠️ وصلت 85% من ميزانية الأكل — فاضل 150 ج.م',
      );
      expect(
        BudgetAlertPlanner.next(food(112000), 0)!.message,
        '🚨 عديت ميزانية الأكل بـ 120 ج.م',
      );
      expect(
        BudgetAlertPlanner.next(food(100000), 0)!.message,
        '🚨 خلصت ميزانية الأكل بالكامل',
      );
    });
  });

  test('budget notification ids never collide with reminders or goals', () {
    for (final id in ['a', 'food', '1730000000000', 'x' * 40]) {
      for (final t in [80, 100]) {
        final n = ReminderNotificationService.budgetNotificationId(id, t);
        expect(n, lessThan(-1000000000)); // reminders are >= 0
        expect(n, greaterThan(-2147483648)); // fits an Int32
        final g = ReminderNotificationService.goalNotificationId(id, 0);
        expect(n, isNot(g));
      }
    }
    // goals never go below about -(0xfffff * 64 + 128)
    expect(-(0xfffff * 64 + 128) - 1, greaterThan(-2000000000));
    expect(
      ReminderNotificationService.budgetNotificationId('food', 80),
      isNot(ReminderNotificationService.budgetNotificationId('food', 100)),
    );
  });
}
