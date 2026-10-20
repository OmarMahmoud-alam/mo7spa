// Pure evaluation of money-linked goals (avoid / limit / save).
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

// Tuesday 20 October 2026. Weeks start on Saturday:
//   Oct 3-9, Oct 10-16, Oct 17-23 (current).
final today = DateTime(2026, 10, 20, 10);

int _n = 0;
TransactionModel tx(
  int day, {
  int month = 10,
  int cents = 10000,
  String? cat = 'food',
  String? sub,
  TransactionType type = TransactionType.pay,
  int fee = 0,
  String? pool,
  List<TransactionSplit>? splits,
  int hour = 12,
  int minute = 0,
}) => TransactionModel(
  id: 't${_n++}',
  type: type,
  amount: cents,
  date: DateTime(2026, month, day, hour, minute),
  createdAt: DateTime(2026, month, day),
  categoryId: cat,
  subCategoryId: sub,
  expenseAmount: fee,
  poolId: pool,
  fromSplits: splits,
);

GoalModel avoid({
  int created = 14,
  GoalScheduleKind kind = GoalScheduleKind.daily,
  List<int> weekdays = const [],
  int times = 3,
  bool grace = true,
  int? end,
}) => GoalModel(
  id: 'a',
  title: 'ماصرفش',
  money: GoalMoneyKind.avoidSpending,
  categoryId: 'food',
  categoryName: 'أكل برة',
  kind: kind,
  weekdays: weekdays,
  timesPerWeek: times,
  grace: grace,
  createdAt: DateTime(2026, 10, created),
  endDate: end == null ? null : GoalStreak.keyOf(DateTime(2026, 10, end)),
);

GoalModel limit({
  int cents = 50000,
  int created = 3,
  int createdMonth = 10,
  GoalPeriod period = GoalPeriod.week,
  int? end,
}) => GoalModel(
  id: 'l',
  title: 'حد',
  money: GoalMoneyKind.spendLimit,
  categoryId: 'food',
  categoryName: 'أكل برة',
  amountCents: cents,
  period: period,
  createdAt: DateTime(2026, createdMonth, created),
  endDate: end == null ? null : GoalStreak.keyOf(DateTime(2026, 10, end)),
);

GoalModel save({
  int cents = 100000,
  int created = 3,
  int createdMonth = 10,
  GoalPeriod period = GoalPeriod.week,
  String? pool,
  int? end,
}) => GoalModel(
  id: 's',
  title: 'حوش',
  money: GoalMoneyKind.saveAmount,
  amountCents: cents,
  period: period,
  poolId: pool,
  createdAt: DateTime(2026, createdMonth, created),
  endDate: end == null ? null : GoalStreak.keyOf(DateTime(2026, 10, end)),
);

GoalAutoResult run(
  GoalModel g,
  List<TransactionModel> txs, {
  Set<String> subs = const {},
  DateTime? at,
}) => GoalMoneyEvaluator.evaluate(
  goal: g,
  transactions: txs,
  subCategoryIds: subs,
  today: at ?? today,
);

void main() {
  group('avoid spending', () {
    test('clean days count; today is pending and "so far" ok', () {
      final r = run(avoid(), const []);
      // Oct 14..19 clean, today not counted until it ends.
      expect(r.progress.current, 6);
      expect(r.progress.doneToday, isFalse);
      expect(r.progress.scheduledToday, isTrue);
      expect(
        r.progress.days[GoalStreak.keyOf(DateTime(2026, 10, 20))],
        GoalDayState.pending,
      );
      expect(r.status!.state, GoalAutoState.ok);
      expect(r.status!.text, 'لحد دلوقتي تمام ✅');
    });

    test('days before the goal existed never count', () {
      final r = run(avoid(created: 18), [tx(5)]);
      expect(r.progress.current, 2); // 18, 19
      expect(
        r.progress.stateOn(DateTime(2026, 10, 12)),
        GoalDayState.unscheduled,
      );
    });

    test('an expense in the category breaks that day (grace first)', () {
      final r = run(avoid(), [tx(16)]);
      // Oct 16 is the first miss of its week -> forgiven.
      expect(r.progress.stateOn(DateTime(2026, 10, 16)), GoalDayState.grace);
      expect(r.progress.current, 5);
    });

    test('without grace the streak resets and keeps the previous best', () {
      final r = run(avoid(grace: false), [tx(16)]);
      expect(r.progress.stateOn(DateTime(2026, 10, 16)), GoalDayState.missed);
      expect(r.progress.current, 3); // 17, 18, 19
      expect(r.progress.longest, 3);
      expect(r.progress.previousBest, 2); // 14, 15
    });

    test('other categories and non-spending types are ignored', () {
      final r = run(avoid(grace: false), [
        tx(16, cat: 'transport'),
        tx(17, type: TransactionType.giveLoan),
        tx(18, type: TransactionType.gain),
        tx(15, type: TransactionType.accountTransfer),
      ]);
      expect(r.progress.current, 6);
    });

    test('sub-categories of the category count', () {
      final txs = [tx(16, cat: 'other', sub: 'sub-1')];
      expect(run(avoid(grace: false), txs).progress.current, 6);
      final r = run(avoid(grace: false), txs, subs: {'sub-1'});
      expect(r.progress.current, 3);
    });

    test('fees and split payments count as spending (AnalysisCalculator)', () {
      // Zero amount but a fee still is spending.
      final fee = run(avoid(grace: false), [tx(16, cents: 0, fee: 500)]);
      expect(fee.progress.stateOn(DateTime(2026, 10, 16)), GoalDayState.missed);
      final split = run(avoid(grace: false), [
        tx(
          17,
          cents: 0,
          splits: const [
            TransactionSplit(accountId: 'a1', amount: 3000),
            TransactionSplit(accountId: 'a2', amount: 2000, expenseAmount: 100),
          ],
        ),
      ]);
      // amount 0 + split fee 100 = 100 > 0
      expect(
        split.progress.stateOn(DateTime(2026, 10, 17)),
        GoalDayState.missed,
      );
    });

    test('an expense today is "broken" but the streak waits for midnight', () {
      final r = run(avoid(), [tx(20)]);
      expect(r.status!.state, GoalAutoState.broken);
      expect(r.status!.text, 'اتكسرت النهارده');
      expect(
        r.progress.current,
        6,
      ); // yesterday's run is intact until the day ends
      // Tomorrow it is a missed (graced) day.
      final next = run(avoid(), [tx(20)], at: DateTime(2026, 10, 21, 8));
      expect(next.progress.stateOn(DateTime(2026, 10, 20)), GoalDayState.grace);
    });

    test('an expense late at night still belongs to its own day', () {
      final r = run(avoid(grace: false), [tx(16, hour: 23, minute: 59)]);
      expect(r.progress.stateOn(DateTime(2026, 10, 16)), GoalDayState.missed);
      expect(r.progress.stateOn(DateTime(2026, 10, 17)), GoalDayState.done);
    });

    test('specific weekdays: only those days matter', () {
      // Saturdays only: Oct 3, 10, 17. Expense on Sat Oct 10, none on Wed.
      final g = avoid(
        created: 3,
        kind: GoalScheduleKind.weekdays,
        weekdays: const [6],
        grace: false,
      );
      final r = run(g, [tx(10), tx(14)]);
      expect(r.progress.stateOn(DateTime(2026, 10, 3)), GoalDayState.done);
      expect(r.progress.stateOn(DateTime(2026, 10, 10)), GoalDayState.missed);
      expect(
        r.progress.stateOn(DateTime(2026, 10, 14)),
        GoalDayState.unscheduled,
      );
      expect(r.progress.stateOn(DateTime(2026, 10, 17)), GoalDayState.done);
      expect(r.progress.current, 1);
      expect(r.progress.longest, 1);
      // Tuesday is not a scheduled day -> nothing to say today.
      expect(r.status, isNull);
      expect(r.progress.scheduledToday, isFalse);
    });

    test('N times a week = N clean days; weeks are Saturday-started', () {
      final g = avoid(
        created: 3,
        kind: GoalScheduleKind.timesPerWeek,
        times: 5,
      );
      // Week Oct 10-16: 3 dirty days -> 4 clean < 5 -> missed.
      var r = run(g, [tx(11), tx(12), tx(13)]);
      expect(r.progress.metWeeks, 1); // Oct 3-9
      expect(r.progress.current, 0);
      expect(r.progress.previousBest, 1);
      // One dirty day -> 6 clean -> met.
      r = run(g, [tx(11)]);
      expect(r.progress.metWeeks, 2);
      expect(r.progress.current, 2);
      expect(r.progress.unit, GoalStreakUnit.week);
      // Current week: Oct 17, 18, 19 clean so far.
      expect(r.progress.weekDone, 3);
      expect(r.status!.state, GoalAutoState.ok);
      expect(r.status!.text, '3 من 5 أيام تمام ✅');
    });

    test('weekly avoid: impossible week is reported as broken', () {
      final g = avoid(
        created: 3,
        kind: GoalScheduleKind.timesPerWeek,
        times: 7,
      );
      final r = run(g, [tx(17)]);
      expect(r.status!.state, GoalAutoState.broken);
    });

    test('deadline: finished goals stop counting and have no status', () {
      final r = run(avoid(end: 18), [tx(19)]);
      expect(r.progress.finished, isTrue);
      expect(r.status, isNull);
      expect(r.progress.current, 5); // 14..18 (19 is after the deadline)
      expect(r.progress.stateOn(DateTime(2026, 10, 19)), GoalDayState.afterEnd);
    });

    test('deadline today: last day is pending, counted once it ends', () {
      final r = run(avoid(end: 20), const []);
      expect(r.progress.finished, isFalse);
      expect(r.progress.daysLeft, 0);
      expect(r.progress.current, 6);
      final after = run(avoid(end: 20), const [], at: DateTime(2026, 10, 21));
      expect(after.progress.finished, isTrue);
      expect(after.progress.current, 7);
    });
  });

  group('weekly / monthly spending limit', () {
    test('<= limit counts (boundary), above breaks, current week waits', () {
      final r = run(limit(), [
        tx(5, cents: 50000), // week Oct 3-9: exactly 500 -> met
        tx(12, cents: 30000),
        tx(15, cents: 20001), // week Oct 10-16: 500.01 -> missed
        tx(18, cents: 10000), // current week: 100 so far
      ]);
      expect(r.progress.metWeeks, 1);
      expect(r.progress.longest, 1);
      expect(r.progress.current, 0);
      expect(r.progress.previousBest, 1);
      expect(r.progress.unit, GoalStreakUnit.week);
      expect(r.value, 10000);
      expect(r.status!.state, GoalAutoState.ok);
      expect(
        r.status!.text,
        'لحد دلوقتي تمام ✅ • فاضلك ${GoalText.money(40000)}',
      );
    });

    test(
      'exceeding the limit this week is reported but does not break yet',
      () {
        final r = run(limit(), [tx(18, cents: 55000)]);
        expect(r.status!.state, GoalAutoState.broken);
        expect(r.status!.text, 'عديت الحد بـ ${GoalText.money(5000)}');
        // Two earlier weeks were fine and still count.
        expect(r.progress.current, 2);
      },
    );

    test('Saturday-start boundary: Friday night vs Saturday morning', () {
      final r = run(limit(cents: 10000), [
        tx(16, hour: 23, minute: 59, cents: 10000), // last minute of week 2
        tx(17, hour: 0, minute: 0, cents: 5000), // first minute of this week
      ]);
      expect(r.progress.metWeeks, 2); // both previous weeks <= 100
      expect(r.value, 5000);
    });

    test('includes sub-categories, fees and ignores other categories', () {
      final r = run(
        limit(cents: 10000, created: 17),
        [
          tx(18, cents: 6000, fee: 500),
          tx(19, cat: 'other', sub: 'sub-1', cents: 3000),
          tx(19, cat: 'transport', cents: 90000),
          tx(19, type: TransactionType.giveLoan, cents: 90000),
        ],
        subs: {'sub-1'},
      );
      expect(r.value, 9500);
      expect(r.status!.state, GoalAutoState.ok);
    });

    test('goal created mid-week: the partial first week still counts', () {
      final r = run(limit(created: 14), [tx(12, cents: 99999)]);
      // Oct 12 is before creation -> ignored; Oct 14-16 spent 0 -> met.
      expect(r.progress.metWeeks, 1);
      expect(r.progress.current, 1);
    });

    test('monthly limit: months are calendar months', () {
      final r = run(
        limit(
          period: GoalPeriod.month,
          cents: 100000,
          created: 15,
          createdMonth: 8,
        ),
        [
          tx(20, month: 8, cents: 90000), // Aug (partial) ok
          tx(30, month: 9, cents: 120000), // Sep over
          tx(2, cents: 20000), // Oct so far
        ],
      );
      expect(r.progress.unit, GoalStreakUnit.month);
      expect(r.progress.metWeeks, 1);
      expect(r.progress.current, 0);
      expect(r.progress.previousBest, 1);
      expect(r.value, 20000);
      expect(r.progress.daysLeftInWeek, 12); // Oct 20..31
    });

    test('deadline mid-period: truncated final period under limit counts', () {
      final r = run(limit(end: 22), [
        tx(21, cents: 10000),
      ], at: DateTime(2026, 10, 25));
      expect(r.progress.finished, isTrue);
      expect(r.status, isNull);
      expect(r.progress.metWeeks, 3);
      expect(r.progress.current, 3);
    });
  });

  group('saving', () {
    test('pool deposits count, other pools and withdrawals do not', () {
      final r = run(save(pool: 'p1'), [
        tx(
          5,
          cents: 60000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
        tx(
          8,
          cents: 40000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
        tx(
          12,
          cents: 99900,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
        tx(
          13,
          cents: 999999,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p2',
          cat: null,
        ),
        tx(
          14,
          cents: 999999,
          type: TransactionType.poolToAccountTransfer,
          pool: 'p1',
          cat: null,
        ),
        tx(
          18,
          cents: 30000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
      ]);
      expect(r.progress.metWeeks, 1); // Oct 3-9 = 1000 exactly
      expect(r.progress.current, 0); // Oct 10-16 = 999 -> broke it
      expect(r.progress.previousBest, 1);
      expect(r.value, 30000);
      expect(r.status!.state, GoalAutoState.remaining);
      expect(r.status!.text, 'فاضلك ${GoalText.money(70000)}');
    });

    test('reaching the target mid-week counts at once', () {
      final r = run(save(pool: 'p1', created: 17), [
        tx(
          18,
          cents: 100000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
      ]);
      expect(r.progress.current, 1);
      expect(r.progress.weekMet, isTrue);
      expect(r.status!.state, GoalAutoState.met);
    });

    test('without a pool: net = income - expenses (fees included)', () {
      final r = run(save(cents: 200000, created: 17), [
        tx(17, cents: 500000, type: TransactionType.gain, cat: null),
        tx(18, cents: 250000, fee: 5000),
        tx(19, cents: 100000, type: TransactionType.giveLoan, cat: null),
      ]);
      // 5000 - (2500 + 50) = 2450 >= 2000
      expect(r.value, 245000);
      expect(r.status!.state, GoalAutoState.met);
      final low = run(save(cents: 300000, created: 17), [
        tx(17, cents: 500000, type: TransactionType.gain, cat: null),
        tx(18, cents: 250000, fee: 5000),
      ]);
      expect(low.status!.state, GoalAutoState.remaining);
      expect(low.status!.text, 'فاضلك ${GoalText.money(55000)}');
    });

    test('monthly saving with pool vs net over month boundaries', () {
      final txs = [
        tx(
          30,
          month: 9,
          cents: 150000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
        tx(
          1,
          cents: 20000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
        tx(30, month: 9, cents: 400000, type: TransactionType.gain, cat: null),
        tx(29, month: 9, cents: 100000),
      ];
      final viaPool = run(
        save(
          period: GoalPeriod.month,
          cents: 100000,
          created: 1,
          createdMonth: 9,
          pool: 'p1',
        ),
        txs,
      );
      expect(viaPool.progress.metWeeks, 1); // Sep = 1500
      expect(viaPool.progress.current, 1);
      expect(viaPool.value, 20000); // Oct so far
      expect(viaPool.status!.state, GoalAutoState.remaining);
      final viaNet = run(
        save(
          period: GoalPeriod.month,
          cents: 100000,
          created: 1,
          createdMonth: 9,
        ),
        txs,
      );
      // Sep net = 4000 - 1000 = 3000 ok; Oct net = -100 (only the pool deposit is
      // a transfer and not counted).
      expect(viaNet.progress.metWeeks, 1);
      expect(viaNet.value, 0);
    });

    test(
      'goal created mid-period: an unmet partial first period is forgiven',
      () {
        final r = run(save(created: 14, pool: 'p1'), const []);
        // Week Oct 10-16 is partial and ended unmet -> neither counts nor breaks.
        expect(r.progress.hasHistory, isFalse);
        expect(r.progress.previousBest, 0);
        expect(r.status!.state, GoalAutoState.remaining);
      },
    );

    test('a full unmet period breaks the streak', () {
      final r = run(save(created: 3, pool: 'p1'), [
        tx(
          5,
          cents: 100000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
      ]);
      expect(r.progress.metWeeks, 1);
      expect(r.progress.current, 0);
      expect(r.progress.previousBest, 1);
    });

    test('deadline mid-week: the cut-short last week is never a failure', () {
      final r = run(save(created: 3, pool: 'p1', end: 22), [
        tx(
          5,
          cents: 100000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
        tx(
          12,
          cents: 100000,
          type: TransactionType.accountToPoolTransfer,
          pool: 'p1',
          cat: null,
        ),
      ], at: DateTime(2026, 10, 25));
      expect(r.progress.finished, isTrue);
      expect(r.status, isNull);
      expect(r.progress.current, 2);
      expect(r.progress.metWeeks, 2);
    });

    test('while the deadline is ahead the current week shows what is left', () {
      final r = run(save(created: 3, pool: 'p1', end: 22), const []);
      expect(r.progress.finished, isFalse);
      expect(r.progress.daysLeft, 2);
      expect(r.status!.state, GoalAutoState.remaining);
      expect(r.progress.daysLeftInWeek, 3); // Oct 20..22
    });
  });

  group('copy', () {
    test('money formatting', () {
      expect(GoalText.money(20000), '200 ج.م');
      expect(GoalText.money(125000), '1,250 ج.م');
      expect(GoalText.money(9950), '99.50 ج.م');
      expect(GoalText.months(1), 'شهر');
      expect(GoalText.months(2), 'شهرين');
      expect(GoalText.months(6), '6 شهور');
    });

    test('generated titles', () {
      expect(GoalText.moneyTitle(avoid()), 'ماصرفش على أكل برة');
      expect(
        GoalText.moneyTitle(limit()),
        'أصرف أقل من ${GoalText.money(50000)} على أكل برة في الأسبوع',
      );
      expect(
        GoalText.moneyTitle(save(period: GoalPeriod.month)),
        'أحوش ${GoalText.money(100000)} في الشهر',
      );
    });

    test('month streaks celebrate 1, 3, 6, 12', () {
      final g = save(period: GoalPeriod.month);
      for (final m in GoalCelebration.monthMilestones) {
        final c = GoalCelebration.detectCount(g, m - 1, 0, m);
        expect(c, isNotNull, reason: 'month $m');
        expect(c!.unit, GoalStreakUnit.month);
        expect(c.title, contains('ورا بعض'));
      }
      expect(GoalCelebration.detectCount(g, 1, 0, 2), isNull);
      expect(GoalCelebration.monthMilestones, [1, 3, 6, 12]);
    });
  });
}
