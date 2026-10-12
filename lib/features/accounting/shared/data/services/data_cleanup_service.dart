import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';

/// What a cleanup with a given cutoff would remove.
class CleanupPreview {
  final int transactions;
  final int reminderEntries;
  final int backups;
  final int backupsBytes;
  final int cacheBytes;

  const CleanupPreview({
    required this.transactions,
    required this.reminderEntries,
    required this.backups,
    required this.backupsBytes,
    required this.cacheBytes,
  });
}

/// Frees space: old transactions, old reminder history, old backup files and
/// temporary files.
///
/// Deleting transactions must not change any balance, so their net effect on
/// each account is folded into that account's opening balance first. Loans,
/// gam'eya and savings-pool movements are never removed: their screens are
/// computed from the full history.
class DataCleanupService {
  final TransactionRepository _txRepo;
  final AccountRepository _accountRepo;
  final ReminderRepository _reminderRepo;
  final BackupService _backups;
  final Future<Directory> Function() _cacheDir;

  DataCleanupService(
    this._txRepo,
    this._accountRepo,
    this._reminderRepo,
    this._backups, {
    Future<Directory> Function()? cacheDir,
  }) : _cacheDir = cacheDir ?? getTemporaryDirectory;

  static const prunableTypes = {
    TransactionType.pay,
    TransactionType.gain,
    TransactionType.accountTransfer,
  };

  List<TransactionModel> oldTransactions(DateTime cutoff) => _txRepo
      .getAll()
      .where((t) => prunableTypes.contains(t.type) && t.date.isBefore(cutoff))
      .toList();

  /// Reminder history entries older than [cutoff]. The latest entry of each
  /// reminder is kept so "last done" still shows; finished one-off reminders
  /// count as one entry and are removed whole.
  int _oldReminderEntries(ReminderModel r, DateTime cutoff) {
    if (_isFinishedBefore(r, cutoff)) return 1;
    if (r.doneHistory.length < 2) return 0;
    return r.doneHistory
        .take(r.doneHistory.length - 1)
        .where((d) => d.isBefore(cutoff))
        .length;
  }

  bool _isFinishedBefore(ReminderModel r, DateTime cutoff) =>
      !r.isActive &&
      r.repeat == ReminderRepeat.once &&
      (r.lastDoneAt ?? r.dueDate).isBefore(cutoff);

  /// Backup files older than [cutoff]; the newest backup is always kept.
  Future<List<LocalBackup>> _oldBackups(DateTime cutoff) async {
    final all = await _backups.listLocalBackups();
    return all.skip(1).where((b) => b.modified.isBefore(cutoff)).toList();
  }

  Future<int> _cacheBytes() async {
    final dir = await _cacheDir();
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final e in dir.list(recursive: true, followLinks: false)) {
      if (e is File) total += await e.length();
    }
    return total;
  }

  Future<CleanupPreview> preview(DateTime cutoff) async {
    final backups = await _oldBackups(cutoff);
    return CleanupPreview(
      transactions: oldTransactions(cutoff).length,
      reminderEntries: _reminderRepo.getAll().fold(
        0,
        (sum, r) => sum + _oldReminderEntries(r, cutoff),
      ),
      backups: backups.length,
      backupsBytes: backups.fold(0, (sum, b) => sum + b.sizeBytes),
      cacheBytes: await _cacheBytes(),
    );
  }

  /// Removes old transactions, keeping every account balance unchanged.
  /// Returns how many were removed.
  Future<int> pruneTransactions(DateTime cutoff) async {
    final old = oldTransactions(cutoff);
    if (old.isEmpty) return 0;
    for (final account in _accountRepo.getAll()) {
      final shift = AccountingService.balanceFromLedger(account.id, 0, old);
      if (shift == 0) continue;
      await _accountRepo.update(
        account.id,
        account.copyWith(initialBalance: account.initialBalance + shift),
      );
    }
    await _txRepo.deleteAll(old.map((t) => t.id));
    await _txRepo.compact();
    return old.length;
  }

  Future<int> pruneReminders(DateTime cutoff) async {
    var removed = 0;
    final finished = <String>[];
    for (final r in _reminderRepo.getAll()) {
      final n = _oldReminderEntries(r, cutoff);
      if (n == 0) continue;
      removed += n;
      if (_isFinishedBefore(r, cutoff)) {
        finished.add(r.id);
        continue;
      }
      final last = r.doneHistory.last;
      await _reminderRepo.update(
        r.id,
        r.copyWith(
          doneHistory: [
            ...r.doneHistory.where((d) => !d.isBefore(cutoff) || d == last),
          ],
        ),
      );
    }
    await _reminderRepo.deleteAll(finished);
    await _reminderRepo.compact();
    return removed;
  }

  Future<int> pruneBackups(DateTime cutoff) async {
    final old = await _oldBackups(cutoff);
    for (final b in old) {
      await _backups.deleteLocalBackup(b.file);
    }
    return old.length;
  }

  Future<void> clearCache() async {
    final dir = await _cacheDir();
    if (!await dir.exists()) return;
    await for (final e in dir.list(followLinks: false)) {
      try {
        await e.delete(recursive: true);
      } on FileSystemException {
        // Files in use by the OS (e.g. a share sheet still open) stay.
      }
    }
  }

  /// Runs the chosen parts. Saves a backup first whenever records are about
  /// to be deleted, so the cleanup can be undone from the backups screen.
  Future<void> run({
    required DateTime cutoff,
    bool transactions = false,
    bool reminders = false,
    bool backups = false,
    bool cache = false,
  }) async {
    if (transactions || reminders) {
      await _backups.saveLocalBackup(label: 'pre-cleanup');
    }
    if (transactions) await pruneTransactions(cutoff);
    if (reminders) await pruneReminders(cutoff);
    if (backups) await pruneBackups(cutoff);
    if (cache) await clearCache();
  }
}
