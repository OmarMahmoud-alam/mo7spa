// Goal repository + cubit on a real Hive store, and backup round trips.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/data/repositories/goal_repository.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';

class _MemoryStorage implements StorageService {
  final Map<String, dynamic> data = {};
  @override
  Future<void> init() async {}
  @override
  Future<void> saveData({required String key, required dynamic value}) async =>
      data[key] = value;
  @override
  Future<dynamic> getData({required String key}) async => data[key];
  @override
  Future<void> deleteData({required String key}) async => data.remove(key);
  @override
  Future<void> setTheme({required ThemeModeEnum themeMode}) async {}
  @override
  Future<ThemeModeEnum> getTheme() async => ThemeModeEnum.system;
  @override
  Future<void> clearAll() async => data.clear();
}

String k(int day, [int month = 10]) =>
    GoalStreak.keyOf(DateTime(2026, month, day));

void main() {
  late Directory dir;
  var clock = DateTime(2026, 10, 20, 10);
  late GoalCubit cubit;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dir = await Directory.systemTemp.createTemp('mo7spa_goals_');
    await locator.reset();
    Hive.init(dir.path);
    locator.registerLazySingleton<StorageService>(() => _MemoryStorage());
    await setupAccounting(locator);
    await initAccountingRepositories();
    cubit = GoalCubit(repo: locator<GoalRepository>(), now: () => clock);
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('model JSON and Hive adapter round trip', () async {
    final g = GoalModel(
      id: 'x',
      title: 'قراءة',
      emoji: '📖',
      why: 'أتعلم',
      kind: GoalScheduleKind.timesPerWeek,
      timesPerWeek: 4,
      reminderMinutes: 20 * 60,
      createdAt: DateTime(2026, 1, 1),
      completedDates: [k(1), k(2)],
      grace: false,
      endDate: k(30),
      finishCelebrated: true,
    );
    expect(GoalModel.fromJson(jsonDecode(jsonEncode(g.toJson()))), g);
    final repo = locator<GoalRepository>();
    await repo.add(g);
    expect(repo.get('x'), g);
    await repo.delete('x');
    expect(repo.get('x'), isNull);
  });

  test('cubit: add, toggle today, celebrate the 3rd day, undo', () async {
    final g = await cubit.add(title: 'مشي', emoji: '🏃', why: ' صحتي ');
    expect(g.why, 'صحتي');
    expect(cubit.state.single.id, g.id);
    expect(cubit.dueToday, hasLength(1));

    // Fix two earlier days from the calendar, no celebration for past days.
    var t = await cubit.setDone(g, DateTime(2026, 10, 18), true);
    expect(t!.celebration, isNull);
    await cubit.setDone(g, DateTime(2026, 10, 19), true);

    clock = DateTime(2026, 10, 20, 10);
    final done = await cubit.toggleToday(g);
    expect(done!.after.current, 3);
    expect(done.celebration, isNotNull);
    expect(done.celebration!.count, 3);
    expect(cubit.byId(g.id)!.isDone(DateTime(2026, 10, 20)), isTrue);

    final undone = await cubit.toggleToday(g);
    expect(undone!.after.current, 2);
    expect(undone.celebration, isNull);
  });

  test('cubit: archive, delete, restore lists', () async {
    final g = cubit.state.single;
    await cubit.setArchived(g, true);
    expect(cubit.active, isEmpty);
    expect(cubit.archived, hasLength(1));
    await cubit.setArchived(cubit.byId(g.id)!, false);
    expect(cubit.active, hasLength(1));
    final other = await cubit.add(title: 'مؤقت');
    await cubit.delete(other.id);
    expect(cubit.byId(other.id), isNull);
  });

  test(
    'cubit: weekly goal stays on the card, marked met for the week',
    () async {
      final w = await cubit.add(
        title: 'جيم',
        kind: GoalScheduleKind.timesPerWeek,
        timesPerWeek: 2,
      );
      await cubit.setDone(w, DateTime(2026, 10, 17), true);
      await cubit.setDone(cubit.byId(w.id)!, DateTime(2026, 10, 18), true);
      final p = cubit.byId(w.id)!.progress(cubit.today);
      expect(p.weekMet, isTrue);
      expect(p.doneToday, isFalse);
      expect(cubit.dueToday.any((x) => x.id == w.id), isTrue);
      await cubit.delete(w.id);
    },
  );

  test(
    'cubit: deadline finish is claimed once, then extend / restart',
    () async {
      final g = await cubit.add(title: 'تحدي', endDate: k(19));
      expect(cubit.isFinished(cubit.byId(g.id)!), isTrue);
      expect(cubit.active.any((x) => x.id == g.id), isFalse);
      expect(cubit.finished.single.id, g.id);
      expect(cubit.dueToday.any((x) => x.id == g.id), isFalse);

      expect((await cubit.claimFinishCelebration())!.id, g.id);
      expect(await cubit.claimFinishCelebration(), isNull);

      await cubit.extend(cubit.byId(g.id)!, k(30));
      expect(cubit.active.any((x) => x.id == g.id), isTrue);
      expect(cubit.byId(g.id)!.finishCelebrated, isFalse);

      await cubit.setDone(cubit.byId(g.id)!, clock, true);
      await cubit.restart(cubit.byId(g.id)!);
      final fresh = cubit.byId(g.id)!;
      expect(fresh.completedDates, isEmpty);
      expect(fresh.endDate, isNull);
      await cubit.delete(g.id);
    },
  );

  test('notification action marks today done', () async {
    final g = await cubit.add(title: 'ماء');
    await cubit.markDoneToday(g.id);
    expect(cubit.byId(g.id)!.isDone(clock), isTrue);
    await cubit.delete(g.id);
  });

  test('backup includes goals and restores them (replace)', () async {
    final backup = locator<BackupService>();
    final before = locator<GoalRepository>().getAll().toSet();
    expect(before, isNotEmpty);
    final json =
        jsonDecode(jsonEncode(await backup.createBackupJson()))
            as Map<String, dynamic>;
    expect(json['version'], BackupService.formatVersion);
    expect(json['goals'], hasLength(before.length));

    await locator<GoalRepository>().add(
      GoalModel(id: 'extra', title: 'زيادة', createdAt: DateTime(2026, 1, 1)),
    );
    await backup.restoreFromJson(json);
    expect(locator<GoalRepository>().getAll().toSet(), before);
  });

  test('older backups (v4, no goals) still restore', () async {
    final backup = locator<BackupService>();
    final json = await backup.createBackupJson()
      ..remove('goals')
      ..['version'] = 4;
    BackupService.validateBackup(json);
    await backup.restoreFromJson(json);
    expect(locator<GoalRepository>().getAll(), isEmpty);
  });

  test('a goal with only legacy fields loads with sane defaults', () {
    final g = GoalModel.fromJson({
      'id': 'old',
      'title': 'قديم',
      'weekdays': [6, 7],
      'createdAt': DateTime(2026, 1, 1).toIso8601String(),
    });
    expect(g.kind, GoalScheduleKind.weekdays);
    expect(g.grace, isTrue);
    expect(g.emoji, '🎯');
  });
}
