// Which goals and reminders the goals calendar puts on each day.
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/goals/data/goal_agenda.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';

DateTime d(int month, int day) => DateTime(2026, month, day);
String k(int month, int day) => GoalStreak.keyOf(d(month, day));

// Tuesday 20 October 2026.
final today = d(10, 20);

ReminderModel reminder(
  ReminderRepeat repeat,
  DateTime due, {
  String id = 'r1',
  bool active = true,
  List<DateTime> done = const [],
  DateTime? snoozed,
}) => ReminderModel(
  id: id,
  title: 'حاجة',
  kind: ReminderKind.general,
  repeat: repeat,
  dueDate: due,
  anchorDay: due.day,
  createdAt: d(10, 1),
  isActive: active,
  doneHistory: done,
  snoozedUntil: snoozed,
);

List<DateTime> dates(ReminderModel r, {DateTime? from, DateTime? to}) => [
  for (final o in GoalAgenda.occurrences(r, from ?? d(10, 1), to ?? d(12, 31)))
    o.date,
];

void main() {
  group('reminders', () {
    test('daily reminders are left out', () {
      expect(dates(reminder(ReminderRepeat.daily, d(10, 20))), isEmpty);
    });

    test('a one-off sits on its date only', () {
      expect(dates(reminder(ReminderRepeat.once, d(11, 3))), [d(11, 3)]);
    });

    test('a done one-off stays on its own date, marked done', () {
      final r = reminder(
        ReminderRepeat.once,
        d(10, 15),
        active: false,
        done: [DateTime(2026, 10, 17, 12)],
      );
      final o = GoalAgenda.occurrences(r, d(10, 1), d(10, 31));
      expect(o.single.date, d(10, 15));
      expect(o.single.done, isTrue);
    });

    test('weekly repeats every 7 days inside the range', () {
      expect(dates(reminder(ReminderRepeat.weekly, d(10, 22)), to: d(11, 12)), [
        d(10, 22),
        d(10, 29),
        d(11, 5),
        d(11, 12),
      ]);
    });

    test('monthly keeps its anchor day', () {
      expect(dates(reminder(ReminderRepeat.monthly, d(10, 31))), [
        d(10, 31),
        d(11, 30),
        d(12, 31),
      ]);
    });

    test('a snoozed reminder shows on the snooze day, not the due day', () {
      final r = reminder(ReminderRepeat.once, d(10, 20), snoozed: d(10, 23));
      expect(dates(r), [d(10, 23)]);
    });

    test('past done days of a repeating reminder are marked done', () {
      final r = reminder(
        ReminderRepeat.monthly,
        d(11, 5),
        done: [DateTime(2026, 10, 6, 9)],
      );
      final o = GoalAgenda.occurrences(r, d(10, 1), d(11, 30));
      expect(
        [for (final x in o) (x.date, x.done)],
        [(d(10, 6), true), (d(11, 5), false)],
      );
    });
  });

  group('goals', () {
    GoalModel goal({
      GoalScheduleKind kind = GoalScheduleKind.daily,
      List<int> weekdays = const [],
      List<int> done = const [],
      bool archived = false,
    }) => GoalModel(
      id: 'g',
      title: 'المشي',
      createdAt: d(10, 10),
      kind: kind,
      weekdays: weekdays,
      grace: false,
      archived: archived,
      completedDates: [for (final x in done) k(10, x)],
    );

    Map<String, AgendaDay> build(GoalModel g) => GoalAgenda.build(
      goals: [(g, g.progress(today))],
      reminders: const [],
      from: d(10, 1),
      to: d(10, 31),
    );

    test('a daily goal is on every day from its start, done or not', () {
      final a = build(goal(done: [18]));
      expect(a[k(10, 9)], isNull);
      expect(a[k(10, 18)]!.goals.single.done, isTrue);
      expect(a[k(10, 19)]!.goals.single.state, GoalDayState.missed);
      expect(a[k(10, 25)]!.goals.single.state, GoalDayState.future);
    });

    test('a weekdays goal only shows on its days, also in the future', () {
      // Saturdays only.
      final a = build(
        goal(kind: GoalScheduleKind.weekdays, weekdays: [DateTime.saturday]),
      );
      expect(a[k(10, 24)]!.goals, hasLength(1));
      expect(a[k(10, 25)], isNull);
      expect(a[k(10, 31)]!.goals, hasLength(1));
    });

    test('archived goals are left out', () {
      expect(build(goal(archived: true)), isEmpty);
    });
  });

  test('goals and reminders on the same day are merged', () {
    final g = GoalModel(id: 'g', title: 'x', createdAt: d(10, 20));
    final a = GoalAgenda.build(
      goals: [(g, g.progress(today))],
      reminders: [reminder(ReminderRepeat.once, d(10, 22))],
      from: d(10, 20),
      to: d(10, 23),
    );
    expect(a[k(10, 22)]!.goals, hasLength(1));
    expect(a[k(10, 22)]!.reminders, hasLength(1));
    expect(a[k(10, 23)]!.reminders, isEmpty);
  });

  group('gameya and money', () {
    final g = GameyaModel(
      id: 'gm',
      name: 'الشغل',
      totalAmount: 600000,
      durationMonths: 6,
      startDate: DateTime(2026, 8, 31),
      createdAt: DateTime(2026, 8, 1),
      myTurn: 4,
    );

    test('payments fall monthly on the start day, clamped', () {
      final m = GoalAgenda.gameyaMonths(
        (gameya: g, paid: 2, received: false),
        d(9, 1),
        d(12, 31),
      );
      final pays = m.where((e) => !e.income).toList();
      expect(
        [for (final e in pays) e.date],
        [d(9, 30), d(10, 31), d(11, 30), d(12, 31)],
      );
      expect([for (final e in pays) e.done], [true, false, false, false]);
      expect(pays.first.amount, 100000);
      final income = m.singleWhere((e) => e.income);
      expect(income.date, d(11, 30));
      expect(income.amount, 600000);
      expect(income.done, isFalse);
    });

    test('a finished or inactive gameya adds nothing', () {
      final off = g.copyWith(isActive: false);
      expect(
        GoalAgenda.gameyaMonths(
          (gameya: off, paid: 0, received: false),
          d(1, 1),
          d(12, 31),
        ),
        isEmpty,
      );
    });

    test('a day sums bills and gameya payments, not income', () {
      final bill = ReminderModel(
        id: 'b',
        title: 'الكهربا',
        kind: ReminderKind.bill,
        repeat: ReminderRepeat.once,
        dueDate: d(11, 30),
        anchorDay: 30,
        createdAt: d(10, 1),
        amount: 25000,
      );
      final a = GoalAgenda.build(
        goals: const [],
        reminders: [bill],
        gameyas: [(gameya: g, paid: 3, received: false)],
        from: d(11, 1),
        to: d(11, 30),
      );
      final day = a[k(11, 30)]!;
      expect(day.money, hasLength(2));
      // Month 4 not paid yet (3 paid) + the bill; the income doesn't count.
      expect(day.toPay, (paid: 0, due: 125000));
    });
  });
}
