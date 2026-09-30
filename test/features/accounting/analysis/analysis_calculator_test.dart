import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

final _start = DateTime(2024, 1, 1);
final _end = DateTime(2024, 1, 3, 23, 59);
final _created = DateTime(2023, 1, 1);

TransactionModel _tx(
  String id,
  TransactionType type,
  int amount,
  DateTime date, {
  String? from,
  String? to,
  String? cat,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: date,
  createdAt: _created,
  fromAccountId: from,
  toAccountId: to,
  categoryId: cat,
);

final _accounts = [
  AccountModel(
    id: 'a1',
    name: 'Cash',
    initialBalance: 1000,
    currency: 'EGP',
    createdAt: _created,
    color: 1,
  ),
  AccountModel(
    id: 'a2',
    name: 'Bank',
    initialBalance: 500,
    currency: 'EGP',
    createdAt: _created,
    color: 2,
  ),
];

const _categories = [
  CategoryModel(
    id: 'c1',
    name: 'Food',
    color: 0xFF111111,
    iconPoint: Icons.fastfood,
  ),
  CategoryModel(
    id: 'c2',
    name: 'Transport',
    color: 0xFF222222,
    iconPoint: Icons.commute,
  ),
];

final _txs = [
  _tx('t1', TransactionType.gain, 5000, DateTime(2024, 1, 1, 12), to: 'a1'),
  _tx(
    't2',
    TransactionType.pay,
    1000,
    DateTime(2024, 1, 1, 13),
    from: 'a1',
    cat: 'c1',
  ),
  _tx(
    't3',
    TransactionType.pay,
    4000,
    DateTime(2024, 1, 2, 10),
    from: 'a2',
    cat: 'c2',
  ),
  _tx(
    't4',
    TransactionType.pay,
    2000,
    DateTime(2024, 1, 3, 9),
    from: 'a1',
    cat: 'c1',
  ),
  _tx(
    't5',
    TransactionType.accountTransfer,
    700,
    DateTime(2024, 1, 3, 10),
    from: 'a1',
    to: 'a2',
  ),
  _tx(
    'old',
    TransactionType.pay,
    9999,
    DateTime(2023, 12, 1),
    from: 'a1',
    cat: 'c1',
  ),
];

void main() {
  const calc = AnalysisCalculator();

  group('type classification', () {
    test('income types', () {
      for (final t in [
        TransactionType.gain,
        TransactionType.getLoan,
        TransactionType.collectLoan,
        TransactionType.poolToAccountTransfer,
      ]) {
        expect(calc.isIncomeType(t), isTrue);
        expect(calc.isExpenseType(t), isFalse);
      }
    });

    test('expense types', () {
      for (final t in [
        TransactionType.pay,
        TransactionType.giveLoan,
        TransactionType.repayLoan,
        TransactionType.accountToPoolTransfer,
      ]) {
        expect(calc.isExpenseType(t), isTrue);
        expect(calc.isIncomeType(t), isFalse);
      }
    });

    test('account transfer is neither', () {
      expect(calc.isIncomeType(TransactionType.accountTransfer), isFalse);
      expect(calc.isExpenseType(TransactionType.accountTransfer), isFalse);
    });
  });

  group('applyFilters', () {
    test('date range only (inclusive)', () {
      final r = calc.applyFilters(_txs, startDate: _start, endDate: _end);
      expect(r.map((t) => t.id), ['t1', 't2', 't3', 't4', 't5']);
    });

    test('category filter', () {
      final r = calc.applyFilters(
        _txs,
        startDate: _start,
        endDate: _end,
        categoryId: 'c1',
      );
      expect(r.map((t) => t.id), ['t2', 't4']);
    });

    test('account filter matches from or to', () {
      final r = calc.applyFilters(
        _txs,
        startDate: _start,
        endDate: _end,
        accountId: 'a2',
      );
      expect(r.map((t) => t.id), ['t3', 't5']);
    });

    test('type filter', () {
      final r = calc.applyFilters(
        _txs,
        startDate: _start,
        endDate: _end,
        transactionType: TransactionType.gain,
      );
      expect(r.map((t) => t.id), ['t1']);
    });
  });

  group('categoryBreakdown', () {
    test('sums expenses per category sorted desc with percentages', () {
      final filtered = calc.applyFilters(
        _txs,
        startDate: _start,
        endDate: _end,
      );
      final r = calc.categoryBreakdown(filtered, _categories);
      expect(r.map((c) => c.categoryId), ['c2', 'c1']);
      expect(r[0].totalAmount, 4000);
      expect(r[1].totalAmount, 3000);
      expect(r[0].percentage, closeTo(4000 / 7000 * 100, 1e-9));
      expect(r[1].name, 'Food');
      expect(r[1].color, 0xFF111111);
    });

    test('ignores unknown categories and empty input', () {
      final orphan = [
        _tx('x', TransactionType.pay, 10, _start, from: 'a1', cat: 'zzz'),
      ];
      expect(calc.categoryBreakdown(orphan, _categories), isEmpty);
      expect(calc.categoryBreakdown(const [], _categories), isEmpty);
    });
  });

  group('dailyTrend', () {
    test('covers every day in range with income/expense', () {
      final filtered = calc.applyFilters(
        _txs,
        startDate: _start,
        endDate: _end,
      );
      final r = calc.dailyTrend(filtered, _start, _end);
      expect(r.length, 3);
      expect((r[0].income, r[0].expense), (5000, 1000));
      expect((r[1].income, r[1].expense), (0, 4000));
      expect((r[2].income, r[2].expense), (0, 2000));
      expect(r.first.date, _start);
    });
  });

  group('accountBalances', () {
    test('initial balance plus flows, sorted desc', () {
      final r = calc.accountBalances(_accounts, _txs);
      // a1: 1000 + 5000 - 1000 - 2000 - 700 - 9999 = -7699
      // a2: 500 - 4000 + 700 = -2800
      expect(r.map((a) => a.accountId), ['a2', 'a1']);
      expect(r[0].balance, -2800);
      expect(r[1].balance, -7699);
      expect(r[0].name, 'Bank');
      expect(r[0].color, 2);
    });
  });

  group('spendingStats', () {
    test('average uses integer division, highest day found', () {
      final filtered = calc.applyFilters(
        _txs,
        startDate: _start,
        endDate: _end,
      );
      final (avg, day, amount) = calc.spendingStats(filtered, _start, _end);
      // total 7000 over 3 days -> 2333
      expect(avg, 2333);
      expect(day, DateTime(2024, 1, 2));
      expect(amount, 4000);
    });

    test('no expenses yields zeros', () {
      final (avg, day, amount) = calc.spendingStats(const [], _start, _end);
      expect(avg, 0);
      expect(day, isNull);
      expect(amount, 0);
    });
  });
}
