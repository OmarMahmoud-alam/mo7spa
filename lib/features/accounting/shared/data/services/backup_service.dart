import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/pools/data/repositories/pool_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/data/repositories/goal_repository.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';
import 'package:mo7spa/features/stash/data/repositories/stored_item_repository.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';

/// A backup file kept on the device.
class LocalBackup {
  final File file;
  final DateTime modified;
  final int sizeBytes;

  const LocalBackup(this.file, this.modified, this.sizeBytes);

  String get name => file.uri.pathSegments.last;

  /// auto / manual / pre_restore, taken from the file name.
  String get kind {
    final parts = name.split('_');
    return parts.length > 2 ? parts[1] : 'manual';
  }
}

class BackupService {
  /// Highest backup format this build can read.
  static const int formatVersion = 6;

  /// App settings kept in the key-value store and included in backups.
  static const settingsKeys = [
    'default_pay_account_id',
    'default_gain_account_id',
    'account_fees',
    'favorite_transfers',
    'default_expense_is_percentage',
    'widget_category_ids',
  ];

  static const _autoBackupKey = 'auto_backup_enabled';

  final AccountRepository _accountRepo;
  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;
  final PoolRepository _poolRepo;
  final GameyaRepository _gameyaRepo;
  final PersonRepository _personRepo;
  final StorageService? _storage;
  final Future<Directory> Function() _backupsDirProvider;
  final ReminderRepository? _reminderRepo;
  final StoredItemRepository? _storedItemRepo;

  /// Backed up still encrypted; the backup never holds vault plaintext.
  final VaultService? _vault;
  final GoalRepository? _goalRepo;
  final BudgetRepository? _budgetRepo;

  BackupService(
    this._accountRepo,
    this._transactionRepo,
    this._categoryRepo,
    this._poolRepo,
    this._gameyaRepo,
    this._personRepo, [
    this._storage,
    Future<Directory> Function()? backupsDir,
    this._reminderRepo,
    this._storedItemRepo,
    this._vault,
    this._goalRepo,
    this._budgetRepo,
  ]) : _backupsDirProvider = backupsDir ?? _defaultBackupsDir;

  static Future<Directory> _defaultBackupsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory('${docs.path}/backups');
  }

  Future<Map<String, dynamic>> createBackupJson() async {
    final settings = <String, dynamic>{};
    final storage = _storage;
    if (storage != null) {
      for (final key in settingsKeys) {
        final value = await storage.getData(key: key);
        if (value != null) settings[key] = value;
      }
    }

    return {
      'version': formatVersion,
      'timestamp': DateTime.now().toIso8601String(),
      'accounts': _accountRepo.getAll().map((e) => e.toJson()).toList(),
      'transactions': _transactionRepo.getAll().map((e) => e.toJson()).toList(),
      'categories': _categoryRepo.getAll().map((e) => e.toJson()).toList(),
      'pools': _poolRepo.getAll().map((e) => e.toJson()).toList(),
      'gameyas': _gameyaRepo.getAll().map((e) => e.toJson()).toList(),
      'people': _personRepo.getAll().map((e) => e.toJson()).toList(),
      'reminders': [
        for (final e in _reminderRepo?.getAll() ?? const <ReminderModel>[])
          e.toJson(),
      ],
      'storedItems': [
        for (final e in _storedItemRepo?.getAll() ?? const <StoredItemModel>[])
          e.toJson(),
      ],
      'goals': [
        for (final e in _goalRepo?.getAll() ?? const <GoalModel>[]) e.toJson(),
      ],
      'budgets': _budgetRepo?.toJson() ?? const <String, dynamic>{},
      'settings': settings,
      if (_vault != null && _vault.isReady) 'vault': _vault.exportEncrypted(),
    };
  }

  // --- Share / pick a file -------------------------------------------------

  Future<void> exportData() async {
    try {
      final jsonMap = await createBackupJson();
      final jsonString = jsonEncode(jsonMap);

      final directory = await getTemporaryDirectory();
      final dateStr = DateTime.now().toIso8601String().split('T')[0];
      final file = File('${directory.path}/mo7spa_backup_$dateStr.json');
      await file.writeAsString(jsonString);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Mo7spa Backup',
        sharePositionOrigin: const Rect.fromLTWH(0, 0, 100, 100),
      );
    } catch (e) {
      print("Error exporting data: $e");
      rethrow;
    }
  }

  /// Lets the user pick a backup file and replaces the current data with it.
  /// Returns false when cancelled. Throws [FormatException] for a bad file.
  Future<bool> restoreBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = result?.files.single.path;
    if (path == null) return false;
    await restoreFromFile(File(path));
    return true;
  }

  // --- Local (on-device) backups ------------------------------------------

  Future<Directory> _backupsDir() async {
    final dir = await _backupsDirProvider();
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static String _stamp(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}${two(t.month)}${two(t.day)}-'
        '${two(t.hour)}${two(t.minute)}${two(t.second)}';
  }

  /// Writes a backup file into the app's backups folder.
  /// [label] is one of `auto`, `manual`, `pre-restore` (no underscores).
  Future<File> saveLocalBackup({String label = 'manual'}) async {
    final dir = await _backupsDir();
    final json = jsonEncode(await createBackupJson());
    final file = File(
      '${dir.path}/mo7spa_${label}_${_stamp(DateTime.now())}.json',
    );
    await file.writeAsString(json, flush: true);
    return file;
  }

  /// Newest first.
  Future<List<LocalBackup>> listLocalBackups() async {
    final dir = await _backupsDir();
    final backups = <LocalBackup>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        final stat = await entity.stat();
        backups.add(LocalBackup(entity, stat.modified, stat.size));
      }
    }
    backups.sort((a, b) => b.modified.compareTo(a.modified));
    return backups;
  }

  Future<void> deleteLocalBackup(File file) async {
    if (await file.exists()) await file.delete();
  }

  Future<bool> isAutoBackupEnabled() async {
    final v = await _storage?.getData(key: _autoBackupKey);
    return v != false; // on by default
  }

  Future<void> setAutoBackupEnabled(bool value) async {
    await _storage?.saveData(key: _autoBackupKey, value: value);
  }

  /// Saves an automatic backup when the last one is older than [every], then
  /// trims old automatic backups down to [keep]. Returns the new file, if any.
  Future<File?> autoBackupIfDue({
    Duration every = const Duration(hours: 24),
    int keep = 7,
  }) async {
    if (!await isAutoBackupEnabled()) return null;
    final autos = (await listLocalBackups())
        .where((b) => b.kind == 'auto')
        .toList();
    if (autos.isNotEmpty &&
        DateTime.now().difference(autos.first.modified) < every) {
      return null;
    }
    final file = await saveLocalBackup(label: 'auto');
    final all = (await listLocalBackups())
        .where((b) => b.kind == 'auto')
        .toList();
    for (final old in all.skip(keep)) {
      await deleteLocalBackup(old.file);
    }
    return file;
  }

  // --- Restore -------------------------------------------------------------

  /// Replaces all current data with the backup in [file]. A safety copy of the
  /// current data is saved first so a wrong restore can be undone.
  Future<void> restoreFromFile(File file) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(await file.readAsString());
    } on FormatException {
      throw const FormatException('الملف ليس نسخة احتياطية صالحة');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('الملف ليس نسخة احتياطية صالحة');
    }
    validateBackup(decoded);
    await saveLocalBackup(label: 'pre-restore');
    await restoreFromJson(decoded, replace: true);
  }

  /// Throws [FormatException] unless [json] looks like a backup this build
  /// understands.
  static void validateBackup(Map<String, dynamic> json) {
    final version = json['version'];
    if (version is! int ||
        json['accounts'] is! List ||
        json['transactions'] is! List) {
      throw const FormatException('الملف ليس نسخة احتياطية صالحة');
    }
    if (version > formatVersion) {
      throw const FormatException('النسخة أحدث من إصدار التطبيق الحالي');
    }
  }

  Future<void> restoreFromJson(
    Map<String, dynamic> jsonMap, {
    bool replace = true,
  }) async {
    // Parse everything first so a bad file can't leave a half-cleared store.
    final accounts = [
      for (final e in (jsonMap['accounts'] as List? ?? const []))
        AccountModel.fromJson(e as Map<String, dynamic>),
    ];
    final categories = [
      for (final e in (jsonMap['categories'] as List? ?? const []))
        CategoryModel.fromJson(e as Map<String, dynamic>),
    ];
    final pools = [
      for (final e in (jsonMap['pools'] as List? ?? const []))
        PoolModel.fromJson(e as Map<String, dynamic>),
    ];
    final people = [
      for (final e in (jsonMap['people'] as List? ?? const []))
        PersonModel.fromJson(e as Map<String, dynamic>),
    ];
    final gameyas = [
      for (final e in (jsonMap['gameyas'] as List? ?? const []))
        GameyaModel.fromJson(e as Map<String, dynamic>),
    ];
    final transactions = [
      for (final e in (jsonMap['transactions'] as List? ?? const []))
        TransactionModel.fromJson(e as Map<String, dynamic>),
    ];
    final reminders = [
      for (final e in (jsonMap['reminders'] as List? ?? const []))
        ReminderModel.fromJson(e as Map<String, dynamic>),
    ];
    final storedItems = [
      for (final e in (jsonMap['storedItems'] as List? ?? const []))
        StoredItemModel.fromJson(e as Map<String, dynamic>),
    ];

    final goals = [
      for (final e in (jsonMap['goals'] as List? ?? const []))
        GoalModel.fromJson(e as Map<String, dynamic>),
    ];

    // Validated before anything is replaced. A backup without a vault (or
    // from before vaults existed) leaves the current vault alone.
    final vault = jsonMap['vault'];
    if (vault != null && vault is! Map<String, dynamic>) {
      throw const FormatException('الملف ليس نسخة احتياطية صالحة');
    }
    if (vault is Map<String, dynamic>) await _vault?.importEncrypted(vault);

    if (replace) {
      for (final e in _transactionRepo.getAll()) {
        await _transactionRepo.delete(e.id);
      }
      for (final e in _gameyaRepo.getAll()) {
        await _gameyaRepo.delete(e.id);
      }
      for (final e in _personRepo.getAll()) {
        await _personRepo.delete(e.id);
      }
      for (final e in _poolRepo.getAll()) {
        await _poolRepo.delete(e.id);
      }
      for (final e in _categoryRepo.getAll()) {
        await _categoryRepo.delete(e.id);
      }
      for (final e in _accountRepo.getAll()) {
        await _accountRepo.delete(e.id);
      }
      for (final e in _reminderRepo?.getAll() ?? const <ReminderModel>[]) {
        await _reminderRepo!.delete(e.id);
      }
      for (final e in _storedItemRepo?.getAll() ?? const <StoredItemModel>[]) {
        await _storedItemRepo!.delete(e.id);
      }
      for (final e in _goalRepo?.getAll() ?? const <GoalModel>[]) {
        await _goalRepo!.delete(e.id);
      }
    }

    for (final e in accounts) {
      await _accountRepo.add(e);
    }
    for (final e in categories) {
      await _categoryRepo.add(e);
    }
    for (final e in pools) {
      await _poolRepo.add(e);
    }
    for (final e in people) {
      await _personRepo.add(e);
    }
    for (final e in gameyas) {
      await _gameyaRepo.add(e);
    }
    for (final e in transactions) {
      await _transactionRepo.add(e);
    }
    for (final e in reminders) {
      await _reminderRepo?.add(e);
    }
    for (final e in storedItems) {
      await _storedItemRepo?.add(e);
    }

    for (final e in goals) {
      await _goalRepo?.add(e);
    }

    // Backups before budgets existed have no key: replacing clears them.
    await _budgetRepo?.restoreJson(jsonMap['budgets'], replace: replace);

    final settings = jsonMap['settings'];
    final storage = _storage;
    if (storage != null && settings is Map) {
      for (final key in settingsKeys) {
        if (settings.containsKey(key)) {
          await storage.saveData(key: key, value: settings[key]);
        }
      }
    }
  }
}
