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

class AgendaDay {
  final List<AgendaGoal> goals;
  final List<AgendaReminder> reminders;
  const AgendaDay(this.goals, this.reminders);

  static const empty = AgendaDay([], []);

  bool get isEmpty => goals.isEmpty && reminders.isEmpty;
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
  }) {
    final start = ReminderSchedule.dateOnly(from);
    final end = ReminderSchedule.dateOnly(to);
    final goalsByDay = <String, List<AgendaGoal>>{};
    final remByDay = <String, List<AgendaReminder>>{};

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

    return {
      for (final k in {...goalsByDay.keys, ...remByDay.keys})
        k: AgendaDay(goalsByDay[k] ?? const [], remByDay[k] ?? const []),
    };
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
