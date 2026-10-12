import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';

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
  int fee = 0,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: date,
  createdAt: _created,
  fromAccountId: from,
  toAccountId: to,
  categoryId: cat,
  expenseAmount: fee,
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
      for (final t in [TransactionType.gain, TransactionType.gameyaIncome]) {
        expect(calc.isIncomeType(t), isTrue);
        expect(calc.isExpenseType(t), isFalse);
      }
    });

    test('expense types', () {
      for (final t in [TransactionType.pay, TransactionType.gameyaPayment]) {
        expect(calc.isExpenseType(t), isTrue);
        expect(calc.isIncomeType(t), isFalse);
      }
    });

    test('loans are neither (tracked on the loans screen)', () {
      for (final t in [
        TransactionType.getLoan,
        TransactionType.collectLoan,
        TransactionType.giveLoan,
        TransactionType.repayLoan,
        TransactionType.loanOffset,
      ]) {
        expect(calc.isIncomeType(t), isFalse, reason: '$t');
        expect(calc.isExpenseType(t), isFalse, reason: '$t');
      }
    });

    test('account and pool transfers are neither', () {
      for (final t in [
        TransactionType.accountTransfer,
        TransactionType.poolToAccountTransfer,
        TransactionType.accountToPoolTransfer,
      ]) {
        expect(calc.isIncomeType(t), isFalse, reason: '$t');
        expect(calc.isExpenseType(t), isFalse, reason: '$t');
      }
    });
  });

  group('expenseOf / totals', () {
    test('expenseOf adds the fee to the amount', () {
      final t = _tx('f', TransactionType.pay, 1000, _start, fee: 25);
      expect(calc.expenseOf(t), 1025);
    });

    test('totals counts income amounts and expenses incl. fees', () {
      final list = [
        _tx('i1', TransactionType.gain, 5000, _start, fee: 100),
        _tx('i2', TransactionType.getLoan, 300, _start),
        _tx('i3', TransactionType.collectLoan, 200, _start),
        _tx('i4', TransactionType.gameyaIncome, 1000, _start),
        _tx('e1', TransactionType.pay, 1000, _start, fee: 25),
        _tx('e2', TransactionType.giveLoan, 400, _start, fee: 10),
        _tx('e3', TransactionType.repayLoan, 50, _start),
        _tx('e4', TransactionType.gameyaPayment, 700, _start),
        // Neither income nor expense: loans and transfers.
        _tx('n1', TransactionType.accountTransfer, 9000, _start, fee: 5),
        _tx('n2', TransactionType.poolToAccountTransfer, 8000, _start),
        _tx('n3', TransactionType.accountToPoolTransfer, 7000, _start),
      ];
      // income  = 5000 + 1000   = 6000 (getLoan/collectLoan excluded)
      // expense = 1025 + 700    = 1725 (giveLoan/repayLoan excluded)
      expect(calc.totals(list), (6000, 1725));
    });

    test('totals of an empty list is zero', () {
      expect(calc.totals(const []), (0, 0));
    });

    test('fees are counted in breakdown, trend and stats', () {
      final list = [
        _tx('a', TransactionType.pay, 1000, _start, cat: 'c1', fee: 50),
        _tx('b', TransactionType.gameyaPayment, 200, _start),
      ];
      // The gameya payment has no category, so it lands in "بدون تصنيف".
      final breakdown = calc.categoryBreakdown(list, _categories);
      expect(breakdown.map((c) => (c.categoryId, c.totalAmount)), [
        ('c1', 1050),
        (AnalysisCalculator.uncategorizedId, 200),
      ]);
      final trend = calc.dailyTrend(list, _start, _start);
      expect(trend.single.expense, 1250);
      final (avg, day, amount) = calc.spendingStats(list, _start, _start);
      expect((avg, day, amount), (1250, _start, 1250));
    });
  });

  group('TransactionModel.involvesAccount', () {
    TransactionModel split({
      String? from,
      String? to,
      List<String>? fromSplits,
      List<String>? toSplits,
    }) => TransactionModel(
      id: 's',
      type: TransactionType.accountTransfer,
      amount: 100,
      date: _start,
      createdAt: _created,
      fromAccountId: from,
      toAccountId: to,
      fromSplits: fromSplits
          ?.map((id) => TransactionSplit(accountId: id, amount: 50))
          .toList(),
      toSplits: toSplits
          ?.map((id) => TransactionSplit(accountId: id, amount: 50))
          .toList(),
    );

    test('matches direct from/to ids', () {
      final t = split(from: 'a1', to: 'a2');
      expect(t.involvesAccount('a1'), isTrue);
      expect(t.involvesAccount('a2'), isTrue);
      expect(t.involvesAccount('a3'), isFalse);
    });

    test('matches fromSplits and toSplits', () {
      final t = split(fromSplits: ['a1', 'a2'], toSplits: ['a3']);
      expect(t.involvesAccount('a1'), isTrue);
      expect(t.involvesAccount('a2'), isTrue);
      expect(t.involvesAccount('a3'), isTrue);
      expect(t.involvesAccount('a4'), isFalse);
    });

    test('no ids and no splits matches nothing', () {
      expect(split().involvesAccount('a1'), isFalse);
      expect(
        split(fromSplits: const [], toSplits: const []).involvesAccount('a1'),
        isFalse,
      );
    });

    test('applyFilters account filter includes split transactions', () {
      final list = [
        ..._txs,
        split(fromSplits: ['a2'], toSplits: ['a1']),
      ];
      final r = calc.applyFilters(
        list,
        startDate: _start,
        endDate: _end,
        accountId: 'a2',
      );
      expect(r.map((t) => t.id), ['t3', 't5', 's']);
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

    test('unknown or missing categories go to "بدون تصنيف"', () {
      final orphan = [
        _tx('x', TransactionType.pay, 10, _start, from: 'a1', cat: 'zzz'),
        _tx('y', TransactionType.pay, 30, _start, from: 'a1'),
      ];
      final r = calc.categoryBreakdown(orphan, _categories);
      expect(r.single.categoryId, AnalysisCalculator.uncategorizedId);
      expect(r.single.name, 'بدون تصنيف');
      expect(r.single.totalAmount, 40);
      expect(r.single.percentage, 100);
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
    test('uses the balance callback, sorted desc', () {
      const ledger = {'a1': -7699, 'a2': -2800};
      final asked = <String>[];
      final r = calc.accountBalances(_accounts, (id) {
        asked.add(id);
        return ledger[id]!;
      });
      expect(asked, unorderedEquals(['a1', 'a2']));
      expect(r.map((a) => a.accountId), ['a2', 'a1']);
      expect(r[0].balance, -2800);
      expect(r[1].balance, -7699);
      expect(r[0].name, 'Bank');
      expect(r[0].color, 2);
    });

    test('empty accounts yields empty list', () {
      expect(calc.accountBalances(const [], (_) => 0), isEmpty);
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

  group('account share of split payments', () {
    final splitPay = TransactionModel(
      id: 'sp',
      type: TransactionType.pay,
      amount: 1000,
      date: _start,
      createdAt: _created,
      categoryId: 'c1',
      fromSplits: const [
        TransactionSplit(accountId: 'a1', amount: 600),
        TransactionSplit(accountId: 'a2', amount: 400, expenseAmount: 4),
      ],
    );

    test('without an account the total includes every split fee', () {
      expect(calc.expenseOf(splitPay), 1004);
      expect(calc.totals([splitPay]), (0, 1004));
    });

    test('with an account only that share (and its fee) counts', () {
      expect(calc.totals([splitPay], accountId: 'a1'), (0, 600));
      expect(calc.totals([splitPay], accountId: 'a2'), (0, 404));
      final r = calc.categoryBreakdown(
        [splitPay],
        _categories,
        accountId: 'a2',
      );
      expect(r.single.totalAmount, 404);
    });

    test('per-account shares add up to the overall total', () {
      final a1 = calc.totals([splitPay], accountId: 'a1').$2;
      final a2 = calc.totals([splitPay], accountId: 'a2').$2;
      expect(a1 + a2, calc.totals([splitPay]).$2);
    });
  });

  group('trend buckets', () {
    List<TransactionModel> everyDay(DateTime from, int days) => [
      for (var i = 0; i < days; i++)
        _tx(
          'd$i',
          TransactionType.pay,
          100,
          DateTime(from.year, from.month, from.day + i, 12),
        ),
    ];

    test('up to 31 days: one point per day', () {
      final from = DateTime(2024, 3, 1);
      final to = DateTime(2024, 3, 31, 23, 59);
      final r = calc.trend(everyDay(from, 31), from, to);
      expect(r.length, 31);
      expect(r.every((d) => d.expense == 100), isTrue);
    });

    test('about two months: weekly points that keep every amount', () {
      final from = DateTime(2024, 3, 1);
      final to = DateTime(2024, 4, 29, 23, 59); // 60 days
      final list = everyDay(from, 60);
      final r = calc.trend(list, from, to);
      expect(r.length, 9); // ceil(60 / 7)
      expect(r.first.expense, 700);
      expect(r.fold<int>(0, (s, d) => s + d.expense), 6000);
    });

    test('a year: 12 monthly points that keep every amount', () {
      final from = DateTime(2024, 1, 1);
      final to = DateTime(2024, 12, 31, 23, 59);
      final list = everyDay(from, 366); // 2024 is a leap year
      final r = calc.trend(list, from, to);
      expect(r.length, 12);
      expect(r.map((d) => d.date.month), List.generate(12, (i) => i + 1));
      expect(r[1].expense, 2900); // 29 days in Feb 2024
      expect(r.fold<int>(0, (s, d) => s + d.expense), calc.totals(list).$2);
    });
  });

  group('dailyTrend across daylight-saving changes', () {
    // Egypt switches clocks late April and late October.
    for (final (from, to) in [
      (DateTime(2026, 4, 20), DateTime(2026, 5, 2, 23, 59)),
      (DateTime(2026, 10, 25), DateTime(2026, 11, 3, 23, 59)),
    ]) {
      test('${from.month}/${from.year}: every day once, in order', () {
        final r = calc.dailyTrend(const [], from, to);
        final days =
            DateTime.utc(
              to.year,
              to.month,
              to.day,
            ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
            1;
        expect(r.length, days);
        for (var i = 0; i < r.length; i++) {
          expect(r[i].date, DateTime(from.year, from.month, from.day + i));
        }
      });
    }
  });

  group('spendingStats day count', () {
    test('start time later than end time still counts whole days', () {
      final list = [_tx('p', TransactionType.pay, 700, DateTime(2024, 1, 2))];
      // 1 Jan 18:00 -> 7 Jan 09:00 is 7 calendar days.
      final (avg, _, _) = calc.spendingStats(
        list,
        DateTime(2024, 1, 1, 18),
        DateTime(2024, 1, 7, 9),
      );
      expect(avg, 100);
    });

    test('a range ending in the future only counts days up to today', () {
      final list = [_tx('p', TransactionType.pay, 1000, DateTime(2024, 1, 3))];
      final (avg, _, _) = calc.spendingStats(
        list,
        DateTime(2024, 1, 1),
        DateTime(2024, 1, 31, 23, 59),
        now: DateTime(2024, 1, 10, 15),
      );
      expect(avg, 100); // 1000 over 1..10 Jan
    });
  });
}
