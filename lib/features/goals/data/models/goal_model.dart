import 'package:equatable/equatable.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';

export 'package:mo7spa/features/goals/data/goal_streak.dart'
    show
        GoalScheduleKind,
        GoalProgress,
        GoalDayState,
        GoalMoneyKind,
        GoalPeriod,
        GoalStreakUnit;

/// A habit: each day is either done or not. Only consistency matters, so the
/// model holds no quantities.
class GoalModel extends Equatable {
  final String id;
  final String title;
  final String emoji;

  /// "ليه عايزه؟"
  final String? why;
  final GoalScheduleKind kind;

  /// DateTime.weekday values (1 = Monday ... 7 = Sunday) for
  /// [GoalScheduleKind.weekdays]; empty means every day.
  final List<int> weekdays;

  /// Target for [GoalScheduleKind.timesPerWeek] (1-6).
  final int timesPerWeek;

  /// Reminder time, minutes after midnight; null = no reminders.
  final int? reminderMinutes;
  final DateTime createdAt;
  final bool archived;

  /// Sorted yyyy-mm-dd keys of the days marked done.
  final List<String> completedDates;

  /// One forgiven missed day per Saturday-started week (daily/weekdays goals).
  final bool grace;

  /// Optional last day (yyyy-mm-dd). Null = open-ended.
  final String? endDate;

  /// The finish celebration was already shown for this deadline.
  final bool finishCelebrated;

  /// Money link; [GoalMoneyKind.none] = manual goal. Auto goals ignore
  /// [completedDates] and are evaluated from the transactions.
  final GoalMoneyKind money;

  /// Category watched by avoid / limit goals (name kept for labels).
  final String? categoryId;
  final String? categoryName;

  /// Spending limit or saving target per [period], in cents.
  final int amountCents;
  final GoalPeriod period;

  /// Saving goals: deposits into this pool count; null = income - expenses.
  final String? poolId;
  final String? poolName;

  /// Auto goals: the streak value already celebrated / acknowledged.
  final int lastStreak;

  const GoalModel({
    required this.id,
    required this.title,
    required this.createdAt,
    this.emoji = '🎯',
    this.why,
    this.kind = GoalScheduleKind.daily,
    this.weekdays = const [],
    this.timesPerWeek = 3,
    this.reminderMinutes,
    this.archived = false,
    this.completedDates = const [],
    this.grace = true,
    this.endDate,
    this.finishCelebrated = false,
    this.money = GoalMoneyKind.none,
    this.categoryId,
    this.categoryName,
    this.amountCents = 0,
    this.period = GoalPeriod.week,
    this.poolId,
    this.poolName,
    this.lastStreak = 0,
  });

  bool get weekly => kind == GoalScheduleKind.timesPerWeek;

  /// Evaluated from transactions instead of a manual check.
  bool get isAuto => money != GoalMoneyKind.none;

  /// Limit / saving goals count whole weeks or months.
  bool get isPeriodMoney =>
      money == GoalMoneyKind.spendLimit || money == GoalMoneyKind.saveAmount;

  /// What one step of the streak is for this goal.
  GoalStreakUnit get unit {
    if (isPeriodMoney) {
      return period == GoalPeriod.month
          ? GoalStreakUnit.month
          : GoalStreakUnit.week;
    }
    return weekly ? GoalStreakUnit.week : GoalStreakUnit.day;
  }

  Set<String> get doneSet => completedDates.toSet();

  bool isDone(DateTime day) => completedDates.contains(GoalStreak.keyOf(day));

  GoalProgress progress(DateTime today) => GoalStreak.analyze(
    done: doneSet,
    kind: kind,
    weekdays: weekdays.toSet(),
    timesPerWeek: timesPerWeek,
    grace: grace,
    createdAt: createdAt,
    today: today,
    endKey: endDate,
  );

  GoalModel withDone(DateTime day, bool done) {
    final key = GoalStreak.keyOf(day);
    final set = {...completedDates};
    done ? set.add(key) : set.remove(key);
    return copyWith(completedDates: set.toList()..sort());
  }

  GoalModel copyWith({
    String? title,
    String? emoji,
    String? why,
    bool clearWhy = false,
    GoalScheduleKind? kind,
    List<int>? weekdays,
    int? timesPerWeek,
    int? reminderMinutes,
    bool clearReminder = false,
    DateTime? createdAt,
    bool? archived,
    List<String>? completedDates,
    bool? grace,
    String? endDate,
    bool clearEndDate = false,
    bool? finishCelebrated,
    GoalMoneyKind? money,
    String? categoryId,
    String? categoryName,
    bool clearCategory = false,
    int? amountCents,
    GoalPeriod? period,
    String? poolId,
    String? poolName,
    bool clearPool = false,
    int? lastStreak,
  }) {
    return GoalModel(
      id: id,
      title: title ?? this.title,
      emoji: emoji ?? this.emoji,
      why: clearWhy ? null : (why ?? this.why),
      kind: kind ?? this.kind,
      weekdays: weekdays ?? this.weekdays,
      timesPerWeek: timesPerWeek ?? this.timesPerWeek,
      reminderMinutes: clearReminder
          ? null
          : (reminderMinutes ?? this.reminderMinutes),
      createdAt: createdAt ?? this.createdAt,
      archived: archived ?? this.archived,
      completedDates: completedDates ?? this.completedDates,
      grace: grace ?? this.grace,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      finishCelebrated: finishCelebrated ?? this.finishCelebrated,
      money: money ?? this.money,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      categoryName: clearCategory ? null : (categoryName ?? this.categoryName),
      amountCents: amountCents ?? this.amountCents,
      period: period ?? this.period,
      poolId: clearPool ? null : (poolId ?? this.poolId),
      poolName: clearPool ? null : (poolName ?? this.poolName),
      lastStreak: lastStreak ?? this.lastStreak,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    emoji,
    why,
    kind,
    weekdays,
    timesPerWeek,
    reminderMinutes,
    createdAt,
    archived,
    completedDates,
    grace,
    endDate,
    finishCelebrated,
    money,
    categoryId,
    categoryName,
    amountCents,
    period,
    poolId,
    poolName,
    lastStreak,
  ];

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String?;
    final weekdays = [
      for (final d in (json['weekdays'] as List? ?? const [])) d as int,
    ];
    return GoalModel(
      id: json['id'] as String,
      title: json['title'] as String,
      emoji: json['emoji'] as String? ?? '🎯',
      why: json['why'] as String?,
      kind: GoalScheduleKind.values.firstWhere(
        (k) => k.name == kindName,
        orElse: () => weekdays.isEmpty
            ? GoalScheduleKind.daily
            : GoalScheduleKind.weekdays,
      ),
      weekdays: weekdays,
      timesPerWeek: json['timesPerWeek'] as int? ?? 3,
      reminderMinutes: json['reminderMinutes'] as int?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      archived: json['archived'] as bool? ?? false,
      completedDates: [
        for (final d in (json['completedDates'] as List? ?? const []))
          d as String,
      ],
      grace: json['grace'] as bool? ?? true,
      endDate: json['endDate'] as String?,
      finishCelebrated: json['finishCelebrated'] as bool? ?? false,
      money: GoalMoneyKind.values.firstWhere(
        (m) => m.name == json['money'],
        orElse: () => GoalMoneyKind.none,
      ),
      categoryId: json['categoryId'] as String?,
      categoryName: json['categoryName'] as String?,
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      period: GoalPeriod.values.firstWhere(
        (m) => m.name == json['period'],
        orElse: () => GoalPeriod.week,
      ),
      poolId: json['poolId'] as String?,
      poolName: json['poolName'] as String?,
      lastStreak: (json['lastStreak'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'emoji': emoji,
    'why': why,
    'kind': kind.name,
    'weekdays': weekdays,
    'timesPerWeek': timesPerWeek,
    'reminderMinutes': reminderMinutes,
    'createdAt': createdAt.toIso8601String(),
    'archived': archived,
    'completedDates': completedDates,
    'grace': grace,
    'endDate': endDate,
    'finishCelebrated': finishCelebrated,
    'money': money.name,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'amountCents': amountCents,
    'period': period.name,
    'poolId': poolId,
    'poolName': poolName,
    'lastStreak': lastStreak,
  };
}

/// Hand-written adapter (JSON-like map) like the reminders one, so optional
/// fields can be added later without breaking existing boxes.
class GoalModelAdapter extends TypeAdapter<GoalModel> {
  @override
  final int typeId = AccountingHiveTypes.goal;

  @override
  GoalModel read(BinaryReader reader) {
    return GoalModel.fromJson(reader.readMap().cast<String, dynamic>());
  }

  @override
  void write(BinaryWriter writer, GoalModel obj) {
    writer.writeMap(obj.toJson());
  }
}
