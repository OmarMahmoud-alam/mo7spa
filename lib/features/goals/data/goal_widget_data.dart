/// Pure data for the Android "أهدافي النهارده" home-screen widget: what is
/// serialized for the native side, and the queue of taps made on the widget
/// that the app merges into the goals the next time it runs. No Flutter, no
/// I/O, so it is unit-testable.
library;

import 'dart:convert';

import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

/// SharedPreferences keys shared with GoalsWidgetProvider.kt.
class GoalWidgetKeys {
  GoalWidgetKeys._();

  static const data = 'goals_widget_json';
  static const pending = 'goals_pending_done';
  static const androidProvider = 'GoalsWidgetProvider';
}

/// One goal row on the widget.
class GoalWidgetItem {
  final String id;
  final String emoji;
  final String title;
  final int streak;

  /// Manual: checked today. Auto: going fine so far / target met.
  final bool done;

  /// Auto money goal: shows [status] instead of a check button.
  final bool auto;
  final String? status;

  /// `ok` / `remaining` / `met` / `broken` (auto goals only).
  final String? statusState;

  const GoalWidgetItem({
    required this.id,
    required this.emoji,
    required this.title,
    required this.streak,
    required this.done,
    this.auto = false,
    this.status,
    this.statusState,
  });

  GoalWidgetItem copyWith({bool? done, int? streak}) => GoalWidgetItem(
    id: id,
    emoji: emoji,
    title: title,
    streak: streak ?? this.streak,
    done: done ?? this.done,
    auto: auto,
    status: status,
    statusState: statusState,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'emoji': emoji,
    'title': title,
    'streak': streak,
    'done': done,
    'auto': auto,
    'status': status,
    'state': statusState,
  };

  factory GoalWidgetItem.fromJson(Map<String, dynamic> j) => GoalWidgetItem(
    id: j['id'] as String,
    emoji: j['emoji'] as String? ?? '🎯',
    title: j['title'] as String? ?? '',
    streak: (j['streak'] as num?)?.toInt() ?? 0,
    done: j['done'] as bool? ?? false,
    auto: j['auto'] as bool? ?? false,
    status: j['status'] as String?,
    statusState: j['state'] as String?,
  );
}

/// What the widget shows for one day.
class GoalWidgetData {
  /// The day (yyyy-mm-dd) the data is for; the native side shows a "open the
  /// app" hint once the date has moved on.
  final String day;

  /// Goals due today (done first counted), including ones not shown.
  final int total;
  final int doneCount;

  /// The rows that fit on the widget (undone first).
  final List<GoalWidgetItem> items;

  const GoalWidgetData({
    required this.day,
    required this.total,
    required this.doneCount,
    required this.items,
  });

  static const maxItems = 4;

  String get header => '$doneCount من $total النهارده';

  /// Builds the data from today's due goals.
  /// [status] is the auto status of a goal (null for manual goals).
  static GoalWidgetData build({
    required String day,
    required List<GoalModel> due,
    required GoalProgress Function(GoalModel) progressOf,
    required GoalAutoStatus? Function(GoalModel) statusOf,
  }) {
    final all = <GoalWidgetItem>[];
    for (final g in due) {
      final p = progressOf(g);
      final st = g.isAuto ? statusOf(g) : null;
      final bool done;
      if (g.isAuto) {
        done =
            st != null &&
            (st.state == GoalAutoState.ok || st.state == GoalAutoState.met);
      } else {
        done = p.doneToday || (g.weekly && p.weekMet);
      }
      all.add(
        GoalWidgetItem(
          id: g.id,
          emoji: g.emoji,
          title: g.title,
          streak: p.current,
          done: done,
          auto: g.isAuto,
          status: st?.text,
          statusState: st?.state.name,
        ),
      );
    }
    final doneCount = all.where((i) => i.done).length;
    final ordered = [...all.where((i) => !i.done), ...all.where((i) => i.done)];
    return GoalWidgetData(
      day: day,
      total: all.length,
      doneCount: doneCount,
      items: ordered.take(maxItems).toList(),
    );
  }

  /// Optimistic display of a tap on [goalId]'s check.
  GoalWidgetData markDone(String goalId) {
    var changed = false;
    final next = [
      for (final i in items)
        if (i.id == goalId && !i.auto && !i.done)
          () {
            changed = true;
            return i.copyWith(done: true, streak: i.streak + 1);
          }()
        else
          i,
    ];
    if (!changed) return this;
    return GoalWidgetData(
      day: day,
      total: total,
      doneCount: doneCount + 1,
      items: next,
    );
  }

  String encode() => jsonEncode({
    'day': day,
    'total': total,
    'done': doneCount,
    'header': header,
    'items': [for (final i in items) i.toJson()],
  });

  /// Null for missing or corrupt data.
  static GoalWidgetData? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return GoalWidgetData(
        day: j['day'] as String,
        total: (j['total'] as num).toInt(),
        doneCount: (j['done'] as num).toInt(),
        items: [
          for (final e in (j['items'] as List))
            GoalWidgetItem.fromJson(e as Map<String, dynamic>),
        ],
      );
    } catch (_) {
      return null;
    }
  }
}

/// A check tapped on the widget, waiting to be merged into the goals.
class PendingGoalDone {
  final String goalId;

  /// The day the tap was made (yyyy-mm-dd), so a tap just before midnight
  /// still lands on the right day.
  final String dayKey;

  const PendingGoalDone(this.goalId, this.dayKey);

  @override
  bool operator ==(Object other) =>
      other is PendingGoalDone &&
      other.goalId == goalId &&
      other.dayKey == dayKey;

  @override
  int get hashCode => Object.hash(goalId, dayKey);

  @override
  String toString() => '$goalId|$dayKey';
}

/// Queue stored as a single string: `id|yyyy-mm-dd;id|yyyy-mm-dd`.
class GoalWidgetQueue {
  GoalWidgetQueue._();

  static const maxEntries = 200;

  /// Parses the queue; malformed entries and duplicates are dropped.
  static List<PendingGoalDone> parse(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    final out = <PendingGoalDone>[];
    for (final part in raw.split(';')) {
      final bits = part.split('|');
      if (bits.length != 2) continue;
      final id = bits[0].trim(), day = bits[1].trim();
      if (id.isEmpty || GoalStreak.numOfKey(day) == null) continue;
      final e = PendingGoalDone(id, day);
      if (!out.contains(e)) out.add(e);
    }
    return out;
  }

  static String encode(Iterable<PendingGoalDone> entries) =>
      entries.map((e) => e.toString()).join(';');

  /// [raw] with [entry] added (no duplicate, bounded size).
  static String append(String? raw, PendingGoalDone entry) {
    final list = List<PendingGoalDone>.of(parse(raw));
    if (!list.contains(entry)) list.add(entry);
    final start = list.length > maxEntries ? list.length - maxEntries : 0;
    return encode(list.sublist(start));
  }

  /// A tap on [goalId]'s check at [today]: the new stored widget data and
  /// queue. Taps on unknown / auto / already done goals, or on stale data
  /// from another day, change nothing (`changed == false`).
  static ({String? data, String queue, bool changed}) applyTap({
    required String? dataJson,
    required String? queueRaw,
    required String goalId,
    required String today,
  }) {
    final data = GoalWidgetData.decode(dataJson);
    final unchanged = (data: dataJson, queue: queueRaw ?? '', changed: false);
    if (data == null || data.day != today) return unchanged;
    final next = data.markDone(goalId);
    if (identical(next, data)) return unchanged;
    return (
      data: next.encode(),
      queue: append(queueRaw, PendingGoalDone(goalId, today)),
      changed: true,
    );
  }
}
