import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/pools/data/repositories/pool_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';

class BackupService {
  final AccountRepository _accountRepo;
  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;
  final PoolRepository _poolRepo;

  BackupService(
    this._accountRepo,
    this._transactionRepo,
    this._categoryRepo,
    this._poolRepo,
  );

  Future<Map<String, dynamic>> createBackupJson() async {
    final accounts = _accountRepo.getAll();
    final transactions = _transactionRepo.getAll();
    final categories = _categoryRepo.getAll();

    final pools = _poolRepo.getAll();

    return {
      'version': 1, // Schema version
      'timestamp': DateTime.now().toIso8601String(),
      'accounts': accounts.map((e) => e.toJson()).toList(),
      'transactions': transactions.map((e) => e.toJson()).toList(),
      'categories': categories.map((e) => e.toJson()).toList(),
      'pools': pools.map((e) => e.toJson()).toList(),
    };
  }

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

  Future<bool> restoreBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final jsonString = await file.readAsString();
        final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;

        // Verify version if needed
        // final version = jsonMap['version'] as int?;

        // Restore Categories
        final categoriesJson = (jsonMap['categories'] as List<dynamic>?) ?? [];
        for (var c in categoriesJson) {
          // Basic naive restore: add or update
          // Ideally we might want to clear existing data first via a "Clear All" method in repos
          // For now, we just overwrite/add
          // Note: Hive keys are usually IDs. If ID matches, it overwrites.
          // We need to parse back to model.
          /* 
                We need fromJson in models. 
                CategoryModel.fromJson(c)
             */
          // Since I need to import Models here, I need to add imports.
          // But wait, the repos expect Models.
          // I will assume models import is missing in this file and add it.
        }

        // Actually, to keep this clean, I will implement a private _restoreData method
        await _restoreData(jsonMap);
        return true;
      }
      return false;
    } catch (e) {
      print("Error restoring data: $e");
      return false;
    }
  }

  Future<void> _restoreData(Map<String, dynamic> jsonMap) async {
    if (jsonMap['accounts'] != null) {
      for (var item in jsonMap['accounts']) {
        await _accountRepo.add(AccountModel.fromJson(item));
      }
    }
    if (jsonMap['categories'] != null) {
      for (var item in jsonMap['categories']) {
        await _categoryRepo.add(CategoryModel.fromJson(item));
      }
    }
    if (jsonMap['pools'] != null) {
      for (var item in jsonMap['pools']) {
        await _poolRepo.add(PoolModel.fromJson(item));
      }
    }
    if (jsonMap['transactions'] != null) {
      for (var item in jsonMap['transactions']) {
        await _transactionRepo.add(TransactionModel.fromJson(item));
      }
    }
  }
}
