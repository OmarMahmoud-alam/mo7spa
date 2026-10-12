// Cleanup on a real Hive store: old records go, balances stay the same.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/shared/data/services/data_cleanup_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';

void main() {
  late Directory dir;
  late Directory cacheDir;
  late DataCleanupService service;
  late AccountingService accounting;
  final cutoff = DateTime(2025, 10, 13);

  TransactionModel tx(
    String id,
    TransactionType type,
    DateTime date, {
    String? from,
    String? to,
    int expense = 0,
  }) => TransactionModel(
    id: id,
    type: type,
    amount: 1000,
    date: date,
    createdAt: date,
    fromAccountId: from,
    toAccountId: to,
    expenseAmount: expense,
  );

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dir = await Directory.systemTemp.createTemp('mo7spa_cleanup_');
    cacheDir = await Directory('${dir.path}/cache').create();
    await locator.reset();
    Hive.init('${dir.path}/hive');
    await setupAccounting(locator);
    await initAccountingRepositories();

    final backups = BackupService(
      locator<AccountRepository>(),
      locator<TransactionRepository>(),
      locator(),
      locator(),
      locator<GameyaRepository>(),
      locator<PersonRepository>(),
      null,
      () async => Directory('${dir.path}/backups'),
      locator<ReminderRepository>(),
    );
    service = DataCleanupService(
      locator<TransactionRepository>(),
      locator<AccountRepository>(),
      locator<ReminderRepository>(),
      backups,
      cacheDir: () async => cacheDir,
    );
    accounting = locator<AccountingService>();

    for (final id in ['a1', 'a2']) {
      await locator<AccountRepository>().add(
        AccountModel(
          id: id,
          name: id,
          initialBalance: 50000,
          currency: 'EGP',
          createdAt: DateTime(2023, 1, 1),
        ),
      );
    }
    final old = DateTime(2024, 5, 1);
    final recent = DateTime(2026, 9, 1);
    final repo = locator<TransactionRepository>();
    await repo.add(
      tx('old-pay', TransactionType.pay, old, from: 'a1', expense: 50),
    );
    await repo.add(tx('old-gain', TransactionType.gain, old, to: 'a2'));
    await repo.add(
      tx(
        'old-move',
        TransactionType.accountTransfer,
        old,
        from: 'a1',
        to: 'a2',
        expense: 20,
      ),
    );
    await repo.add(tx('old-loan', TransactionType.giveLoan, old, from: 'a1'));
    await repo.add(tx('new-pay', TransactionType.pay, recent, from: 'a1'));

    await locator<ReminderRepository>().add(
      ReminderModel(
        id: 'r1',
        title: 'bill',
        kind: ReminderKind.bill,
        repeat: ReminderRepeat.monthly,
        dueDate: DateTime(2026, 11, 1),
        anchorDay: 1,
        createdAt: DateTime(2023, 1, 1),
        doneHistory: [
          DateTime(2024, 1, 1),
          DateTime(2024, 2, 1),
          DateTime(2026, 9, 1),
        ],
      ),
    );
    await locator<ReminderRepository>().add(
      ReminderModel(
        id: 'r2',
        title: 'once',
        kind: ReminderKind.general,
        repeat: ReminderRepeat.once,
        dueDate: DateTime(2024, 3, 1),
        anchorDay: 1,
        createdAt: DateTime(2023, 1, 1),
        isActive: false,
        doneHistory: [DateTime(2024, 3, 1)],
      ),
    );
    await File('${cacheDir.path}/export.json').writeAsString('x' * 2048);
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('preview counts only what would be removed', () async {
    final p = await service.preview(cutoff);
    expect(p.transactions, 3); // the loan stays
    expect(p.reminderEntries, 3); // 2 old bill entries + finished one-off
    expect(p.cacheBytes, 2048);
  });

  test('run removes old records and keeps every balance', () async {
    final before = {
      for (final id in ['a1', 'a2']) id: accounting.getAccountBalance(id),
    };

    await service.run(
      cutoff: cutoff,
      transactions: true,
      reminders: true,
      cache: true,
    );

    final ids = locator<TransactionRepository>().getAll().map((t) => t.id);
    expect(ids, unorderedEquals(['old-loan', 'new-pay']));
    for (final id in ['a1', 'a2']) {
      expect(accounting.getAccountBalance(id), before[id], reason: id);
    }

    final reminders = locator<ReminderRepository>().getAll();
    expect(reminders.map((r) => r.id), ['r1']);
    expect(reminders.single.doneHistory, [DateTime(2026, 9, 1)]);

    expect(cacheDir.listSync(), isEmpty);
    final backups = Directory('${dir.path}/backups').listSync();
    expect(backups.single.path, contains('pre-cleanup'));
  });
}
