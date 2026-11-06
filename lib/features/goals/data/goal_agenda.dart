import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';

/// A goal on one calendar day.
class AgendaGoal {
  final GoalModel goal;
  final GoalDayState state;
  const AgendaGoal(this.goal, this.state);

  bool get done => state == GoalDayState.done;
}

/// One occurrence of a reminder on a calendar day.
class AgendaReminder {
  final ReminderModel reminder;
  final DateTime date;

  /// Recorded as done that day (from the reminder's history).
  final bool done;
  const AgendaReminder(this.reminder, this.date, {this.done = false});
}

/// A gameya month on its day: my payment, or receiving on my turn.
class AgendaMoney {
  final GameyaModel gameya;
  final DateTime date;

  /// 1-based month of the gameya.
  final int month;
  final int amount; // cents
  final bool income;
  final bool done;

  const AgendaMoney({
    required this.gameya,
    required this.date,
    required this.month,
    required this.amount,
    this.income = false,
    this.done = false,
  });
}

/// Gameya state the calendar needs: months paid, and whether my turn's
/// amount was received.
typedef GameyaStatus = ({GameyaModel gameya, int paid, bool received});

class AgendaDay {
  final List<AgendaGoal> goals;
  final List<AgendaReminder> reminders;
  final List<AgendaMoney> money;
  const AgendaDay(this.goals, this.reminders, [this.money = const []]);

  static const empty = AgendaDay([], []);

  bool get isEmpty => goals.isEmpty && reminders.isEmpty && money.isEmpty;

  /// Money to pay that day (bills with an amount and gameya payments), split
  /// into what is already paid and what is left.
  ({int paid, int due}) get toPay {
    var paid = 0, due = 0;
    for (final r in reminders) {
      final a = r.reminder.amount;
      if (r.reminder.kind != ReminderKind.bill || a == null) continue;
      r.done ? paid += a : due += a;
    }
    for (final m in money) {
      if (m.income) continue;
      m.done ? paid += m.amount : due += m.amount;
    }
    return (paid: paid, due: due);
  }
}

/// Pure date logic behind the goals calendar: which goals and which
/// reminders fall on each day. Daily reminders are left out (they would sit
/// on every single day).
class GoalAgenda {
  GoalAgenda._();

  /// Goal states and reminder occurrences for every day in [from]..[to]
  /// (inclusive), keyed by [GoalStreak.keyOf]. Days with nothing are absent.
  static Map<String, AgendaDay> build({
    required Iterable<(GoalModel, GoalProgress)> goals,
    required Iterable<ReminderModel> reminders,
    required DateTime from,
    required DateTime to,
    Iterable<GameyaStatus> gameyas = const [],
  }) {
    final start = ReminderSchedule.dateOnly(from);
    final end = ReminderSchedule.dateOnly(to);
    final goalsByDay = <String, List<AgendaGoal>>{};
    final remByDay = <String, List<AgendaReminder>>{};
    final moneyByDay = <String, List<AgendaMoney>>{};

    for (final (g, p) in goals) {
      if (g.archived) continue;
      for (
        var d = start;
        !d.isAfter(end);
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        final s = stateOf(g, p, d);
        if (s != null) {
          (goalsByDay[GoalStreak.keyOf(d)] ??= []).add(AgendaGoal(g, s));
        }
      }
    }

    for (final r in reminders) {
      for (final o in occurrences(r, start, end)) {
        (remByDay[GoalStreak.keyOf(o.date)] ??= []).add(o);
      }
    }

    for (final g in gameyas) {
      for (final m in gameyaMonths(g, start, end)) {
        (moneyByDay[GoalStreak.keyOf(m.date)] ??= []).add(m);
      }
    }

    return {
      for (final k in {
        ...goalsByDay.keys,
        ...remByDay.keys,
        ...moneyByDay.keys,
      })
        k: AgendaDay(
          goalsByDay[k] ?? const [],
          remByDay[k] ?? const [],
          moneyByDay[k] ?? const [],
        ),
    };
  }

  /// Month [i] (0-based) of a gameya falls on its start day, clamped to the
  /// month's last day.
  static DateTime gameyaDate(GameyaModel g, int i) {
    final m = DateTime(g.startDate.year, g.startDate.month + i);
    final last = DateTime(m.year, m.month + 1, 0).day;
    return DateTime(
      m.year,
      m.month,
      g.startDate.day > last ? last : g.startDate.day,
    );
  }

  /// Payments (and the receiving month) of an active gameya in the range.
  static List<AgendaMoney> gameyaMonths(
    GameyaStatus s,
    DateTime from,
    DateTime to,
  ) {
    final g = s.gameya;
    if (!g.isActive || g.durationMonths <= 0) return const [];
    final out = <AgendaMoney>[];
    for (var i = 0; i < g.durationMonths; i++) {
      final d = gameyaDate(g, i);
      if (d.isAfter(to)) break;
      if (d.isBefore(from)) continue;
      out.add(
        AgendaMoney(
          gameya: g,
          date: d,
          month: i + 1,
          amount: g.monthlyPayment,
          done: i < s.paid,
        ),
      );
      if (g.myTurn == i + 1) {
        out.add(
          AgendaMoney(
            gameya: g,
            date: d,
            month: i + 1,
            amount: g.receivedAmount ?? g.totalAmount,
            income: true,
            done: s.received,
          ),
        );
      }
    }
    return out;
  }

  /// How [g] stands on [day]; null when the goal doesn't ask for that day.
  static GoalDayState? stateOf(GoalModel g, GoalProgress p, DateTime day) {
    final created = ReminderSchedule.dateOnly(g.createdAt);
    if (day.isBefore(created) && !g.isDone(day)) return null;
    final s = p.stateOn(day);
    switch (s) {
      case GoalDayState.unscheduled:
      case GoalDayState.afterEnd:
        return null;
      case GoalDayState.future:
        if (g.endDate != null &&
            GoalStreak.keyOf(day).compareTo(g.endDate!) > 0) {
          return null;
        }
        if (g.isPeriodMoney) return null;
        if (g.kind == GoalScheduleKind.weekdays &&
            g.weekdays.isNotEmpty &&
            !g.weekdays.contains(day.weekday)) {
          return null;
        }
        return s;
      default:
        return s;
    }
  }

  /// Occurrences of [r] between [from] and [to]: past ones it was marked done
  /// on, then the upcoming due date and its repeats. Daily reminders: none.
  static List<AgendaReminder> occurrences(
    ReminderModel r,
    DateTime from,
    DateTime to,
  ) {
    if (r.repeat == ReminderRepeat.daily) return const [];
    bool inRange(DateTime d) => !d.isBefore(from) && !d.isAfter(to);
    final out = <AgendaReminder>[];
    final doneKeys = <String>{};

    for (final h in r.doneHistory) {
      // A one-off belongs to its own date even if it was ticked later.
      final d = ReminderSchedule.dateOnly(
        r.repeat == ReminderRepeat.once ? r.dueDate : h,
      );
      if (inRange(d) && doneKeys.add(GoalStreak.keyOf(d))) {
        out.add(AgendaReminder(r, d, done: true));
      }
    }
    if (!r.isActive) return out;

    void add(DateTime d) {
      if (inRange(d) && !doneKeys.contains(GoalStreak.keyOf(d))) {
        out.add(AgendaReminder(r, d));
      }
    }

    add(ReminderSchedule.dateOnly(r.effectiveDate));
    var d = ReminderSchedule.dateOnly(r.dueDate);
    while (true) {
      final next = ReminderSchedule.nextOccurrence(
        d,
        r.repeat,
        anchorDay: r.anchorDay,
      );
      if (next == null || next.isAfter(to)) break;
      d = next;
      add(d);
    }
    return out;
  }
}
