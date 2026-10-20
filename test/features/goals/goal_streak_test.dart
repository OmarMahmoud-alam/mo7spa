// Pure streak logic. Calendar used below (October 2026, weeks start Saturday):
//   Sat 3  - Fri 9   |  Sat 10 - Fri 16  |  Sat 17 - Fri 23 (today = Tue 20)
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';

DateTime d(int day, [int month = 10]) => DateTime(2026, month, day);
Set<String> keys(Iterable<int> days) => {
  for (final x in days) GoalStreak.keyOf(d(x)),
};

GoalProgress daily(
  Iterable<int> done, {
  int created = 1,
  int today = 20,
  bool grace = true,
  Set<int> weekdays = const {},
  String? end,
}) => GoalStreak.analyze(
  done: keys(done),
  kind: weekdays.isEmpty ? GoalScheduleKind.daily : GoalScheduleKind.weekdays,
  weekdays: weekdays,
  grace: grace,
  createdAt: d(created),
  today: d(today),
  endKey: end,
);

GoalProgress weekly(
  Iterable<int> done, {
  int n = 3,
  int created = 3,
  int today = 20,
  String? end,
}) => GoalStreak.analyze(
  done: keys(done),
  kind: GoalScheduleKind.timesPerWeek,
  timesPerWeek: n,
  createdAt: d(created),
  today: d(today),
  endKey: end,
);

String k(int day) => GoalStreak.keyOf(d(day));

void main() {
  group('date keys', () {
    test('padded, parse round-trips, malformed is null', () {
      expect(GoalStreak.keyOf(DateTime(2026, 3, 5)), '2026-03-05');
      expect(GoalStreak.parseKey('2026-03-05'), DateTime(2026, 3, 5));
      expect(GoalStreak.parseKey('2026-3-5'), isNull);
      expect(GoalStreak.parseKey('2026-02-30'), isNull);
      expect(GoalStreak.parseKey('nope'), isNull);
    });

    test(
      'consecutive days across DST changes and year ends are consecutive',
      () {
        var prev = GoalStreak.numOf(DateTime(2026, 1, 1));
        final seen = <String>{};
        for (var i = 0; i < 800; i++) {
          final day = DateTime(2026, 1, 1 + i);
          final n = GoalStreak.numOf(day);
          expect(n, i == 0 ? prev : prev + 1);
          prev = n;
          expect(seen.add(GoalStreak.keyOf(day)), isTrue);
          expect(GoalStreak.keyOfNum(n), GoalStreak.keyOf(day));
        }
      },
    );

    test('a 400 day streak counts every day', () {
      final done = {
        for (var i = 0; i < 400; i++)
          GoalStreak.keyOf(DateTime(2025, 1, 1 + i)),
      };
      final p = GoalStreak.analyze(
        done: done,
        createdAt: DateTime(2025, 1, 1),
        today: DateTime(2025, 1, 400),
      );
      expect(p.current, 400);
      expect(p.longest, 400);
    });

    test('time of day does not change the result', () {
      GoalProgress at(DateTime t) =>
          GoalStreak.analyze(done: keys([18, 19]), createdAt: d(17), today: t);
      expect(at(DateTime(2026, 10, 20, 0, 1)).current, 2);
      expect(at(DateTime(2026, 10, 20, 23, 59)).current, 2);
    });

    test('Saturday-first index and week boundaries', () {
      expect(GoalStreak.saturdayIndex(d(17)), 0); // Saturday
      expect(GoalStreak.saturdayIndex(d(23)), 6); // Friday
      expect(
        GoalStreak.weekOf(GoalStreak.numOf(d(17))),
        GoalStreak.weekOf(GoalStreak.numOf(d(23))),
      );
      expect(
        GoalStreak.weekOf(GoalStreak.numOf(d(16))) + 1,
        GoalStreak.weekOf(GoalStreak.numOf(d(17))),
      );
    });
  });

  group('daily goals', () {
    test('brand new goal', () {
      final p = daily([], created: 20);
      expect(p.current, 0);
      expect(p.longest, 0);
      expect(p.scheduledToday, isTrue);
      expect(p.doneToday, isFalse);
      expect(p.stateOn(d(20)), GoalDayState.pending);
      expect(p.hasHistory, isFalse);
    });

    test('done today only', () {
      final p = daily([20], created: 20);
      expect(p.current, 1);
      expect(p.longest, 1);
      expect(p.doneToday, isTrue);
    });

    test('today not done yet does not break the streak', () {
      final p = daily([17, 18, 19], created: 17);
      expect(p.current, 3);
      expect(p.atRisk, isTrue);
    });

    test('today done extends it', () {
      final p = daily([17, 18, 19, 20], created: 17);
      expect(p.current, 4);
      expect(p.atRisk, isFalse);
    });

    test('one missed day per week is forgiven but not counted', () {
      final p = daily([17, 19, 20], created: 17);
      expect(p.stateOn(d(18)), GoalDayState.grace);
      expect(p.current, 3);
      expect(p.longest, 3);
      expect(p.doneCount, 3);
    });

    test('second miss in the same week breaks the streak', () {
      final p = daily([17, 20], created: 17);
      expect(p.stateOn(d(18)), GoalDayState.grace);
      expect(p.stateOn(d(19)), GoalDayState.missed);
      expect(p.current, 1);
      expect(p.longest, 1);
    });

    test('grace resets every Saturday', () {
      // Fri 16 and Sat 17 are in different weeks: both forgiven.
      final p = daily([10, 11, 12, 13, 14, 15, 18, 19, 20], created: 10);
      expect(p.stateOn(d(16)), GoalDayState.grace);
      expect(p.stateOn(d(17)), GoalDayState.grace);
      expect(p.current, 9);
    });

    test('same two misses in one week would have broken it', () {
      // Sun 18 and Mon 19 are both in the Sat 17 week.
      final p = daily([17, 20], created: 17);
      expect(p.current, 1);
    });

    test('grace disabled: a single miss breaks', () {
      final p = daily([17, 19, 20], created: 17, grace: false);
      expect(p.stateOn(d(18)), GoalDayState.missed);
      expect(p.current, 2);
      expect(p.longest, 2);
    });

    test('trailing grace day keeps the streak alive', () {
      final p = daily([17, 18, 20], created: 17, today: 20);
      expect(p.stateOn(d(19)), GoalDayState.grace);
      expect(p.current, 3);
      final p2 = daily(
        [17, 18],
        created: 17,
        today: 20,
      ); // 19 grace, 20 pending
      expect(p2.current, 2);
    });

    test('longest survives a later break', () {
      final p = daily([3, 4, 5, 6, 7, 8, 20], created: 3);
      expect(p.longest, 6);
      expect(p.current, 1);
    });

    test('long gap resets to zero', () {
      final p = daily([3, 4], created: 3);
      expect(p.current, 0);
      expect(p.longest, 2);
      expect(p.hasHistory, isTrue);
    });

    test('days before the goal existed are not misses', () {
      final p = daily([20], created: 19);
      expect(p.current, 1);
      expect(p.stateOn(d(10)), GoalDayState.unscheduled);
    });

    test('a past day marked done before creation is honoured', () {
      final p = daily([15, 16, 17, 18, 19, 20], created: 19);
      expect(p.current, 6);
      expect(p.longest, 6);
    });

    test('done dates in the future are ignored', () {
      final p = daily([19, 25], created: 19);
      expect(p.doneCount, 1);
      expect(p.stateOn(d(25)), GoalDayState.future);
    });

    test('invalid keys are ignored', () {
      final p = GoalStreak.analyze(
        done: {'garbage', k(19)},
        createdAt: d(19),
        today: d(20),
      );
      expect(p.current, 1);
    });
  });

  group('weekday schedules', () {
    // Saturday = 6, Monday = 1, Tuesday = 2.
    test('unscheduled days neither count nor break', () {
      final p = daily([3, 5, 10, 12, 17, 19], created: 3, weekdays: {6, 1});
      expect(p.current, 6);
      expect(p.stateOn(d(4)), GoalDayState.unscheduled);
      expect(p.scheduledToday, isFalse); // Tuesday
    });

    test('missing a scheduled day is forgiven once a week', () {
      final p = daily([3, 5, 10, 17, 19], created: 3, weekdays: {6, 1});
      expect(p.stateOn(d(12)), GoalDayState.grace);
      expect(p.current, 5);
    });

    test('two missed scheduled days in a week break it', () {
      final p = daily([3, 5, 20], created: 3, weekdays: {6, 1, 2});
      // week of 10: Sat 10 grace, Mon 12 missed -> broken.
      expect(p.current, 1);
      expect(p.longest, 2);
    });

    test('done on an unscheduled day still counts', () {
      final p = daily([17, 18, 19], created: 17, weekdays: {6});
      expect(p.current, 3);
    });

    test(
      'schedule change: misses that are no longer scheduled stop hurting',
      () {
        final done = [17, 20];
        final asDaily = daily(done, created: 17);
        expect(asDaily.current, 1);
        expect(asDaily.longest, 1);
        final asTueSat = daily(done, created: 17, weekdays: {6, 2});
        expect(asTueSat.current, 2);
        expect(asTueSat.longest, 2);
      },
    );

    test('schedule change: done days are never lost', () {
      final done = [17, 18, 19, 20];
      final p = daily(done, created: 17, weekdays: {6});
      expect(p.current, 4);
      expect(p.doneCount, 4);
    });

    test('today pending only when scheduled', () {
      final onTuesday = daily([], created: 17, weekdays: {2});
      expect(onTuesday.scheduledToday, isTrue);
      expect(onTuesday.stateOn(d(20)), GoalDayState.pending);
    });

    test('empty weekday set behaves like every day', () {
      final p = GoalStreak.analyze(
        done: keys([19, 20]),
        kind: GoalScheduleKind.weekdays,
        createdAt: d(19),
        today: d(20),
      );
      expect(p.current, 2);
    });
  });

  group('times per week goals', () {
    final w1 = [3, 5, 7];
    final w2 = [10, 12, 14];

    test('partial current week neither counts nor breaks', () {
      final p = weekly([...w1, ...w2, 17, 19]);
      expect(p.current, 2);
      expect(p.weekDone, 2);
      expect(p.weekTarget, 3);
      expect(p.weekRemaining, 1);
      expect(p.weekMet, isFalse);
      expect(p.daysLeftInWeek, 4); // Tue, Wed, Thu, Fri
      expect(p.weekly, isTrue);
      expect(p.scheduledToday, isTrue);
      expect(p.atRisk, isTrue);
    });

    test('reaching exactly N counts the current week right away', () {
      final p = weekly([...w1, ...w2, 17, 19, 20]);
      expect(p.current, 3);
      expect(p.weekMet, isTrue);
      expect(p.weekRemaining, 0);
      expect(p.atRisk, isFalse);
    });

    test('more than N in a week counts once', () {
      final p = weekly([3, 4, 5, 6, 7, 8], today: 9, created: 3);
      // Week 1 (3..9) has 6 done, today (Fri 9) is still inside it.
      expect(p.current, 1);
      expect(p.longest, 1);
    });

    test('missed week breaks the streak; longest remembers', () {
      final p = weekly([...w1, 10, 12]); // week 2 only 2 of 3, now over
      expect(p.current, 0);
      expect(p.longest, 1);
    });

    test('recovering after a missed week starts a new streak', () {
      final p = weekly([...w1, 10, 12, 17, 19, 20]);
      expect(p.current, 1);
      expect(p.longest, 1);
    });

    test('a week with 0 done breaks it too', () {
      final p = weekly([...w1, 17]);
      expect(p.current, 0);
      expect(p.longest, 1);
    });

    test('goal created mid-week: unmet first week is neutral', () {
      // Created Thu 15, did one day that week.
      final p = weekly([15], created: 15);
      expect(p.current, 0);
      final p2 = weekly([15, 17, 19, 20], created: 15);
      expect(p2.current, 1);
    });

    test('goal created mid-week: met first week counts', () {
      final p = weekly([15, 16, 17, 18, 19, 20], created: 15, n: 2);
      // Week 10-16 has 15, 16 -> met; week 17-23 has 4 -> met.
      expect(p.current, 2);
    });

    test('N is configurable and changing it re-evaluates history', () {
      final done = [...w1, ...w2, 17, 19, 20];
      expect(weekly(done, n: 3).current, 3);
      final four = weekly(done, n: 4);
      expect(four.current, 0); // past weeks only had 3
      expect(four.weekMet, isFalse);
      expect(weekly(done, n: 1).current, 3);
      expect(weekly(done, n: 6).weekRemaining, 3);
    });

    test('schedule change: daily history reinterpreted as weekly', () {
      final done = [17, 18, 19, 20];
      expect(daily(done, created: 17).current, 4);
      expect(weekly(done, created: 17).current, 1);
    });

    test('schedule change: weekly history reinterpreted as daily', () {
      final p = daily([...w1, ...w2, 17, 19, 20], created: 3);
      // lots of misses with one grace per week
      expect(p.current, lessThan(4));
    });

    test('no grace for weekly goals', () {
      final p = GoalStreak.analyze(
        done: keys([...w1, 10, 12]),
        kind: GoalScheduleKind.timesPerWeek,
        timesPerWeek: 3,
        grace: true,
        createdAt: d(3),
        today: d(20),
      );
      expect(p.current, 0);
    });

    test('day states: done, today pending, others open', () {
      final p = weekly([17, 19]);
      expect(p.stateOn(d(17)), GoalDayState.done);
      expect(p.stateOn(d(18)), GoalDayState.open);
      expect(p.stateOn(d(20)), GoalDayState.pending);
      expect(p.stateOn(d(21)), GoalDayState.future);
      expect(p.stateOn(d(1)), GoalDayState.unscheduled);
    });

    test('extra days after the target are allowed', () {
      final p = weekly([...w1, ...w2, 17, 18, 19, 20]);
      expect(p.weekDone, 4);
      expect(p.weekRemaining, 0);
      expect(p.current, 3);
    });

    test('long weekly streak', () {
      // 20 weeks, 2 per week, starting on a Saturday.
      final start = DateTime(2026, 1, 3);
      final done = <String>{};
      for (var w = 0; w < 20; w++) {
        done.add(GoalStreak.keyOf(DateTime(2026, 1, 3 + w * 7)));
        done.add(GoalStreak.keyOf(DateTime(2026, 1, 5 + w * 7)));
      }
      final p = GoalStreak.analyze(
        done: done,
        kind: GoalScheduleKind.timesPerWeek,
        timesPerWeek: 2,
        createdAt: start,
        today: DateTime(2026, 1, 3 + 19 * 7 + 6),
      );
      expect(p.current, 20);
      expect(p.longest, 20);
    });
  });

  group('deadlines', () {
    test('deadline today: still active, last day', () {
      final p = daily([19], created: 18, end: k(20));
      expect(p.finished, isFalse);
      expect(p.daysLeft, 0);
      expect(p.scheduledToday, isTrue);
      expect(p.current, 1);
    });

    test('days left counts down', () {
      expect(daily([], created: 20, end: k(30)).daysLeft, 10);
      expect(daily([], created: 20).daysLeft, isNull);
    });

    test('past deadline: finished and days after it are ignored', () {
      final p = daily([15, 16, 17, 18, 19, 20], created: 15, end: k(18));
      expect(p.finished, isTrue);
      expect(p.daysLeft, isNull);
      expect(p.scheduledToday, isFalse);
      expect(p.doneCount, 4);
      expect(p.current, 4);
      expect(p.stateOn(d(19)), GoalDayState.afterEnd);
      expect(p.stateOn(d(21)), GoalDayState.future);
    });

    test('missing days after the deadline does not break anything', () {
      final p = daily([15, 16, 17, 18], created: 15, end: k(18));
      expect(p.current, 4);
      expect(p.longest, 4);
    });

    test('finish summary numbers', () {
      final p = daily([15, 16, 18], created: 15, end: k(18));
      expect(p.doneCount, 3);
      expect(p.scheduledCount, 4);
      expect(p.stateOn(d(17)), GoalDayState.grace);
      expect(p.longest, 3); // the forgiven day does not break it
    });

    test('deadline before the goal was created gives an empty result', () {
      final p = daily([], created: 20, end: k(10));
      expect(p.current, 0);
      expect(p.finished, isTrue);
    });

    test('weekly goal whose last week is partial needs only what fits', () {
      // Ends Sun 18 -> only Sat 17 and Sun 18 available -> 2 required.
      final w1 = [3, 5, 7];
      final w2 = [10, 12, 14];
      final met = weekly([...w1, ...w2, 17, 18], end: k(18), today: 21);
      expect(met.finished, isTrue);
      expect(met.current, 3);
      expect(met.metWeeks, 3);

      final unmet = weekly([...w1, ...w2, 17], end: k(18), today: 21);
      expect(unmet.current, 0);
      expect(unmet.longest, 2);
    });

    test(
      'weekly goal with the deadline inside the current week stays pending',
      () {
        final p = weekly([3, 5, 7, 10, 12, 14, 17], end: k(22), today: 20);
        expect(p.finished, isFalse);
        expect(p.daysLeft, 2);
        expect(p.current, 2); // 17 alone is still pending, not a break
      },
    );

    test('weekly done days after the deadline are ignored', () {
      final p = weekly([3, 5, 7, 20], end: k(9), today: 20);
      expect(p.doneCount, 3);
      expect(p.current, 1);
      expect(p.finished, isTrue);
    });
  });
}
