import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';

ReminderModel _r({
  ReminderKind kind = ReminderKind.bill,
  ReminderRepeat repeat = ReminderRepeat.monthly,
  required DateTime due,
  int? anchorDay,
}) => ReminderModel(
  id: '1',
  title: 'فاتورة الكهربا',
  kind: kind,
  repeat: repeat,
  dueDate: due,
  anchorDay: anchorDay ?? due.day,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  group('nextOccurrence', () {
    test('daily adds 1 day across month end', () {
      expect(
        ReminderSchedule.nextOccurrence(
          DateTime(2026, 10, 31),
          ReminderRepeat.daily,
        ),
        DateTime(2026, 11, 1),
      );
    });

    test('daily markDone skips missed days to tomorrow', () {
      final r = ReminderSchedule.markDone(
        _r(repeat: ReminderRepeat.daily, due: DateTime(2026, 10, 9)),
        DateTime(2026, 10, 12, 15),
      );
      expect(r.dueDate, DateTime(2026, 10, 13));
    });

    test('weekly adds 7 days', () {
      expect(
        ReminderSchedule.nextOccurrence(
          DateTime(2026, 10, 28),
          ReminderRepeat.weekly,
        ),
        DateTime(2026, 11, 4),
      );
    });

    test('monthly clamps to month end and returns to anchor', () {
      final feb = ReminderSchedule.nextOccurrence(
        DateTime(2026, 1, 31),
        ReminderRepeat.monthly,
        anchorDay: 31,
      )!;
      expect(feb, DateTime(2026, 2, 28));
      final mar = ReminderSchedule.nextOccurrence(
        feb,
        ReminderRepeat.monthly,
        anchorDay: 31,
      );
      expect(mar, DateTime(2026, 3, 31));
    });

    test('monthly rolls over the year', () {
      expect(
        ReminderSchedule.nextOccurrence(
          DateTime(2026, 12, 5),
          ReminderRepeat.monthly,
        ),
        DateTime(2027, 1, 5),
      );
    });

    test('yearly keeps Feb 29 anchor', () {
      final y2025 = ReminderSchedule.nextOccurrence(
        DateTime(2024, 2, 29),
        ReminderRepeat.yearly,
        anchorDay: 29,
      )!;
      expect(y2025, DateTime(2025, 2, 28));
      expect(
        ReminderSchedule.nextOccurrence(
          DateTime(2027, 2, 28),
          ReminderRepeat.yearly,
          anchorDay: 29,
        ),
        DateTime(2028, 2, 29),
      );
    });

    test('once has no next', () {
      expect(
        ReminderSchedule.nextOccurrence(
          DateTime(2026, 1, 1),
          ReminderRepeat.once,
        ),
        isNull,
      );
    });
  });

  group('markDone', () {
    final now = DateTime(2026, 10, 12, 15);

    test('records date and moves a monthly bill one month', () {
      final done = ReminderSchedule.markDone(
        _r(due: DateTime(2026, 10, 10)),
        now,
      );
      expect(done.lastDoneAt, now);
      expect(done.dueDate, DateTime(2026, 11, 10));
      expect(done.isActive, isTrue);
    });

    test('clears an active snooze', () {
      final snoozed = ReminderSchedule.snooze(
        _r(due: DateTime(2026, 10, 12)),
        now,
        2,
      );
      expect(snoozed.snoozedUntil, isNotNull);
      expect(ReminderSchedule.markDone(snoozed, now).snoozedUntil, isNull);
    });

    test('one-off reminder becomes inactive', () {
      final done = ReminderSchedule.markDone(
        _r(repeat: ReminderRepeat.once, due: DateTime(2026, 10, 12)),
        now,
      );
      expect(done.isActive, isFalse);
      expect(ReminderSchedule.status(done, now), ReminderStatus.inactive);
    });

    test('old birthday jumps to the next upcoming date', () {
      final done = ReminderSchedule.markDone(
        _r(
          kind: ReminderKind.birthday,
          repeat: ReminderRepeat.yearly,
          due: DateTime(2023, 5, 3),
        ),
        now,
      );
      expect(done.dueDate, DateTime(2027, 5, 3));
    });
  });

  group('snooze and status', () {
    final now = DateTime(2026, 10, 12, 8);

    test('snooze for two days moves effective date', () {
      final s = ReminderSchedule.snooze(_r(due: DateTime(2026, 10, 1)), now, 2);
      expect(s.effectiveDate, DateTime(2026, 10, 14));
      expect(ReminderSchedule.status(s, now), ReminderStatus.thisWeek);
    });

    test('status buckets', () {
      expect(
        ReminderSchedule.status(_r(due: DateTime(2026, 10, 11)), now),
        ReminderStatus.overdue,
      );
      expect(
        ReminderSchedule.status(_r(due: DateTime(2026, 10, 12)), now),
        ReminderStatus.today,
      );
      expect(
        ReminderSchedule.status(_r(due: DateTime(2026, 11, 30)), now),
        ReminderStatus.later,
      );
    });

    test('notifyAt uses reminder time on the effective date', () {
      final r = _r(due: DateTime(2026, 10, 20)).copyWith(notifyMinutes: 615);
      expect(ReminderSchedule.notifyAt(r), DateTime(2026, 10, 20, 10, 15));
    });
  });

  test('json round trip', () {
    final r = ReminderSchedule.markDone(
      _r(due: DateTime(2026, 10, 10)).copyWith(personId: 'mom', amount: 25000),
      DateTime(2026, 10, 12),
    );
    expect(ReminderModel.fromJson(r.toJson()), r);
  });
}
