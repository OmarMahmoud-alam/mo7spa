import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';

/// Where a reminder sits relative to today.
enum ReminderStatus { overdue, today, thisWeek, later, inactive }

/// Pure date logic for reminders (no I/O), so it is easy to test.
class ReminderSchedule {
  ReminderSchedule._();

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// [year]/[month] on [day], clamped to the month's last day.
  static DateTime _onDay(int year, int month, int day) {
    final normalized = DateTime(year, month); // handles month overflow
    final last = _daysInMonth(normalized.year, normalized.month);
    return DateTime(normalized.year, normalized.month, day > last ? last : day);
  }

  /// The occurrence after [from] for [repeat]. Null for one-off reminders.
  static DateTime? nextOccurrence(
    DateTime from,
    ReminderRepeat repeat, {
    int? anchorDay,
  }) {
    final d = dateOnly(from);
    switch (repeat) {
      case ReminderRepeat.once:
        return null;
      case ReminderRepeat.daily:
        return DateTime(d.year, d.month, d.day + 1);
      case ReminderRepeat.weekly:
        return DateTime(d.year, d.month, d.day + 7);
      case ReminderRepeat.monthly:
        return _onDay(d.year, d.month + 1, anchorDay ?? d.day);
      case ReminderRepeat.yearly:
        // Anchor keeps Feb 29 birthdays on the 29th in leap years.
        return _onDay(d.year + 1, d.month, anchorDay ?? d.day);
    }
  }

  static ReminderStatus status(ReminderModel r, DateTime now) {
    if (!r.isActive) return ReminderStatus.inactive;
    final days = daysUntil(r, now);
    if (days < 0) return ReminderStatus.overdue;
    if (days == 0) return ReminderStatus.today;
    if (days <= 7) return ReminderStatus.thisWeek;
    return ReminderStatus.later;
  }

  /// Whole days from today to the reminder's effective date (negative = late).
  static int daysUntil(ReminderModel r, DateTime now) {
    return dateOnly(r.effectiveDate).difference(dateOnly(now)).inDays;
  }

  /// Records that it was done/paid [now] and moves to the next due date.
  ///
  /// Bills and general reminders advance one period (paying once covers one
  /// period). Birthdays and daily reminders jump to the next upcoming date. One-off reminders
  /// become inactive.
  static ReminderModel markDone(ReminderModel r, DateTime now) {
    final history = [...r.doneHistory, now];
    final next = nextOccurrence(r.dueDate, r.repeat, anchorDay: r.anchorDay);
    if (next == null) {
      return r.copyWith(
        doneHistory: history,
        isActive: false,
        clearSnooze: true,
      );
    }
    var due = next;
    if (r.kind == ReminderKind.birthday) {
      final today = dateOnly(now);
      while (due.isBefore(today)) {
        due = nextOccurrence(due, r.repeat, anchorDay: r.anchorDay)!;
      }
    } else if (r.repeat == ReminderRepeat.daily) {
      // Missed days don't pile up: done today means next is tomorrow.
      final today = dateOnly(now);
      while (!due.isAfter(today)) {
        due = nextOccurrence(due, r.repeat)!;
      }
    }
    return r.copyWith(doneHistory: history, dueDate: due, clearSnooze: true);
  }

  /// Hides the reminder until [until] (date part).
  static ReminderModel snoozeUntil(ReminderModel r, DateTime until) {
    return r.copyWith(snoozedUntil: dateOnly(until));
  }

  /// Snooze presets: tomorrow, in two days, in a week.
  static ReminderModel snooze(ReminderModel r, DateTime now, int days) {
    final today = dateOnly(now);
    return snoozeUntil(r, DateTime(today.year, today.month, today.day + days));
  }

  /// Moment the notification for [r] should fire (null if inactive or a
  /// silent task).
  static DateTime? notifyAt(ReminderModel r) {
    if (!r.isActive || !r.notify) return null;
    final d = dateOnly(r.effectiveDate);
    return DateTime(
      d.year,
      d.month,
      d.day,
      r.notifyMinutes ~/ 60,
      r.notifyMinutes % 60,
    );
  }

  /// Active reminders ordered by effective date.
  static List<ReminderModel> sorted(Iterable<ReminderModel> items) {
    final list = items.toList()
      ..sort((a, b) {
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return a.effectiveDate.compareTo(b.effectiveDate);
      });
    return list;
  }
}
