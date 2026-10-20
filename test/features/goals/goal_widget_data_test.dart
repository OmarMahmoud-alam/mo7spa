// Home-screen widget: data serialization and the tap queue (pure Dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_widget_data.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

final today = DateTime(2026, 10, 20, 10);
final dayKey = GoalStreak.keyOf(today);

GoalModel manual(String id, {List<int> done = const [], String? title}) =>
    GoalModel(
      id: id,
      title: title ?? 'هدف $id',
      emoji: '🏃',
      createdAt: DateTime(2026, 10, 10),
      completedDates: [
        for (final d in done) GoalStreak.keyOf(DateTime(2026, 10, d)),
      ],
    );

GoalWidgetData build(
  List<GoalModel> goals, {
  GoalAutoStatus? Function(GoalModel)? status,
}) => GoalWidgetData.build(
  day: dayKey,
  due: goals,
  progressOf: (g) => g.progress(today),
  statusOf: status ?? (_) => null,
);

void main() {
  group('GoalWidgetData', () {
    test('header, streak and done flags', () {
      final d = build([
        manual('a', done: [18, 19, 20]),
        manual('b', done: [19]),
      ]);
      expect(d.header, '1 من 2 النهارده');
      expect(d.total, 2);
      expect(d.doneCount, 1);
      // Undone first.
      expect(d.items.map((i) => i.id), ['b', 'a']);
      expect(d.items.last.done, isTrue);
      expect(d.items.last.streak, 3);
    });

    test('shows at most 4 rows but counts every goal', () {
      final d = build([
        for (var i = 0; i < 6; i++) manual('g$i', done: i < 2 ? [20] : []),
      ]);
      expect(d.items, hasLength(4));
      expect(d.total, 6);
      expect(d.doneCount, 2);
      expect(d.items.every((i) => !i.done), isTrue); // undone are shown first
    });

    test('auto goals carry their status and count when going fine', () {
      final auto = GoalModel(
        id: 'm',
        title: 'ماصرفش',
        money: GoalMoneyKind.avoidSpending,
        categoryId: 'c',
        createdAt: DateTime(2026, 10, 10),
      );
      final d = build(
        [auto],
        status: (_) =>
            const GoalAutoStatus(GoalAutoState.ok, 'لحد دلوقتي تمام ✅'),
      );
      final i = d.items.single;
      expect(i.auto, isTrue);
      expect(i.status, 'لحد دلوقتي تمام ✅');
      expect(i.statusState, 'ok');
      expect(d.doneCount, 1);
      final broken = build(
        [auto],
        status: (_) =>
            const GoalAutoStatus(GoalAutoState.broken, 'اتكسرت النهارده'),
      );
      expect(broken.doneCount, 0);
      expect(broken.items.single.statusState, 'broken');
    });

    test('encode / decode round trip (with Arabic and emoji)', () {
      final d = build([manual('a', title: 'أمشي ٣٠ دقيقة "كل يوم"')]);
      final back = GoalWidgetData.decode(d.encode())!;
      expect(back.day, dayKey);
      expect(back.header, d.header);
      expect(back.items.single.title, 'أمشي ٣٠ دقيقة "كل يوم"');
      expect(back.items.single.emoji, '🏃');
      expect(back.items.single.id, 'a');
    });

    test('corrupt or empty storage decodes to null', () {
      expect(GoalWidgetData.decode(null), isNull);
      expect(GoalWidgetData.decode(''), isNull);
      expect(GoalWidgetData.decode('{oops'), isNull);
      expect(GoalWidgetData.decode('{"day":1}'), isNull);
    });

    test('markDone is optimistic, ignores auto / unknown / done', () {
      final d = build([
        manual('a', done: [19]),
        manual('b', done: [20]),
      ]);
      final next = d.markDone('a');
      expect(next.doneCount, 2);
      expect(next.header, '2 من 2 النهارده');
      expect(next.items.firstWhere((i) => i.id == 'a').streak, 2);
      expect(identical(d.markDone('b'), d), isTrue); // already done
      expect(identical(d.markDone('zzz'), d), isTrue);
    });
  });

  group('GoalWidgetQueue', () {
    test('parse drops malformed entries and duplicates', () {
      final q = GoalWidgetQueue.parse(
        'a|2026-10-20;;bad;b|2026-13-40;a|2026-10-20;c|2026-10-19;|2026-10-20',
      );
      expect(q, [
        const PendingGoalDone('a', '2026-10-20'),
        const PendingGoalDone('c', '2026-10-19'),
      ]);
      expect(GoalWidgetQueue.parse(null), isEmpty);
      expect(GoalWidgetQueue.parse(''), isEmpty);
    });

    test('append is idempotent and encode/parse round trips', () {
      var raw = GoalWidgetQueue.append(
        null,
        const PendingGoalDone('a', '2026-10-20'),
      );
      raw = GoalWidgetQueue.append(
        raw,
        const PendingGoalDone('b', '2026-10-20'),
      );
      raw = GoalWidgetQueue.append(
        raw,
        const PendingGoalDone('a', '2026-10-20'),
      );
      expect(raw, 'a|2026-10-20;b|2026-10-20');
      expect(GoalWidgetQueue.parse(raw), hasLength(2));
    });

    test('the queue stays bounded (oldest dropped)', () {
      String? raw;
      for (var i = 0; i < GoalWidgetQueue.maxEntries + 20; i++) {
        raw = GoalWidgetQueue.append(raw, PendingGoalDone('g$i', '2026-10-20'));
      }
      final q = GoalWidgetQueue.parse(raw);
      expect(q, hasLength(GoalWidgetQueue.maxEntries));
      expect(q.first.goalId, 'g20');
      expect(q.last.goalId, 'g${GoalWidgetQueue.maxEntries + 19}');
    });

    test('applyTap queues the id and updates the display', () {
      final data = build([
        manual('a', done: [19]),
        manual('b'),
      ]).encode();
      final r = GoalWidgetQueue.applyTap(
        dataJson: data,
        queueRaw: null,
        goalId: 'a',
        today: dayKey,
      );
      expect(r.changed, isTrue);
      expect(r.queue, 'a|$dayKey');
      expect(GoalWidgetData.decode(r.data)!.doneCount, 1);
      // A second tap on the same (now done) goal changes nothing.
      final again = GoalWidgetQueue.applyTap(
        dataJson: r.data,
        queueRaw: r.queue,
        goalId: 'a',
        today: dayKey,
      );
      expect(again.changed, isFalse);
      expect(again.queue, r.queue);
    });

    test('applyTap ignores stale days, unknown ids and missing data', () {
      final data = build([manual('a')]).encode();
      expect(
        GoalWidgetQueue.applyTap(
          dataJson: data,
          queueRaw: null,
          goalId: 'a',
          today: '2026-10-21',
        ).changed,
        isFalse,
      );
      expect(
        GoalWidgetQueue.applyTap(
          dataJson: data,
          queueRaw: null,
          goalId: 'zzz',
          today: dayKey,
        ).changed,
        isFalse,
      );
      expect(
        GoalWidgetQueue.applyTap(
          dataJson: null,
          queueRaw: 'x|2026-10-20',
          goalId: 'a',
          today: dayKey,
        ).queue,
        'x|2026-10-20',
      );
    });

    test('applyTap never queues an auto goal', () {
      final auto = GoalModel(
        id: 'm',
        title: 'ماصرفش',
        money: GoalMoneyKind.avoidSpending,
        createdAt: DateTime(2026, 10, 10),
      );
      final data = build(
        [auto],
        status: (_) => const GoalAutoStatus(GoalAutoState.broken, 'x'),
      ).encode();
      final r = GoalWidgetQueue.applyTap(
        dataJson: data,
        queueRaw: null,
        goalId: 'm',
        today: dayKey,
      );
      expect(r.changed, isFalse);
      expect(r.queue, '');
    });
  });
}
