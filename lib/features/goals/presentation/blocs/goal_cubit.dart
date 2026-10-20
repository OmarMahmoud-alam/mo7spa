import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_widget_data.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/data/repositories/goal_repository.dart';

/// What changed when a day was toggled; the UI uses it to celebrate.
class GoalToggle {
  final GoalModel goal;
  final GoalProgress before;
  final GoalProgress after;
  final GoalCelebration? celebration;

  const GoalToggle(this.goal, this.before, this.after, this.celebration);
}

/// All goals (active first, oldest first).
class GoalCubit extends Cubit<List<GoalModel>> {
  final GoalRepository _repo;
  final ReminderNotificationService? _notifications;
  final TransactionRepository? _txRepo;
  final CategoryRepository? _catRepo;
  final DateTime Function() _now;
  final Set<String> _finishClaimed = {};

  /// Evaluations of money goals, valid for one goal version on one day and
  /// one snapshot of the transactions ([refreshAuto] drops them).
  final Map<String, ({GoalModel goal, String day, GoalAutoResult result})>
  _auto = {};
  List<TransactionModel>? _txs;

  GoalCubit({
    required GoalRepository repo,
    ReminderNotificationService? notifications,
    TransactionRepository? transactionRepo,
    CategoryRepository? categoryRepo,
    DateTime Function()? now,
  }) : _repo = repo,
       _notifications = notifications,
       _txRepo = transactionRepo,
       _catRepo = categoryRepo,
       _now = now ?? DateTime.now,
       super(const []);

  DateTime get today {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  void load() {
    final all = _repo.getAll()
      ..sort((a, b) {
        if (a.archived != b.archived) return a.archived ? 1 : -1;
        return a.createdAt.compareTo(b.createdAt);
      });
    emit(all);
  }

  GoalModel? byId(String id) {
    for (final g in state) {
      if (g.id == id) return g;
    }
    return null;
  }

  /// Evaluation of a money goal at today; null for manual goals.
  GoalAutoResult? autoOf(GoalModel g) {
    if (!g.isAuto) return null;
    final day = GoalStreak.keyOf(today);
    final hit = _auto[g.id];
    if (hit != null && hit.goal == g && hit.day == day) return hit.result;
    final txs = _txs ??= _txRepo?.getAll() ?? const <TransactionModel>[];
    final subs = <String>{};
    final cat = g.categoryId == null ? null : _catRepo?.get(g.categoryId!);
    if (cat != null) subs.addAll(cat.subCategories.map((e) => e.id));
    final r = GoalMoneyEvaluator.evaluate(
      goal: g,
      transactions: txs,
      subCategoryIds: subs,
      today: today,
    );
    _auto[g.id] = (goal: g, day: day, result: r);
    return r;
  }

  /// Progress of any goal (manual or money).
  GoalProgress progressOf(GoalModel g) =>
      autoOf(g)?.progress ?? g.progress(today);

  /// Status chip of a money goal (null for manual goals or nothing to say).
  GoalAutoStatus? statusOf(GoalModel g) => autoOf(g)?.status;

  /// Call when transactions changed: money goals are evaluated again.
  Future<void> refreshAuto() async {
    _txs = null;
    _auto.clear();
    final autos = state.where((g) => g.isAuto).toList();
    if (autos.isEmpty) return;
    emit(List<GoalModel>.of(state));
    for (final g in autos) {
      if (!g.archived) await _notifications?.scheduleGoal(g, _now(), autoOf(g));
    }
  }

  bool isFinished(GoalModel g) => progressOf(g).finished;

  /// Goals shown in the active lists.
  List<GoalModel> get active =>
      state.where((g) => !g.archived && !isFinished(g)).toList();

  /// Past their deadline (or archived after finishing): the "خلصت" section.
  List<GoalModel> get finished =>
      state.where((g) => !g.archived && isFinished(g)).toList();

  List<GoalModel> get archived => state.where((g) => g.archived).toList();

  /// Active goals that ask for a check today.
  List<GoalModel> get dueToday =>
      active.where((g) => progressOf(g).scheduledToday).toList();

  Future<void> _save(GoalModel g) async {
    await _repo.update(g.id, g);
    load();
    await _notifications?.scheduleGoal(g, _now(), autoOf(g));
  }

  Future<GoalModel> add({
    required String title,
    String emoji = '🎯',
    String? why,
    GoalScheduleKind kind = GoalScheduleKind.daily,
    List<int> weekdays = const [],
    int timesPerWeek = 3,
    int? reminderMinutes,
    bool grace = true,
    String? endDate,
    GoalMoneyKind money = GoalMoneyKind.none,
    String? categoryId,
    String? categoryName,
    int amountCents = 0,
    GoalPeriod period = GoalPeriod.week,
    String? poolId,
    String? poolName,
  }) async {
    final g = GoalModel(
      id: const Uuid().v4(),
      title: title.trim(),
      emoji: emoji,
      why: (why?.trim().isEmpty ?? true) ? null : why!.trim(),
      kind: kind,
      weekdays: kind == GoalScheduleKind.weekdays
          ? (weekdays.toList()..sort())
          : const [],
      timesPerWeek: timesPerWeek.clamp(1, 6),
      reminderMinutes: reminderMinutes,
      createdAt: _now(),
      grace: grace,
      endDate: endDate,
      money: money,
      categoryId: categoryId,
      categoryName: categoryName,
      amountCents: amountCents,
      period: period,
      poolId: poolId,
      poolName: poolName,
    );
    if (reminderMinutes != null && _repo.getAll().isEmpty) {
      await _notifications?.requestPermission();
    }
    await _save(g);
    return g;
  }

  Future<void> update(GoalModel g) async {
    if (g.reminderMinutes != null) await _notifications?.requestPermission();
    await _save(g);
  }

  Future<void> setArchived(GoalModel g, bool archived) =>
      _save(g.copyWith(archived: archived));

  Future<void> delete(String id) async {
    await _repo.delete(id);
    load();
    await _notifications?.cancelGoal(id);
  }

  /// Marks [day] done or not done. Celebrations are only offered for today.
  Future<GoalToggle?> setDone(
    GoalModel goal,
    DateTime day,
    bool done, {
    int seed = 0,
  }) async {
    final current = byId(goal.id) ?? goal;
    if (current.isAuto) return null; // evaluated from the transactions
    final t = today;
    final before = current.progress(t);
    final updated = current.withDone(day, done);
    if (updated == current) return null;
    await _save(updated);
    final after = updated.progress(t);
    final isToday = GoalStreak.keyOf(day) == GoalStreak.keyOf(t);
    final celebration = done && isToday
        ? GoalCelebration.detect(updated, before, after, seed: seed)
        : null;
    return GoalToggle(updated, before, after, celebration);
  }

  Future<GoalToggle?> toggleToday(GoalModel goal, {int seed = 0}) async {
    final current = byId(goal.id) ?? goal;
    if (current.isAuto) return null;
    return setDone(current, today, !current.isDone(today), seed: seed);
  }

  /// From the notification's "عملتها ✅" button.
  Future<void> markDoneToday(String goalId) async {
    final g = byId(goalId) ?? _repo.get(goalId);
    if (g == null || g.archived) return;
    if (state.isEmpty) load();
    await setDone(g, today, true);
  }

  /// Merges the checks tapped on the home-screen widget. Idempotent: only
  /// marks days done, never toggles them off. Returns how many were applied.
  Future<int> applyPending(Iterable<PendingGoalDone> pending) async {
    if (state.isEmpty) load();
    var applied = 0;
    final t = today;
    for (final e in pending) {
      final g = byId(e.goalId);
      if (g == null || g.archived || g.isAuto) continue;
      final day = GoalStreak.parseKey(e.dayKey);
      if (day == null || day.isAfter(t) || g.isDone(day)) continue;
      await setDone(g, day, true);
      applied++;
    }
    return applied;
  }

  /// A celebration for a money goal whose streak grew since it was last
  /// acknowledged (it grows by itself when a day or period ends), once.
  Future<({GoalModel goal, GoalCelebration celebration})?>
  claimAutoCelebration({int seed = 0}) async {
    for (final g in List<GoalModel>.of(state)) {
      if (!g.isAuto || g.archived) continue;
      final p = progressOf(g);
      if (p.current == g.lastStreak) continue;
      final last = g.lastStreak;
      await _repo.update(g.id, g.copyWith(lastStreak: p.current));
      GoalCelebration? cel;
      for (var n = p.current; n > last && cel == null; n--) {
        cel = GoalCelebration.detectCount(
          g,
          n - 1,
          p.previousBest,
          n,
          seed: seed,
        );
      }
      load();
      if (cel != null) return (goal: g, celebration: cel);
    }
    return null;
  }

  /// First caller for a goal that just reached its deadline gets it (so the
  /// finish celebration shows exactly once, even from several screens).
  Future<GoalModel?> claimFinishCelebration() async {
    for (final g in state) {
      if (g.archived || g.finishCelebrated || _finishClaimed.contains(g.id)) {
        continue;
      }
      if (g.endDate != null && progressOf(g).finished) {
        _finishClaimed.add(g.id);
        await _save(g.copyWith(finishCelebrated: true));
        return g;
      }
    }
    return null;
  }

  /// New deadline (null = open-ended) for a finished/active goal.
  Future<void> extend(GoalModel g, String? newEnd) {
    _finishClaimed.remove(g.id);
    return _save(
      g.copyWith(
        endDate: newEnd,
        clearEndDate: newEnd == null,
        finishCelebrated: false,
      ),
    );
  }

  /// Fresh start: forgets the history and the deadline.
  Future<void> restart(GoalModel g) {
    _finishClaimed.remove(g.id);
    return _save(
      g.copyWith(
        completedDates: const [],
        lastStreak: 0,
        createdAt: _now(),
        clearEndDate: true,
        finishCelebrated: false,
        archived: false,
      ),
    );
  }

  Future<void> rescheduleAll() async {
    await _notifications?.rescheduleAllGoals(_repo.getAll(), autoOf: autoOf);
  }
}
