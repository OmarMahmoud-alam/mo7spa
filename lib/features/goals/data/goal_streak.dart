/// Pure-Dart streak logic for goals (no Flutter, no I/O).
///
/// Everything is computed from yyyy-mm-dd keys taken from *local calendar
/// components* and converted to whole day numbers via UTC, so daylight-saving
/// shifts and the device time zone can never move a day. Weeks start on
/// Saturday, like the rest of the app.
library;

/// How a goal is scheduled.
enum GoalScheduleKind { daily, weekdays, timesPerWeek }

/// Optional link to the user's money (auto-tracked from transactions).
enum GoalMoneyKind {
  /// A normal manual goal.
  none,

  /// "ماصرفش على <تصنيف>": a day is done when nothing was spent there.
  avoidSpending,

  /// "أصرف أقل من X على <تصنيف>" per week / month.
  spendLimit,

  /// "أحوش X" per week / month.
  saveAmount,
}

/// Period of [GoalMoneyKind.spendLimit] / [GoalMoneyKind.saveAmount] goals.
enum GoalPeriod { week, month }

/// What one step of a streak is.
enum GoalStreakUnit { day, week, month }

/// State of one calendar day for a goal.
enum GoalDayState {
  /// Marked done.
  done,

  /// A scheduled day that was missed but forgiven by the weekly grace day.
  grace,

  /// A scheduled day that was missed and broke the streak.
  missed,

  /// Not a scheduled day (or before the goal existed).
  unscheduled,

  /// Today, scheduled, not done yet (does not break anything).
  pending,

  /// Weekly-target goals: an ordinary day that is simply not done.
  open,

  /// After today.
  future,

  /// After the goal's deadline.
  afterEnd,
}

class GoalProgress {
  /// Days (daily/weekdays goals) or weeks (times-per-week goals).
  final int current;
  final int longest;

  /// Best streak among runs that already ended (excludes the active one).
  final int previousBest;

  /// State per day key, from the first day the goal cares about to today
  /// (or the deadline).
  final Map<String, GoalDayState> days;
  final String todayKey;
  final bool weekly;
  final bool scheduledToday;
  final bool doneToday;

  /// Weekly goals: days done in the current week, the target, and whether the
  /// target is already met this week.
  final int weekDone;
  final int weekTarget;
  final int daysLeftInWeek; // including today
  final bool weekMet;

  final int doneCount;
  final int scheduledCount; // daily/weekdays only
  final int metWeeks; // weekly only

  /// Days until the deadline (0 = last day); null without a deadline.
  final int? daysLeft;
  final bool finished;
  final bool hasHistory;
  final String? endKey;
  final GoalStreakUnit? _unit;

  const GoalProgress({
    required this.current,
    required this.longest,
    required this.previousBest,
    required this.days,
    required this.todayKey,
    required this.weekly,
    required this.scheduledToday,
    required this.doneToday,
    required this.weekDone,
    required this.weekTarget,
    required this.daysLeftInWeek,
    required this.weekMet,
    required this.doneCount,
    required this.scheduledCount,
    required this.metWeeks,
    required this.daysLeft,
    required this.finished,
    required this.hasHistory,
    this.endKey,
    GoalStreakUnit? unit,
  }) : _unit = unit;

  /// Unit of [current] / [longest]: days, weeks or months.
  GoalStreakUnit get unit =>
      _unit ?? (weekly ? GoalStreakUnit.week : GoalStreakUnit.day);

  int get weekRemaining =>
      weekTarget - weekDone < 0 ? 0 : weekTarget - weekDone;

  /// A streak that today's check would extend or save.
  bool get atRisk => current > 0 && !finished && !_satisfiedToday;

  bool get _satisfiedToday => weekly ? weekMet : doneToday;

  GoalDayState stateOn(DateTime d) {
    final key = GoalStreak.keyOf(d);
    final known = days[key];
    if (known != null) return known;
    if (endKey != null && key.compareTo(endKey!) > 0) {
      return key.compareTo(todayKey) > 0
          ? GoalDayState.future
          : GoalDayState.afterEnd;
    }
    if (key.compareTo(todayKey) > 0) return GoalDayState.future;
    return GoalDayState.unscheduled;
  }
}

class GoalStreak {
  GoalStreak._();

  static String keyOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Local midnight of [key], or null when malformed.
  static DateTime? parseKey(String key) {
    final p = _parts(key);
    return p == null ? null : DateTime(p[0], p[1], p[2]);
  }

  static List<int>? _parts(String key) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(key);
    if (m == null) return null;
    final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
    final back = DateTime.utc(y, mo, d);
    if (back.year != y || back.month != mo || back.day != d) return null;
    return [y, mo, d];
  }

  static int _num(int y, int m, int d) =>
      DateTime.utc(y, m, d).difference(DateTime.utc(1970)).inDays;

  static int? numOfKey(String key) {
    final p = _parts(key);
    return p == null ? null : _num(p[0], p[1], p[2]);
  }

  static int numOf(DateTime d) => _num(d.year, d.month, d.day);

  static String keyOfNum(int n) =>
      keyOf(DateTime.utc(1970).add(Duration(days: n)));

  /// 1 = Monday ... 7 = Sunday.
  static int weekdayOfNum(int n) =>
      DateTime.utc(1970).add(Duration(days: n)).weekday;

  // 1970-01-03 (day 2) was a Saturday.
  static int weekOf(int n) => ((n - 2) / 7).floor();
  static int weekStart(int week) => 2 + 7 * week;

  /// Day-of-week index in a Saturday-first week (Saturday = 0 ... Friday = 6).
  static int saturdayIndex(DateTime d) => (d.weekday - 6) % 7;

  static GoalProgress analyze({
    required Set<String> done,
    GoalScheduleKind kind = GoalScheduleKind.daily,
    Set<int> weekdays = const {},
    int timesPerWeek = 1,
    bool grace = true,
    required DateTime createdAt,
    required DateTime today,
    String? endKey,
  }) {
    final todayN = numOf(today);
    final createdN = numOf(createdAt);
    final endN = endKey == null ? null : numOfKey(endKey);
    final lastN = endN != null && endN < todayN ? endN : todayN;
    final finished = endN != null && todayN > endN;
    final weekly = kind == GoalScheduleKind.timesPerWeek;
    final target = timesPerWeek.clamp(1, 7);
    final allDays = kind == GoalScheduleKind.daily || weekdays.isEmpty;

    final doneNums = <int>{};
    for (final k in done) {
      final n = numOfKey(k);
      if (n != null && n <= lastN) doneNums.add(n);
    }

    final todayKey = keyOf(today);
    final w0 = weekOf(todayN);
    var weekDone = 0;
    for (final n in doneNums) {
      if (weekOf(n) == w0) weekDone++;
    }
    final inWeekLeft = weekStart(w0) + 6 - todayN + 1;
    final daysLeft = endN == null || finished ? null : endN - todayN;

    GoalProgress empty() => GoalProgress(
      current: 0,
      longest: 0,
      previousBest: 0,
      days: const {},
      todayKey: todayKey,
      weekly: weekly,
      scheduledToday: false,
      doneToday: false,
      weekDone: weekDone,
      weekTarget: target,
      daysLeftInWeek: inWeekLeft,
      weekMet: false,
      doneCount: 0,
      scheduledCount: 0,
      metWeeks: 0,
      daysLeft: daysLeft,
      finished: finished,
      hasHistory: false,
      endKey: endKey,
    );

    var start = createdN;
    for (final n in doneNums) {
      if (n < start) start = n;
    }
    if (start > lastN) return empty();

    bool scheduled(int n) {
      if (n < createdN) return false;
      return allDays || weekdays.contains(weekdayOfNum(n));
    }

    final days = <String, GoalDayState>{};
    var run = 0, longest = 0, endedBest = 0, scheduledCount = 0, metWeeks = 0;
    final doneToday = doneNums.contains(todayN);

    if (!weekly) {
      final graceUsedWeeks = <int>{};
      for (var n = start; n <= lastN; n++) {
        final key = keyOfNum(n);
        if (doneNums.contains(n)) {
          days[key] = GoalDayState.done;
          if (scheduled(n)) scheduledCount++;
          run++;
          if (run > longest) longest = run;
        } else if (!scheduled(n)) {
          days[key] = GoalDayState.unscheduled;
        } else if (n == todayN) {
          days[key] = GoalDayState.pending;
          scheduledCount++;
        } else {
          scheduledCount++;
          final w = weekOf(n);
          if (grace && graceUsedWeeks.add(w)) {
            days[key] = GoalDayState.grace;
          } else {
            days[key] = GoalDayState.missed;
            if (run > endedBest) endedBest = run;
            run = 0;
          }
        }
      }
    } else {
      for (var n = start; n <= lastN; n++) {
        days[keyOfNum(n)] = doneNums.contains(n)
            ? GoalDayState.done
            : n == todayN
            ? GoalDayState.pending
            : n < createdN
            ? GoalDayState.unscheduled
            : GoalDayState.open;
      }
      final lastWeek = weekOf(lastN);
      for (var w = weekOf(start); w <= lastWeek; w++) {
        final ws = weekStart(w), we = ws + 6;
        var count = 0;
        for (final n in doneNums) {
          if (n >= ws && n <= we) count++;
        }
        var required = target;
        if (endN != null && endN < we) {
          final from = ws > createdN ? ws : createdN;
          final avail = endN - from + 1;
          if (avail <= 0) continue;
          if (avail < required) required = avail;
        }
        final inProgress = w == weekOf(todayN) && !finished;
        final firstPartial = w == weekOf(createdN) && createdN > ws;
        if (count >= required) {
          run++;
          metWeeks++;
          if (run > longest) longest = run;
        } else if (inProgress || firstPartial) {
          // Not decided yet / partial first week: neither counts nor breaks.
        } else {
          if (run > endedBest) endedBest = run;
          run = 0;
        }
      }
    }

    final weekMet = weekly && weekDone >= target;
    return GoalProgress(
      current: run,
      longest: longest,
      previousBest: endedBest,
      days: days,
      todayKey: todayKey,
      weekly: weekly,
      scheduledToday: !finished && (weekly || scheduled(todayN)),
      doneToday: doneToday,
      weekDone: weekDone,
      weekTarget: target,
      daysLeftInWeek: inWeekLeft,
      weekMet: weekMet,
      doneCount: doneNums.length,
      scheduledCount: scheduledCount,
      metWeeks: metWeeks,
      daysLeft: daysLeft,
      finished: finished,
      hasHistory: doneNums.isNotEmpty,
      endKey: endKey,
    );
  }
}
