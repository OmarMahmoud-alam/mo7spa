import 'package:flutter/material.dart';
import 'package:mo7spa/core/data_source/secure_storage.dart';

import 'base_theme.dart';
import 'dark_mode/dark_theme_colors.dart';
import 'font_styles.dart';
import 'light_mode/light_theme_colors.dart';

BaseTheme get appColors => AppThemes().theme;

class AppThemes {
  AppThemes._internal();
  static final AppThemes _instance = AppThemes._internal();
  factory AppThemes() => _instance;
  final String themeKey = 'app_theme';

  final BaseTheme _light = LightTheme();
  final BaseTheme _dark = DarkTheme();

  late BaseTheme theme = _light;
  Map<String, BaseTheme> get themes => {'light': _light, 'dark': _dark};

  bool get isDark => identical(theme, _dark);

  /// Points [appColors] at the palette for [brightness]. Returns true when it
  /// changed, so the caller can rebuild widgets that read [appColors].
  bool applyBrightness(Brightness brightness) {
    final next = brightness == Brightness.dark ? _dark : _light;
    if (identical(next, theme)) return false;
    theme = next;
    return true;
  }

  setThemeByName(String name) {
    theme = themes[name] ?? _light;
  }

  setThemeLocale(BaseTheme value) {
    SecureStorageService.save(themeKey, value.name);
  }

  setTheme(BaseTheme baseTheme) async {
    theme = baseTheme;
    await setThemeLocale(baseTheme);
  }

  Color getPercentageColor(num percentage) {
    if (percentage > 100) {
      return appColors.green;
    } else if (percentage > 49) {
      return appColors.cyan.withOpacity(0.7);
    } else {
      return appColors.secondary.withOpacity(0.7);
    }
  }

  MaterialColor createMaterialColor(Color color) {
    List strengths = <double>[.05];
    Map<int, Color> swatch = <int, Color>{};
    final int r = color.red, g = color.green, b = color.blue;

    for (int i = 1; i < 10; i++) {
      strengths.add(0.1 * i);
    }
    for (var strength in strengths) {
      final double ds = 0.5 - strength;
      swatch[(strength * 1000).round()] = Color.fromRGBO(
        r + ((ds < 0 ? r : (255 - r)) * ds).round(),
        g + ((ds < 0 ? g : (255 - g)) * ds).round(),
        b + ((ds < 0 ? b : (255 - b)) * ds).round(),
        1,
      );
    }
    return MaterialColor(color.value, swatch);
  }

  Theme datePickerTheme(Widget? child) {
    return Theme(
      data: appColors.appTheme.copyWith(
        dialogBackgroundColor: appColors.background,
        colorScheme: appColors.appTheme.colorScheme.copyWith(
          primary: appColors.primary,
          onPrimary: appColors.white,
          surface: appColors.background,
          onSurface: appColors.black,
          surfaceTint: appColors.primary,
        ),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: appColors.background,
          dayStyle: TextStyles.font16BlackRegular.copyWith(
            fontSize: 14,
            color: appColors.black,
          ),
          headerHeadlineStyle: TextStyles.font16BlackRegular.copyWith(
            fontSize: 22,
            color: appColors.white,
          ),
          headerForegroundColor: appColors.white,
          headerBackgroundColor: appColors.greyDark,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: appColors.primary,
            textStyle: TextStyles.font16BlackRegular.copyWith(
              fontSize: 14,
              color: appColors.primary,
            ),
          ),
        ),
      ),
      child: child ?? const SizedBox(),
    );
  }
}
