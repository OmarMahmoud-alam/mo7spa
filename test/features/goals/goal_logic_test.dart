// Notification planning, celebration copy and notification routing.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/goals/data/goal_notification_plan.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

String k(int day) => GoalStreak.keyOf(DateTime(2026, 10, day));

GoalModel goal({
  String id = 'g1',
  List<int> done = const [],
  int created = 1,
  GoalScheduleKind kind = GoalScheduleKind.daily,
  List<int> weekdays = const [],
  int times = 3,
  int? reminder = 9 * 60,
  String? why,
  int? end,
  bool archived = false,
}) => GoalModel(
  id: id,
  title: 'المشي',
  emoji: '🏃',
  why: why,
  kind: kind,
  weekdays: weekdays,
  timesPerWeek: times,
  reminderMinutes: reminder,
  createdAt: DateTime(2026, 10, created),
  completedDates: [for (final d in done) k(d)],
  endDate: end == null ? null : k(end),
  archived: archived,
);

// Tuesday 20 October 2026, 08:00.
final now = DateTime(2026, 10, 20, 8);

void main() {
  group('GoalText', () {
    test('Arabic count phrases', () {
      expect(GoalText.days(1), 'يوم');
      expect(GoalText.days(2), 'يومين');
      expect(GoalText.days(5), '5 أيام');
      expect(GoalText.days(12), '12 يوم');
      expect(GoalText.weeks(2), 'أسبوعين');
      expect(GoalText.weeks(4), '4 أسابيع');
      expect(GoalText.times(1), 'مرة');
      expect(GoalText.times(2), 'مرتين');
      expect(GoalText.times(3), '3 مرات');
    });
  });

  group('notification plan', () {
    test('daily goal: reminder and evening nudge for 7 days', () {
      final plan = GoalNotificationPlan.build(goal(), now);
      expect(plan, hasLength(14));
      expect(plan.first.at, DateTime(2026, 10, 20, 9));
      expect(plan[1].at, DateTime(2026, 10, 20, 21));
      expect(plan[1].body, startsWith('لسه فيه وقت — 5 دقايق بس'));
      expect(plan.map((n) => n.slot).toSet(), hasLength(14));
    });

    test('nothing already in the past', () {
      final late = DateTime(2026, 10, 20, 12);
      final plan = GoalNotificationPlan.build(goal(), late);
      expect(plan.first.at, DateTime(2026, 10, 20, 21));
    });

    test('done today: no notification today', () {
      final plan = GoalNotificationPlan.build(goal(done: [20]), now);
      expect(plan, hasLength(12));
      expect(plan.first.at, DateTime(2026, 10, 21, 9));
    });

    test('no reminder time, archived or finished: nothing', () {
      expect(GoalNotificationPlan.build(goal(reminder: null), now), isEmpty);
      expect(GoalNotificationPlan.build(goal(archived: true), now), isEmpty);
      expect(GoalNotificationPlan.build(goal(end: 18), now), isEmpty);
    });

    test('no evening nudge when the reminder is already late', () {
      final plan = GoalNotificationPlan.build(
        goal(reminder: 21 * 60 + 30),
        now,
      );
      expect(plan, hasLength(7));
    });

    test('only scheduled weekdays', () {
      // Saturday only -> Sat 24 Oct is the one day in the next 7.
      final plan = GoalNotificationPlan.build(
        goal(kind: GoalScheduleKind.weekdays, weekdays: [6]),
        now,
      );
      expect(plan.map((n) => n.at.day).toSet(), {24});
    });

    test('streak copy uses the streak', () {
      final plan = GoalNotificationPlan.build(goal(done: [17, 18, 19]), now);
      expect(plan.first.body, contains('3 أيام'));
    });

    test('first day copy when nothing was ever done', () {
      final plan = GoalNotificationPlan.build(goal(created: 20), now);
      expect(
        plan.first.body,
        anyOf(contains('ابدأ'), contains('نبدأ'), contains('أول خطوة')),
      );
    });

    test('after a break: encouraging copy mentions the longest streak', () {
      final plan = GoalNotificationPlan.build(
        goal(done: [3, 4], created: 3),
        now,
      );
      expect(
        plan.first.body,
        anyOf(contains('أطول سلسلة ليك كانت يومين'), contains('من جديد')),
      );
    });

    test('the why shows up in the rotation', () {
      var seen = false;
      for (var i = 0; i < 40 && !seen; i++) {
        final plan = GoalNotificationPlan.build(
          goal(id: 'g$i', why: 'عشان صحتي', done: [19]),
          now,
        );
        seen = plan.any((n) => n.body.contains('عشان صحتي'));
      }
      expect(seen, isTrue);
    });

    test('copy is stable for the same goal and day', () {
      final a = GoalNotificationPlan.build(goal(done: [19]), now);
      final b = GoalNotificationPlan.build(goal(done: [19]), now);
      expect([for (final n in a) n.body], [for (final n in b) n.body]);
    });

    test('weekly goal: reminds with what is left and days left', () {
      final g = goal(kind: GoalScheduleKind.timesPerWeek, times: 3, done: [17]);
      final plan = GoalNotificationPlan.build(g, now);
      // Today (Tue): 2 left, 4 days left in the week.
      final today = plan.firstWhere((n) => n.at.day == 20 && n.slot == 0);
      expect(today.body, anyOf(contains('فاضلك مرتين'), contains('مرتين')));
      var found = false;
      for (var i = 0; i < 30 && !found; i++) {
        final p = GoalNotificationPlan.build(
          goal(
            id: 'w$i',
            kind: GoalScheduleKind.timesPerWeek,
            times: 3,
            done: [17],
          ),
          now,
        );
        found = p.any((n) => n.body == 'فاضلك مرتين والأسبوع فاضل فيه 4 أيام');
      }
      expect(found, isTrue);
    });

    test(
      'weekly goal: stops once the week target is met, resumes next week',
      () {
        final g = goal(
          kind: GoalScheduleKind.timesPerWeek,
          times: 2,
          done: [17, 19],
        );
        final plan = GoalNotificationPlan.build(g, now);
        expect(plan.every((n) => n.at.day >= 24 || n.at.month == 11), isTrue);
        expect(plan, isNotEmpty);
        expect(plan.first.at.day, 24);
      },
    );

    test('deadline: stops after it and counts down the last days', () {
      final plan = GoalNotificationPlan.build(goal(end: 22), now);
      expect(plan.map((n) => n.at.day).toSet(), {20, 21, 22});
      final bodies = {
        for (final n in plan)
          if (n.slot.isEven) n.at.day: n.body,
      };
      expect(bodies[22], contains('آخر يوم'));
      expect(bodies[21], contains('خلاص قربت'));
      expect(bodies[20], contains('خلاص قربت'));
    });

    test('goal ids never collide with reminder ids (negative, 32-bit)', () {
      final ids = {
        for (var s = 0; s < GoalNotificationPlan.days * 2; s++)
          ReminderNotificationService.goalNotificationId('abc', s),
      };
      expect(ids, hasLength(GoalNotificationPlan.days * 2));
      expect(ids.every((i) => i < 0 && i >= -0x80000000), isTrue);
    });
  });

  group('notification routing', () {
    test('goal tap opens the goal, action marks it done', () async {
      String? done;
      ReminderNotificationService.onGoalDone = (id) async => done = id;
      ReminderNotificationService.goalOpened.value = null;
      final before = ReminderNotificationService.tapped.value;

      ReminderNotificationService.handleResponse(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: 'goal:abc',
        ),
      );
      expect(ReminderNotificationService.goalOpened.value, 'abc');
      expect(done, isNull);

      ReminderNotificationService.handleResponse(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          payload: 'goal:xyz',
          actionId: ReminderNotificationService.goalDoneAction,
        ),
      );
      expect(done, 'xyz');
      expect(ReminderNotificationService.tapped.value, before);

      ReminderNotificationService.handleResponse(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: 'some-reminder-id',
        ),
      );
      expect(ReminderNotificationService.tapped.value, before + 1);
      ReminderNotificationService.onGoalDone = null;
    });
  });

  group('celebrations', () {
    GoalProgress p(GoalModel g) => g.progress(DateTime(2026, 10, 20));

    GoalCelebration? run(GoalModel g, {required bool wasDone}) {
      final without = g.withDone(DateTime(2026, 10, 20), false);
      final withIt = g.withDone(DateTime(2026, 10, 20), true);
      return wasDone
          ? null
          : GoalCelebration.detect(withIt, p(without), p(withIt));
    }

    test('daily milestones', () {
      for (final n in GoalCelebration.dayMilestones) {
        final done = [
          for (var i = 1; i < n; i++)
            GoalStreak.keyOf(DateTime(2026, 10, 20 - i)),
        ];
        final g = goal(
          created: 1,
        ).copyWith(completedDates: done, createdAt: DateTime(2025, 1, 1));
        final c = run(g, wasDone: false);
        expect(c, isNotNull, reason: 'milestone $n');
        expect(c!.count, n);
        expect(c.isRecord, isFalse);
        expect(c.message, isNotEmpty);
      }
    });

    test('non milestone day: nothing', () {
      final g = goal(done: [18, 19], created: 18); // becomes 3 -> milestone
      expect(run(g, wasDone: false), isNotNull);
      final g2 = goal(done: [16, 17, 18, 19], created: 16); // becomes 5
      expect(run(g2, wasDone: false), isNull);
    });

    test('weekly milestones count weeks', () {
      // 1 week done before, hitting the target this week -> 2 weeks.
      final g = goal(
        kind: GoalScheduleKind.timesPerWeek,
        times: 2,
        created: 10,
        done: [10, 12, 17],
      );
      final c = run(g, wasDone: false);
      expect(c, isNotNull);
      expect(c!.weekly, isTrue);
      expect(c.count, 2);
      expect(c.title, contains('أسبوعين'));
    });

    test('beating the personal best (not a milestone), only once', () {
      // Run of 5 (Oct 1-5), two misses in one week, then a run from Oct 8.
      GoalModel g(List<int> done) => goal(created: 1, done: done);
      final run5 = [1, 2, 3, 4, 5];
      GoalCelebration? celebrate(int upTo) {
        final today = DateTime(2026, 10, upTo);
        final base = g([...run5, for (var d = 8; d < upTo; d++) d]);
        final next = base.withDone(today, true);
        return GoalCelebration.detect(
          next,
          base.progress(today),
          next.progress(today),
        );
      }

      expect(celebrate(12), isNull); // 5th day of the new run: ties the best
      final record = celebrate(13); // 6th day: new record (not a milestone)
      expect(record, isNotNull);
      expect(record!.isRecord, isTrue);
      expect(record.count, 6);
      expect(celebrate(14)!.isRecord, isFalse); // 7 is a milestone
    });

    test('a continuous first run never counts as a record', () {
      final g2 = goal(done: [15, 16, 17, 18, 19], created: 15);
      expect(run(g2, wasDone: false), isNull); // day 6
    });

    test('no record celebration while the first run is still short', () {
      final g = goal(created: 19, done: [19]);
      expect(run(g, wasDone: false), isNull); // 2 days
    });

    test('un-checking never celebrates', () {
      final g = goal(done: [18, 19, 20], created: 18);
      final before = p(g);
      final after = p(g.withDone(DateTime(2026, 10, 20), false));
      expect(GoalCelebration.detect(g, before, after), isNull);
    });

    test('finish summary', () {
      final g = goal(done: [15, 16, 18], created: 15, end: 18);
      final fin = g.progress(DateTime(2026, 10, 20));
      final c = GoalCelebration.finish(g, fin);
      expect(c.message, contains('عملتها 3 من 4 أيام'));
      expect(c.message, contains('أطول سلسلة 3 أيام'));
    });
  });
}
