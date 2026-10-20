import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

class PlannedGoalNotification {
  /// 0 .. [GoalNotificationPlan.days]*2 - 1; even = reminder, odd = evening.
  final int slot;
  final DateTime at;
  final String title;
  final String body;

  const PlannedGoalNotification(this.slot, this.at, this.title, this.body);
}

/// Decides which notifications a goal needs for the coming days. Pure Dart:
/// the service only schedules what this returns.
class GoalNotificationPlan {
  GoalNotificationPlan._();

  /// How many days ahead are scheduled (re-planned on start and on changes).
  static const days = 7;
  static const eveningMinutes = 21 * 60;

  /// [auto] is the evaluation of a money goal; manual goals ignore it.
  static List<PlannedGoalNotification> build(
    GoalModel g,
    DateTime now, {
    GoalAutoResult? auto,
  }) {
    final reminder = g.reminderMinutes;
    if (reminder == null || g.archived) return const [];
    final today = DateTime(now.year, now.month, now.day);
    final p = auto?.progress ?? g.progress(today);
    if (p.finished) return const [];
    if (g.isPeriodMoney) return _periodPlan(g, now, today, reminder, p, auto);
    final avoid = g.money == GoalMoneyKind.avoidSpending;
    final dirtyToday = auto?.status?.state == GoalAutoState.broken;
    final endN = g.endDate == null ? null : GoalStreak.numOfKey(g.endDate!);
    final todayN = GoalStreak.numOf(today);
    final weekdays = g.weekdays.toSet();
    final out = <PlannedGoalNotification>[];

    for (var off = 0; off < days; off++) {
      final day = DateTime(today.year, today.month, today.day + off);
      final n = todayN + off;
      if (endN != null && n > endN) break;

      if (g.weekly) {
        if (n < GoalStreak.numOf(g.createdAt)) continue;
        // Week target already met: stop for the rest of that week.
        if (GoalStreak.weekOf(n) == GoalStreak.weekOf(todayN) && p.weekMet) {
          continue;
        }
      } else {
        final all = g.kind == GoalScheduleKind.daily || weekdays.isEmpty;
        if (!all && !weekdays.contains(day.weekday)) continue;
      }
      if (avoid) {
        // "Done today" only means clean so far; a spent day has nothing to ask.
        if (off == 0 && dirtyToday && !g.weekly) continue;
      } else if (off == 0 && p.doneToday) {
        continue;
      }

      final left = endN == null ? null : endN - n;
      final title = '${g.emoji} ${g.title}';
      final body = avoid
          ? _avoidBody(g, p, off, day, left)
          : _body(g, p, off, day, left);
      final at = DateTime(day.year, day.month, day.day, 0, reminder);
      if (at.isAfter(now)) {
        out.add(PlannedGoalNotification(off * 2, at, title, body));
      }

      if (reminder < eveningMinutes - 60) {
        final eve = DateTime(day.year, day.month, day.day, 0, eveningMinutes);
        if (eve.isAfter(now)) {
          out.add(
            PlannedGoalNotification(
              off * 2 + 1,
              eve,
              title,
              avoid ? _avoidEvening(g, p, off) : _evening(g, p, off, day),
            ),
          );
        }
      }
    }
    return out;
  }

  static String _cat(GoalModel g) => g.categoryName ?? 'التصنيف';

  static String _avoidBody(
    GoalModel g,
    GoalProgress p,
    int off,
    DateTime day,
    int? left,
  ) {
    final seed = '${g.id}${GoalStreak.keyOf(day)}';
    final cat = _cat(g);
    if (left != null && left <= 1) {
      return left == 0
          ? 'آخر يوم في هدفك! عدّيه من غير $cat 💪'
          : 'خلاص قربت! فاضل يوم واحد بعد النهارده 🔥';
    }
    final pool = <String>[
      'النهارده من غير $cat — إنت قدها 💪',
      'ماتصرفش على $cat النهارده وكمّل السلسلة 🔥',
    ];
    if (off == 0 && p.current >= 2) {
      pool.add('بقالك ${GoalText.days(p.current)} من غير $cat 🔥 كمّل');
    }
    final why = g.why?.trim();
    if (why != null && why.isNotEmpty) pool.add('فاكر ليه بدأت؟ $why');
    return GoalText.oneOf(pool, seed);
  }

  /// Evening copy for avoid goals. Notifications are planned ahead, so only
  /// today's can state that the day is clean; later ones are conditional.
  static String _avoidEvening(GoalModel g, GoalProgress p, int off) {
    final cat = _cat(g);
    if (off == 0) {
      final streak = p.current >= 2
          ? ' • سلسلة ${GoalText.days(p.current)} 🔥'
          : '';
      return 'النهارده عدّى من غير $cat 👏$streak';
    }
    return 'لو كملت النهارده من غير $cat، يوم كمان في سلسلتك 👏';
  }

  /// Limit / saving goals: a nudge in the middle of the period (and, for
  /// saving, on its last day) with what is left.
  static List<PlannedGoalNotification> _periodPlan(
    GoalModel g,
    DateTime now,
    DateTime today,
    int reminder,
    GoalProgress p,
    GoalAutoResult? auto,
  ) {
    final out = <PlannedGoalNotification>[];
    final todayN = GoalStreak.numOf(today);
    final endN = g.endDate == null ? null : GoalStreak.numOfKey(g.endDate!);
    final createdN = GoalStreak.numOf(g.createdAt);
    final save = g.money == GoalMoneyKind.saveAmount;
    final (curS, _) = GoalMoneyEvaluator.periodBounds(g.period, todayN);
    final title = '${g.emoji} ${g.title}';
    final per = g.period == GoalPeriod.month ? 'الشهر' : 'الأسبوع';

    for (var off = 0; off < days; off++) {
      final n = todayN + off;
      if (endN != null && n > endN) break;
      if (n < createdN) continue;
      final (ps, pe) = GoalMoneyEvaluator.periodBounds(g.period, n);
      final last = endN != null && endN < pe ? endN : pe;
      final mid = ps + (g.period == GoalPeriod.month ? 14 : 3);
      final isMid = n == mid;
      final isLast = save && n == last && last != mid;
      if (!isMid && !isLast) continue;

      final sameAsNow = ps == curS && auto != null;
      final day = DateTime(today.year, today.month, today.day + off);
      final at = DateTime(day.year, day.month, day.day, 0, reminder);
      if (!at.isAfter(now)) continue;

      String body;
      if (save) {
        if (sameAsNow) {
          final left = auto.target - auto.value;
          if (left <= 0) continue;
          body = isLast
              ? 'آخر يوم في $per! فاضلك ${GoalText.money(left)} عشان تكمّل هدف التحويش 💰'
              : 'نص $per عدّى — فاضلك ${GoalText.money(left)} عشان تحوّش هدفك 💰';
        } else {
          body =
              'افتكر هدفك: تحوّش ${GoalText.money(g.amountCents)} $per ده 💰';
        }
      } else {
        if (sameAsNow) {
          final left = auto.target - auto.value;
          body = left < 0
              ? 'عديت حدّك على ${_cat(g)} بـ ${GoalText.money(-left)} — كمّل بحذر'
              : 'صرفت ${GoalText.money(auto.value)} من ${GoalText.money(auto.target)} '
                    'على ${_cat(g)} • فاضلك ${GoalText.money(left)}';
        } else {
          body =
              'افتكر حدّك: أقل من ${GoalText.money(g.amountCents)} على ${_cat(g)} $per ده';
        }
      }
      out.add(PlannedGoalNotification(off * 2, at, title, body));
    }
    return out;
  }

  static String _evening(GoalModel g, GoalProgress p, int off, DateTime day) {
    const base = 'لسه فيه وقت — 5 دقايق بس';
    if (g.weekly) {
      final (rem, _) = _weekLeft(g, p, day);
      return '$base • فاضلك ${GoalText.times(rem)}';
    }
    if (off == 0 && p.current >= 2) {
      return '$base 🔥 سلسلة ${GoalText.days(p.current)} مستنياك';
    }
    return base;
  }

  /// (times still needed, days left in that week including [day]).
  static (int, int) _weekLeft(GoalModel g, GoalProgress p, DateTime day) {
    final todayN = GoalStreak.numOfKey(p.todayKey)!;
    final sameWeek =
        GoalStreak.weekOf(GoalStreak.numOf(day)) == GoalStreak.weekOf(todayN);
    final rem = sameWeek ? p.weekRemaining : g.timesPerWeek;
    final idx = GoalStreak.saturdayIndex(day);
    return (rem < 1 ? 1 : rem, 7 - idx);
  }

  static String _body(
    GoalModel g,
    GoalProgress p,
    int off,
    DateTime day,
    int? left,
  ) {
    final seed = '${g.id}${GoalStreak.keyOf(day)}';
    final pool = <String>[];

    if (left != null && left <= 2) {
      pool.add(switch (left) {
        0 => 'آخر يوم في هدفك! خلّصها بقوة 💪',
        1 => 'خلاص قربت! فاضل يوم واحد بعد النهارده 🔥',
        _ => 'خلاص قربت! فاضل يومين بعد النهارده 💫',
      });
      return GoalText.oneOf(pool, seed);
    }

    final why = g.why?.trim();
    final hasWhy = why != null && why.isNotEmpty;

    if (g.weekly) {
      final (rem, daysLeft) = _weekLeft(g, p, day);
      final dl = daysLeft == 1
          ? 'والأسبوع فاضل فيه يوم'
          : 'والأسبوع فاضل فيه ${GoalText.days(daysLeft)}';
      pool.addAll([
        'فاضلك ${GoalText.times(rem)} $dl',
        'ينفع النهارده يكون واحدة من ال${GoalText.times(rem)} الباقيين 💪',
      ]);
      if (p.current > 0 && off == 0) {
        pool.add('${GoalText.weeks(p.current)} ورا بعض 🔥 ماتقطعهاش');
      }
    } else if (!p.hasHistory) {
      pool.addAll([
        'ابدأ النهارده — أول يوم هو أصعب يوم 🌱',
        'يلا نبدأ السلسلة! يوم واحد بس النهارده',
        'أول خطوة النهارده، وبعدها الباقي أسهل 💫',
      ]);
    } else if (off <= 1 && p.current > 0 && (off == 0 || p.doneToday)) {
      final c = p.current;
      pool.addAll([
        'بقالك ${GoalText.days(c)} 🔥 ماتقطعهاش النهارده',
        '${GoalText.days(c)} ورا بعض! النهارده بيزود الرقم 💪',
        'سلسلة ${GoalText.days(c)} مستنياك — دقيقة وتخلّص 🔥',
      ]);
    } else if (p.current == 0 && p.longest > 0) {
      pool.addAll([
        'عادي، المهم ترجع النهارده — أطول سلسلة ليك كانت ${GoalText.days(p.longest)}',
        'وقعت؟ عادي. ابدأ من جديد النهارده 💪',
      ]);
    } else {
      pool.addAll([
        'النهارده فرصة جديدة تكمّل 💫',
        'خطوة صغيرة النهارده وخلاص',
      ]);
    }
    if (hasWhy) {
      pool.add(why);
      pool.add('فاكر ليه بدأت؟ $why');
    }
    return GoalText.oneOf(pool, seed);
  }
}
