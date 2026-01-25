import 'package:flutter/material.dart';
import 'package:mo7spa/core/data_source/secure_storage.dart';
import 'package:mo7spa/main.dart';

import '../Router/navigation_helper.dart';
import 'generated/app_localizations.dart';

/// flutter gen-l10n
///To Generate Localization Files Run this command: flutter gen-l10n

/// flutter gen-l10n
///To Generate Localization Files Run this command: flutter gen-l10n

class LocalizationHelper {
  LocalizationHelper._();
  static final LocalizationHelper _instance = LocalizationHelper._();
  factory LocalizationHelper() => _instance;

  static final GlobalKey<NavigatorState> _navigatorKey =
      NavigationService.navigatorKey;
  static GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;

  static AppLocalizations get tr =>
      AppLocalizations.of(navigatorKey.currentContext!);

  static const String _localeKey = 'app_locale';
  static bool get isArabic {
    return currentLocale.languageCode == 'ar';
  }

  static bool get isEnglish {
    return currentLocale.languageCode == 'en';
  }

  static Locale _currentLocale =
      AppLocalizations.supportedLocales.first; // fallback

  static Locale get currentLocale => _currentLocale;

  static Future<void> init() async {
    final code = await SecureStorageService.read(_localeKey);
    _currentLocale = Locale(
      code ?? AppLocalizations.supportedLocales.first.languageCode,
    );
  }

  static final List<String> localNames = ['العربي', 'English'];
  static const LocalizationsDelegate<AppLocalizations> delegate =
      AppLocalizations.delegate;

  static String get currentLocalName {
    int index = AppLocalizations.supportedLocales.indexWhere((e) {
      return e.languageCode == currentLocale.languageCode;
    });
    return localNames[index];
  }

  static Future<void> setLocale(String languageName) async {
    int index = localNames.indexOf(languageName);

    await SecureStorageService.save(
      _localeKey,
      AppLocalizations.supportedLocales[index].languageCode,
    );
    LocalizationHelper._currentLocale =
        AppLocalizations.supportedLocales[index];
  }
}
