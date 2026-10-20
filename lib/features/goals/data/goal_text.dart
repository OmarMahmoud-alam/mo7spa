import 'package:mo7spa/features/goals/data/models/goal_model.dart';

/// Egyptian-Arabic count phrases and picking helpers (pure Dart).
class GoalText {
  GoalText._();

  static String days(int n) => switch (n) {
    1 => 'يوم',
    2 => 'يومين',
    >= 3 && <= 10 => '$n أيام',
    _ => '$n يوم',
  };

  static String weeks(int n) => switch (n) {
    1 => 'أسبوع',
    2 => 'أسبوعين',
    >= 3 && <= 10 => '$n أسابيع',
    _ => '$n أسبوع',
  };

  static String times(int n) => switch (n) {
    1 => 'مرة',
    2 => 'مرتين',
    >= 3 && <= 10 => '$n مرات',
    _ => '$n مرة',
  };

  static String months(int n) => switch (n) {
    1 => 'شهر',
    2 => 'شهرين',
    >= 3 && <= 10 => '$n شهور',
    _ => '$n شهر',
  };

  /// "12 يوم" or "4 أسابيع" depending on the goal's streak unit.
  static String streak(bool weekly, int n) => weekly ? weeks(n) : days(n);

  /// Like [streak] but also knows months.
  static String unitCount(GoalStreakUnit unit, int n) => switch (unit) {
    GoalStreakUnit.day => days(n),
    GoalStreakUnit.week => weeks(n),
    GoalStreakUnit.month => months(n),
  };

  /// "500" / "1,250" / "99.50" from cents, with the currency.
  static String money(int cents) {
    final whole = cents ~/ 100, rest = cents % 100;
    final digits = whole.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    final frac = rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}';
    return '${cents < 0 ? '-' : ''}$buf$frac ج.م';
  }

  /// Generated name for a money goal, e.g. "ماصرفش على أكل برة".
  static String moneyTitle(GoalModel g) {
    final cat = g.categoryName ?? 'التصنيف';
    final per = g.period == GoalPeriod.month ? 'الشهر' : 'الأسبوع';
    return switch (g.money) {
      GoalMoneyKind.none => g.title,
      GoalMoneyKind.avoidSpending => 'ماصرفش على $cat',
      GoalMoneyKind.spendLimit =>
        'أصرف أقل من ${money(g.amountCents)} على $cat في $per',
      GoalMoneyKind.saveAmount =>
        'أحوش ${money(g.amountCents)} في $per'
            '${g.poolName == null ? '' : ' في ${g.poolName}'}',
    };
  }

  /// Stable pseudo-random index so the same goal+day always gets the same copy.
  static int pick(String seed, int length) {
    var h = 0x811c9dc5;
    for (final c in seed.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h % length;
  }

  static T oneOf<T>(List<T> items, String seed) =>
      items[pick(seed, items.length)];
}

/// Milestones and celebration copy.
class GoalCelebration {
  final String emoji;
  final String title;
  final String message;
  final int count;
  final bool weekly;
  final bool isRecord;
  final GoalStreakUnit unit;

  const GoalCelebration({
    required this.emoji,
    required this.title,
    required this.message,
    required this.count,
    required this.weekly,
    required this.isRecord,
    GoalStreakUnit? unit,
  }) : unit = unit ?? (weekly ? GoalStreakUnit.week : GoalStreakUnit.day);

  static const dayMilestones = [3, 7, 14, 21, 30, 60, 100, 200, 365];
  static const weekMilestones = [2, 4, 8, 12, 26, 52];
  static const monthMilestones = [1, 3, 6, 12];

  static List<int> milestonesOf(GoalStreakUnit unit) => switch (unit) {
    GoalStreakUnit.day => dayMilestones,
    GoalStreakUnit.week => weekMilestones,
    GoalStreakUnit.month => monthMilestones,
  };

  /// A celebration for the change from [before] to [after], or null.
  /// Milestones win over "new personal best".
  static GoalCelebration? detect(
    GoalModel goal,
    GoalProgress before,
    GoalProgress after, {
    int seed = 0,
  }) {
    return detectCount(
      goal,
      before.current,
      before.previousBest,
      after.current,
      seed: seed,
    );
  }

  /// Same as [detect] from plain numbers (streak went [beforeCurrent] -> [n]).
  static GoalCelebration? detectCount(
    GoalModel goal,
    int beforeCurrent,
    int previousBest,
    int n, {
    int seed = 0,
  }) {
    if (n <= beforeCurrent) return null;
    final u = goal.unit;
    final weekly = u != GoalStreakUnit.day;
    final milestones = milestonesOf(u);
    final s = '${goal.id}$n$seed';
    final unit = GoalText.unitCount(u, n);
    if (milestones.contains(n)) {
      return GoalCelebration(
        emoji: u == GoalStreakUnit.month
            ? (n >= 12 ? '👑' : (n >= 6 ? '🏆' : '🔥'))
            : n >= 100
            ? '👑'
            : (n >= 30 ? '🏆' : '🔥'),
        title: '$unit ورا بعض!',
        message: GoalText.oneOf(_milestoneLines(n, u, unit), s),
        count: n,
        weekly: weekly,
        isRecord: false,
        unit: u,
      );
    }
    final minRecord = weekly ? 2 : 3;
    // The old best was set by an earlier, ended run and has just been beaten.
    if (previousBest >= minRecord &&
        beforeCurrent <= previousBest &&
        n > previousBest) {
      return GoalCelebration(
        emoji: '🏅',
        title: 'رقم قياسي جديد!',
        message: GoalText.oneOf([
          'كسرت أطول سلسلة ليك — $unit! محدش قدك 💪',
          '$unit أحسن من أي مرة قبل كده. كمّل!',
          'رقمك القياسي اتكسر: $unit 🔥 فخور بيك',
        ], s),
        count: n,
        weekly: weekly,
        isRecord: true,
        unit: u,
      );
    }
    return null;
  }

  static List<String> _milestoneLines(int n, GoalStreakUnit u, String unit) {
    final weekly = u == GoalStreakUnit.week;
    if (u == GoalStreakUnit.month) {
      return n >= 12
          ? [
              'سنة كاملة! $unit ورا بعض. ده مبقاش هدف، ده أسلوب حياة 👑',
              '$unit من الالتزام بفلوسك — تستاهل كل تقدير 🏆',
            ]
          : [
              'بداية جامدة! $unit ورا بعض وإنت ماشي على خطتك 🔥',
              'برافو! $unit من الانضباط المالي، كمّل 💪',
              '$unit ورا بعض… فلوسك بتتعامل صح 🌟',
            ];
    }
    if (n >= 100 && !weekly || n >= 26 && weekly) {
      return [
        'أسطورة! $unit من غير ما تقطع. ده مبقاش عادة، ده أسلوب حياة 👑',
        '$unit! قليلين أوي اللي يوصلوا هنا. تستاهل كل تقدير 🌟',
        'مش مصدق! $unit… إنت بتبني حاجة كبيرة بجد 🏆',
      ];
    }
    if (n >= 21 && !weekly || n >= 8 && weekly) {
      return [
        'ثبّتّها! $unit والعادة بقت جزء منك 💪',
        '$unit من الالتزام — الاستمرار هو السر الحقيقي 🔥',
        'برافو عليك! $unit ورا بعض، كمّل على نفس الطريق 🌟',
      ];
    }
    return [
      'بداية جامدة! $unit، والرحلة لسه في أولها 🔥',
      'حلو أوي! $unit ورا بعض. خليك مكمّل 💫',
      'شغل عالي! $unit… خطوة ورا خطوة 🌱',
    ];
  }

  /// Summary shown when a goal reaches its deadline.
  static GoalCelebration finish(
    GoalModel goal,
    GoalProgress p, {
    int seed = 0,
  }) {
    final weekly = goal.unit != GoalStreakUnit.day;
    final u = goal.unit;
    final body = goal.isAuto
        ? 'نجحت في ${GoalText.unitCount(u, u == GoalStreakUnit.day ? p.doneCount : p.metWeeks)} 🔥 '
              'وأطول سلسلة ${GoalText.unitCount(u, p.longest)}'
        : weekly
        ? 'عملتها ${GoalText.times(p.doneCount)} في الفترة دي 🔥 '
              'وأطول سلسلة ${GoalText.weeks(p.longest)}'
        : 'عملتها ${p.doneCount} من ${GoalText.days(p.scheduledCount)} 🔥 '
              'وأطول سلسلة ${GoalText.days(p.longest)}';
    final intro = GoalText.oneOf(const [
      'خلصت الهدف! ',
      'وصلت للنهاية! ',
      'مبروك، خلّصتها! ',
    ], '${goal.id}$seed');
    return GoalCelebration(
      emoji: '🎉',
      title: 'خلصت "${goal.title}"',
      message: '$intro$body',
      count: p.longest,
      weekly: weekly,
      isRecord: false,
      unit: u,
    );
  }
}
