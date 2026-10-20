import 'package:flutter/material.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

/// Small helpers for labels shown by the goals screens.
class GoalUi {
  GoalUi._();

  static const emojis = [
    '🎯',
    '💪',
    '📖',
    '🕌',
    '💧',
    '🏃',
    '🧘',
    '😴',
    '🥗',
    '✍️',
    '💻',
    '🌱',
    '📞',
    '🚭',
    '💰',
    '🎨',
  ];

  /// Saturday-first week: DateTime.weekday values with their names.
  static const weekdaysSatFirst = <(int, String)>[
    (6, 'السبت'),
    (7, 'الأحد'),
    (1, 'الإتنين'),
    (2, 'التلات'),
    (3, 'الأربع'),
    (4, 'الخميس'),
    (5, 'الجمعة'),
  ];

  static const weekdayInitials = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];

  static String time(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final suffix = h >= 12 ? 'م' : 'ص';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${m.toString().padLeft(2, '0')} $suffix';
  }

  static String scheduleLabel(GoalModel g) {
    final per = g.period == GoalPeriod.month ? 'الشهر' : 'الأسبوع';
    switch (g.money) {
      case GoalMoneyKind.spendLimit:
        return 'أقل من ${GoalText.money(g.amountCents)} على '
            '${g.categoryName ?? 'التصنيف'} في $per';
      case GoalMoneyKind.saveAmount:
        return '${GoalText.money(g.amountCents)} في $per';
      case GoalMoneyKind.avoidSpending:
        return 'من غير ${g.categoryName ?? 'التصنيف'} • ${_schedule(g)}';
      case GoalMoneyKind.none:
        return _schedule(g);
    }
  }

  static String _schedule(GoalModel g) {
    switch (g.kind) {
      case GoalScheduleKind.daily:
        return 'كل يوم';
      case GoalScheduleKind.timesPerWeek:
        return '${GoalText.times(g.timesPerWeek)} في الأسبوع';
      case GoalScheduleKind.weekdays:
        if (g.weekdays.isEmpty || g.weekdays.length == 7) return 'كل يوم';
        final names = [
          for (final (d, n) in weekdaysSatFirst)
            if (g.weekdays.contains(d)) n,
        ];
        return names.join('، ');
    }
  }

  /// "فاضل 12 يوم" / "آخر يوم"; null without a deadline.
  static String? deadlineLabel(GoalProgress p) {
    final left = p.daysLeft;
    if (left == null) return null;
    return left == 0 ? 'آخر يوم' : 'فاضل ${GoalText.days(left)}';
  }

  /// One line under the title on cards.
  static String subtitle(GoalModel g, GoalProgress p) {
    final parts = <String>[];
    if (p.current > 0) {
      parts.add('🔥 ${GoalText.unitCount(p.unit, p.current)}');
    } else {
      parts.add(p.hasHistory ? 'ابدأ سلسلة جديدة' : 'ابدأ النهارده');
    }
    if (g.weekly) {
      parts.add(
        p.weekMet
            ? 'الأسبوع ده: ${p.weekDone} من ${p.weekTarget} ✅'
            : 'الأسبوع ده: ${p.weekDone} من ${p.weekTarget} • فاضل ${GoalText.times(p.weekRemaining)}',
      );
    }
    final d = deadlineLabel(p);
    if (d != null) parts.add(d);
    return parts.join(' • ');
  }

  static Color statusColor(GoalAutoState s) => switch (s) {
    GoalAutoState.ok || GoalAutoState.met => const Color(0xFF1FA971),
    GoalAutoState.remaining => const Color(0xFFF2A93B),
    GoalAutoState.broken => const Color(0xFFE5645F),
  };

  static Color dayColor(GoalDayState s) => switch (s) {
    GoalDayState.done => const Color(0xFF1FA971),
    GoalDayState.grace => const Color(0xFFF2A93B),
    GoalDayState.missed => const Color(0xFFE5645F),
    _ => Colors.transparent,
  };
}
