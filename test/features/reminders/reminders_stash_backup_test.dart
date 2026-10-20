// Reminders and stored items survive a backup → restore round trip, and the
// stash search finds items the way the chat asks for them.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/stash/data/repositories/stored_item_repository.dart';
import 'package:mo7spa/features/stash/presentation/blocs/stash_cubit.dart';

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

void main() {
  late Directory dir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dir = await Directory.systemTemp.createTemp('mo7spa_reminders_');
    await locator.reset();
    Hive.init(dir.path);
    locator.registerLazySingleton<StorageService>(() => _MemoryStorage());
    await setupAccounting(locator);
    await initAccountingRepositories();
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test(
    'reminder cubit: add, mark paid, snooze — no account involved',
    () async {
      final now = DateTime(2026, 10, 12, 10);
      final cubit = ReminderCubit(
        repo: locator<ReminderRepository>(),
        personRepo: locator(),
        now: () => now,
      );
      final r = await cubit.add(
        title: 'فاتورة كهربا أمي',
        kind: ReminderKind.bill,
        repeat: ReminderRepeat.monthly,
        dueDate: DateTime(2026, 10, 12),
        personId: 'mom',
        amount: 35000,
      );
      await cubit.markDone(r);
      final paid = cubit.state.single;
      expect(paid.lastDoneAt, now);
      expect(paid.dueDate, DateTime(2026, 11, 12));

      await cubit.snooze(paid, 2);
      expect(cubit.state.single.snoozedUntil, DateTime(2026, 10, 14));

      // Birthday is always yearly.
      final b = await cubit.add(
        title: 'عيد ميلاد أخويا',
        kind: ReminderKind.birthday,
        repeat: ReminderRepeat.monthly,
        dueDate: DateTime(2026, 12, 1),
      );
      expect(b.repeat, ReminderRepeat.yearly);
      expect(b.personId, isNull);
    },
  );

  test('stash cubit: store, move, search, list by place', () async {
    final cubit = StashCubit(repo: locator<StoredItemRepository>())..load();
    await cubit.store('التابلت', 'في الدولاب');
    await cubit.store('شنطة السفر', 'فوق الدولاب');
    await cubit.store('الباسبور', 'في الدرج');

    expect(cubit.search('تابلت').first.name, 'التابلت');
    expect(cubit.search('التابلط').first.name, 'التابلت'); // speech typo
    expect(cubit.search('شنطه').first.name, 'شنطة السفر');
    expect(cubit.search('موبايل'), isEmpty);
    expect(
      cubit.inLocation('في الدولاب').map((i) => i.name),
      containsAll(['التابلت', 'شنطة السفر']),
    );

    final (moved, previous) = await cubit.store('تابلت', 'تحت السرير');
    expect(previous, isNotNull);
    expect(moved.location, 'تحت السرير');
    expect(moved.history, ['في الدولاب']);
    expect(cubit.state.where((i) => i.name == 'التابلت'), hasLength(1));
  });

  test('backup includes reminders and stored items', () async {
    final backup = locator<BackupService>();
    final json =
        jsonDecode(jsonEncode(await backup.createBackupJson()))
            as Map<String, dynamic>;
    expect(json['version'], BackupService.formatVersion);
    expect(json['reminders'], hasLength(2));
    expect(json['storedItems'], hasLength(3));

    final remindersBefore = locator<ReminderRepository>().getAll().toSet();
    final itemsBefore = locator<StoredItemRepository>().getAll().toSet();

    await backup.restoreFromJson(json);

    expect(locator<ReminderRepository>().getAll().toSet(), remindersBefore);
    expect(locator<StoredItemRepository>().getAll().toSet(), itemsBefore);
  });

  test('older backups without the new lists still restore', () async {
    final backup = locator<BackupService>();
    final json = await backup.createBackupJson()
      ..remove('reminders')
      ..remove('storedItems')
      ..['version'] = 2;
    await backup.restoreFromJson(
      jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
    );
    expect(locator<ReminderRepository>().getAll(), isEmpty);
  });
}
