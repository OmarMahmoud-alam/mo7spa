import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'package:mo7spa/core/data_source/secure_storage.dart';

enum ThemeModeEnum {
  light,
  dark,
  system,
  islamic;

  // Convert enum → String
  String toValue() => name;
  bool isDark(BuildContext context) {
    switch (this) {
      case ThemeModeEnum.dark:
        return true;

      case ThemeModeEnum.system:
        return MediaQuery.of(context).platformBrightness == Brightness.dark;

      default:
        return false;
    }
  }

  // Convert String → enum
  static ThemeModeEnum fromString(String value) {
    return ThemeModeEnum.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ThemeModeEnum.system, // fallback
    );
  }
}

abstract class StorageService {
  Future<void> init();
  Future<void> saveData({required String key, required dynamic value});
  Future<dynamic> getData({required String key});
  Future<void> deleteData({required String key});
  Future<void> setTheme({required ThemeModeEnum themeMode});
  Future<ThemeModeEnum> getTheme();
  Future<void> clearAll();
}

class HiveStorageService implements StorageService {
  static const String _appDataBoxName = 'app_data';
  static const String _themeDataBoxName = 'theme_data';
  late Box _appDataBox;
  late Box _themeDataBox;

  @override
  Future<void> init() async {
    await Hive.initFlutter();

    String? keyString = await SecureStorageService.getHiveKey();
    List<int> key;

    if (keyString == null) {
      key = Hive.generateSecureKey();
      await SecureStorageService.saveHiveKey(base64Url.encode(key));
    } else {
      key = base64Url.decode(keyString);
    }

    final cipher = HiveAesCipher(key);

    _appDataBox = await Hive.openBox(_appDataBoxName, encryptionCipher: cipher);

    _themeDataBox = await Hive.openBox(
      _themeDataBoxName,
      encryptionCipher: cipher,
    );
  }

  @override
  Future<void> saveData({required String key, required dynamic value}) async {
    await _appDataBox.put(key, value);
  }

  @override
  Future<dynamic> getData({required String key}) async {
    return _appDataBox.get(key);
  }

  @override
  Future<void> deleteData({required String key}) async {
    await _appDataBox.delete(key);
  }

  @override
  Future<void> setTheme({required ThemeModeEnum themeMode}) async {
    await _themeDataBox.put('theme_mode', themeMode.toValue());
  }

  @override
  Future<ThemeModeEnum> getTheme() async {
    final stored = _themeDataBox.get('theme_mode');
    return stored is String
        ? ThemeModeEnum.fromString(stored)
        : ThemeModeEnum.system;
  }

  @override
  Future<void> clearAll() async {
    await _appDataBox.clear();
    await _themeDataBox.clear();
  }
}
