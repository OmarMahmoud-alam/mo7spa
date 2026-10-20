/// Pure evaluation of goals linked to money (no Flutter, no I/O).
///
/// The numbers come from [AnalysisCalculator] (`isExpenseType` / `expenseOf` /
/// `totals` / `applyFilters`) so a goal always agrees with the analysis
/// screens: fees and split payments are included, loans are not spending.
///
/// Principle shared with manual goals: the current day / period never breaks
/// the streak until it ends. Days before the goal's creation never count.
library;

import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

/// How the status chip of an auto goal is coloured.
enum GoalAutoState {
  /// Fine so far, still in progress ("لحد دلوقتي تمام ✅").
  ok,

  /// Still to go ("فاضلك 200 ج.م").
  remaining,

  /// The target of the current period is reached.
  met,

  /// Broken (by an expense, or the limit was exceeded).
  broken,
}

class GoalAutoStatus {
  final GoalAutoState state;
  final String text;

  const GoalAutoStatus(this.state, this.text);

  @override
  String toString() => '${state.name}: $text';
}

class GoalAutoResult {
  final GoalProgress progress;

  /// Null when nothing is asked today (not a scheduled day, or finished).
  final GoalAutoStatus? status;

  /// Spent (avoid / limit) or saved (saving) so far in the current day or
  /// period, in cents.
  final int value;

  /// Limit or saving target of the current period (0 for avoid goals).
  final int target;

  const GoalAutoResult(this.progress, this.status, this.value, this.target);
}

class GoalMoneyEvaluator {
  GoalMoneyEvaluator._();

  static const _calc = AnalysisCalculator();

  /// Evaluates [goal] (which must be a money goal) at [today].
  /// [subCategoryIds] are the sub-categories of the goal's category.
  static GoalAutoResult evaluate({
    required GoalModel goal,
    required List<TransactionModel> transactions,
    Set<String> subCategoryIds = const {},
    required DateTime today,
  }) {
    switch (goal.money) {
      case GoalMoneyKind.avoidSpending:
        return _avoid(goal, transactions, subCategoryIds, today);
      case GoalMoneyKind.spendLimit:
      case GoalMoneyKind.saveAmount:
        return _period(goal, transactions, subCategoryIds, today);
      case GoalMoneyKind.none:
        final p = goal.progress(today);
        return GoalAutoResult(p, null, 0, 0);
    }
  }

  static bool _inCategory(GoalModel g, Set<String> subIds, TransactionModel t) {
    final id = g.categoryId;
    if (id == null) return true;
    if (t.categoryId == id) return true;
    final sub = t.subCategoryId;
    return sub != null && subIds.contains(sub);
  }

  // --- Avoid spending ---------------------------------------------------------

  static GoalAutoResult _avoid(
    GoalModel g,
    List<TransactionModel> txs,
    Set<String> subIds,
    DateTime today,
  ) {
    final todayN = GoalStreak.numOf(today);
    final createdN = GoalStreak.numOf(g.createdAt);
    final endN = g.endDate == null ? null : GoalStreak.numOfKey(g.endDate!);
    final lastN = endN != null && endN < todayN ? endN : todayN;

    final spent = <int, int>{};
    for (final t in txs) {
      if (!_calc.isExpenseType(t.type) || !_inCategory(g, subIds, t)) continue;
      final a = _calc.expenseOf(t);
      if (a <= 0) continue;
      final n = GoalStreak.numOf(t.date);
      spent[n] = (spent[n] ?? 0) + a;
    }

    final weekdays = g.weekdays.toSet();
    final onlySome = g.kind == GoalScheduleKind.weekdays && weekdays.isNotEmpty;
    // Today is still in progress: it counts only once it has ended.
    final clean = <String>{};
    for (var n = createdN; n <= lastN; n++) {
      if (n == todayN) continue;
      if (onlySome && !weekdays.contains(GoalStreak.weekdayOfNum(n))) continue;
      if ((spent[n] ?? 0) == 0) clean.add(GoalStreak.keyOfNum(n));
    }

    final p = GoalStreak.analyze(
      done: clean,
      kind: g.kind,
      weekdays: weekdays,
      timesPerWeek: g.timesPerWeek,
      grace: g.grace,
      createdAt: g.createdAt,
      today: today,
      endKey: g.endDate,
    );
    final spentToday = spent[todayN] ?? 0;
    if (p.finished) return GoalAutoResult(p, null, spentToday, 0);

    GoalAutoStatus? status;
    if (g.weekly) {
      final potential =
          p.weekDone + p.daysLeftInWeek - (spentToday > 0 ? 1 : 0);
      if (p.weekMet) {
        status = const GoalAutoStatus(GoalAutoState.met, 'خلصت الأسبوع ✅');
      } else if (potential < p.weekTarget) {
        status = const GoalAutoStatus(
          GoalAutoState.broken,
          'الأسبوع ده مش هيكمل',
        );
      } else {
        status = GoalAutoStatus(
          GoalAutoState.ok,
          '${p.weekDone} من ${p.weekTarget} أيام تمام ✅',
        );
      }
    } else if (p.scheduledToday) {
      status = spentToday > 0
          ? const GoalAutoStatus(GoalAutoState.broken, 'اتكسرت النهارده')
          : const GoalAutoStatus(GoalAutoState.ok, 'لحد دلوقتي تمام ✅');
    }
    return GoalAutoResult(p, status, spentToday, 0);
  }

  // --- Weekly / monthly limit and saving -------------------------------------

  /// First and last day number of the period containing day [n].
  static (int, int) periodBounds(GoalPeriod period, int n) {
    if (period == GoalPeriod.week) {
      final s = GoalStreak.weekStart(GoalStreak.weekOf(n));
      return (s, s + 6);
    }
    final d = DateTime.utc(1970).add(Duration(days: n));
    return (
      GoalStreak.numOf(DateTime(d.year, d.month, 1)),
      GoalStreak.numOf(DateTime(d.year, d.month + 1, 1)) - 1,
    );
  }

  static DateTime _startOf(int n) =>
      GoalStreak.parseKey(GoalStreak.keyOfNum(n))!;

  static DateTime _endOf(int n) {
    final d = _startOf(n);
    return DateTime(
      d.year,
      d.month,
      d.day + 1,
    ).subtract(const Duration(milliseconds: 1));
  }

  /// Spent (limit goals) or saved (saving goals) between day numbers
  /// [from]..[to], inclusive.
  static int _valueBetween(
    GoalModel g,
    List<TransactionModel> txs,
    Set<String> subIds,
    int from,
    int to,
  ) {
    if (from > to) return 0;
    final slice = _calc.applyFilters(
      txs,
      startDate: _startOf(from),
      endDate: _endOf(to),
    );
    if (g.money == GoalMoneyKind.spendLimit) {
      final mine = slice.where((t) => _inCategory(g, subIds, t)).toList();
      return _calc.totals(mine).$2;
    }
    final pool = g.poolId;
    if (pool != null) {
      var sum = 0;
      for (final t in slice) {
        if (t.type == TransactionType.accountToPoolTransfer &&
            t.poolId == pool) {
          sum += t.amount;
        }
      }
      return sum;
    }
    final (income, expense) = _calc.totals(slice);
    return income - expense;
  }

  static GoalAutoResult _period(
    GoalModel g,
    List<TransactionModel> txs,
    Set<String> subIds,
    DateTime today,
  ) {
    final isLimit = g.money == GoalMoneyKind.spendLimit;
    final target = g.amountCents;
    final todayN = GoalStreak.numOf(today);
    final createdN = GoalStreak.numOf(g.createdAt);
    final endN = g.endDate == null ? null : GoalStreak.numOfKey(g.endDate!);
    final finished = endN != null && todayN > endN;
    final lastN = endN != null && endN < todayN ? endN : todayN;
    final unit = g.unit;
    final todayKey = GoalStreak.keyOf(today);
    final daysLeft = endN == null || finished ? null : endN - todayN;

    final days = <String, GoalDayState>{};
    var run = 0, longest = 0, endedBest = 0, met = 0, decided = 0;
    var curValue = 0;
    var curDaysLeft = 0;

    if (createdN <= lastN) {
      var n = createdN;
      while (n <= lastN) {
        final (ps, pe) = periodBounds(g.period, n);
        final from = ps > createdN ? ps : createdN;
        final endsAt = endN != null && endN < pe ? endN : pe;
        final to = endsAt < lastN ? endsAt : lastN;
        final value = _valueBetween(g, txs, subIds, from, to);
        final ended = endsAt < todayN;
        final firstPartial = ps < createdN;
        final truncated = endN != null && endN < pe;

        // outcome: 1 = counts, -1 = breaks, 0 = undecided
        int outcome;
        if (isLimit) {
          if (value <= target) {
            outcome = ended ? 1 : 0;
          } else {
            outcome = ended ? -1 : 0;
          }
        } else if (value >= target) {
          outcome = 1;
        } else if (ended) {
          outcome = (firstPartial || truncated) ? 0 : -1;
        } else {
          outcome = 0;
        }

        if (outcome == 1) {
          run++;
          met++;
          decided++;
          if (run > longest) longest = run;
        } else if (outcome == -1) {
          decided++;
          if (run > endedBest) endedBest = run;
          run = 0;
        }

        for (var d = from; d <= to; d++) {
          days[GoalStreak.keyOfNum(d)] = outcome == 1
              ? GoalDayState.done
              : outcome == -1
              ? GoalDayState.missed
              : d == todayN
              ? GoalDayState.pending
              : GoalDayState.open;
        }

        if (!ended && ps <= todayN && todayN <= pe) {
          curValue = value;
          curDaysLeft = endsAt - todayN + 1;
        }
        n = pe + 1;
      }
    }

    final bool satisfiedNow = isLimit ? curValue <= target : curValue >= target;
    final progress = GoalProgress(
      current: run,
      longest: longest,
      previousBest: endedBest,
      days: days,
      todayKey: todayKey,
      weekly: false,
      scheduledToday: !finished,
      doneToday: !finished && satisfiedNow,
      weekDone: 0,
      weekTarget: 0,
      daysLeftInWeek: curDaysLeft,
      weekMet: !finished && !isLimit && satisfiedNow,
      doneCount: met,
      scheduledCount: decided,
      metWeeks: met,
      daysLeft: daysLeft,
      finished: finished,
      hasHistory: decided > 0,
      endKey: g.endDate,
      unit: unit,
    );
    if (finished) return GoalAutoResult(progress, null, curValue, target);

    GoalAutoStatus status;
    if (isLimit) {
      status = curValue > target
          ? GoalAutoStatus(
              GoalAutoState.broken,
              'عديت الحد بـ ${GoalText.money(curValue - target)}',
            )
          : GoalAutoStatus(
              GoalAutoState.ok,
              'لحد دلوقتي تمام ✅ • فاضلك ${GoalText.money(target - curValue)}',
            );
    } else {
      status = curValue >= target
          ? const GoalAutoStatus(GoalAutoState.met, 'حوّشت المطلوب ✅')
          : GoalAutoStatus(
              GoalAutoState.remaining,
              'فاضلك ${GoalText.money(target - curValue)}',
            );
    }
    return GoalAutoResult(progress, status, curValue, target);
  }
}
