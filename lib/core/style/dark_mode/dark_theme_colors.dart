import 'package:flutter/material.dart';

import '../base_theme.dart';
import 'dark_theme.dart';

/// Calm dark palette matching [LightTheme]: near-black green-tinted surfaces,
/// a lighter pine brand for contrast. `white` stays white (on-brand text);
/// `black` flips to the light text color.
class DarkTheme implements BaseTheme {
  @override
  String get name => "dark";

  @override
  ThemeData get appTheme => darkApplicationTheme;

  // === Primary / Secondary ===
  @override
  Color get primary => const Color(0xFF26957C);
  @override
  Color get primaryLight => const Color(0xFF16302A);
  @override
  Color get primaryDark => const Color(0xFF0E7C66);
  @override
  Color get darkGreen => const Color(0xFF0B4F44);

  @override
  Color get primary50 => const Color(0xFF16302A);
  @override
  Color get primary200 => const Color(0xFF2B6D5D);
  @override
  Color get primary300 => const Color(0xFF358F79);
  @override
  Color get primary400 => const Color(0xFF3AA38A);
  @override
  Color get primary600 => const Color(0xFF5CC6AC);
  @override
  Color get primary700 => const Color(0xFF86D7C3);

  @override
  Color get secondary => const Color(0xFF8B8BF0);
  @override
  Color get secondaryLight => const Color(0xFF23234A);
  @override
  Color get secondaryDark => const Color(0xFFC5C5F7);

  // === Status ===
  @override
  Color get error => const Color(0xFFEF6B67);
  @override
  Color get error50 => const Color(0xFF3A1F1E);
  @override
  Color get error300 => const Color(0xFFF29894);

  @override
  Color get success => const Color(0xFF4CC38A);
  @override
  Color get warning => const Color(0xFFF0B65A);

  // === Neutrals ===
  @override
  Color get neutral0 => const Color(0xFF1A1D1B);
  @override
  Color get neutral100 => const Color(0xFF2A2E2B);
  @override
  Color get neutral500 => const Color(0xFF8E8B84);
  @override
  Color get neutral900 => const Color(0xFFEDECE8);

  // === Backgrounds ===
  @override
  Color get background => const Color(0xFF111413);
  @override
  Color get scaffoldBackground => const Color(0xFF111413);
  @override
  Color get cardBackground => const Color(0xFF1A1D1B);
  @override
  Color get surface => const Color(0xFF1A1D1B);
  @override
  Color get dialogBackground => const Color(0xFF1F2320);
  @override
  Color get screenBasicsBG => const Color(0xFF111413);
  @override
  Color get screenBasicsHeader => const Color(0xFF16302A);
  @override
  Color get screenBasicsLine => const Color(0xFF2A2E2B);
  @override
  Color get screenBasicsLineWhite => const Color(0xFF1A1D1B);
  @override
  Color get screenBasicsHeaderBlack => const Color(0xFFEDECE8);
  @override
  Color get screenbasicMenu => const Color(0xFF1A1D1B);

  // === Text ===
  @override
  Color get textPrimary => const Color(0xFFEDECE8);
  @override
  Color get textSecondary => const Color(0xFFA8A59D);
  @override
  Color get textHint => const Color(0xFF6F6C66);
  @override
  Color get textBrand => const Color(0xFF26957C);
  @override
  Color get textTitle => const Color(0xFFEDECE8);
  @override
  Color get textSub => const Color(0xFFA8A59D);

  // === Grey scale ===
  @override
  Color get grey => const Color(0xFF8E8B84);
  @override
  Color get greyDark => const Color(0xFFBDBAB2);
  @override
  Color get greyExtraDark => const Color(0xFFEDECE8);
  @override
  Color get greyExtraDarkWithOpacity => const Color(0xD5EDECE8);
  @override
  Color get greySemiLight => const Color(0xFF1F2320);
  @override
  Color get greyExtraLight => const Color(0xFF232724);
  @override
  Color get greyLight => const Color(0xFF2A2E2B);

  // === Blues ===
  @override
  Color get blue => const Color(0xFF7B97F0);
  @override
  Color get blueLight => const Color(0xFF2A3560);
  @override
  Color get blueExtraLight => const Color(0xFF1C2238);

  // === Oranges ===
  @override
  Color orange = const Color(0xFFF0A65A);
  @override
  Color orangeFaded = const Color(0xFF4A3420);
  @override
  Color get orangeLight => const Color(0xFF3D2C1B);
  @override
  Color get orangeExtraLight => const Color(0xFF2A2017);
  @override
  Color get orangeDark => const Color(0xFFF7C48F);

  // === Greens ===
  @override
  Color get green => const Color(0xFF4CC38A);
  @override
  Color get greenLight => const Color(0xFF7FD3AA);
  @override
  Color get greenFaded => const Color(0xFF1E3A2D);
  @override
  Color get greenDark => const Color(0xFF8ADBB4);

  // === Others ===
  @override
  Color get btmNavSelectedIconColor => const Color(0xFF26957C);

  @override
  Color get white => const Color(0xFFFFFFFF);
  @override
  Color get transparent => Colors.transparent;

  @override
  Color get black => const Color(0xFFEDECE8);
  @override
  Color get lightBlack => const Color(0xFFBDBAB2);
  @override
  Color get blackWithOpacity => const Color(0x33000000);

  @override
  Color get cardBG => const Color(0xFF1A1D1B);
  @override
  Color get whitePlus => const Color(0xFF1F2320);
  @override
  Color get disablegray => const Color(0xFF4A4D4A);
  @override
  Color get lllustrationBG => const Color(0xFF16302A);

  // === Buttons ===
  @override
  Color get buttonPrimary => const Color(0xFF26957C);
  @override
  Color get buttonPrimaryDisable => const Color(0xFF2B6D5D);
  @override
  Color get buttonPrimaryError => const Color(0xFFEF6B67);
  @override
  Color get buttonPrimaryError50 => const Color(0xFF3A1F1E);
  @override
  Color get buttonPrimary50 => const Color(0xFF16302A);

  // === Icons ===
  @override
  Color get iconsActive => const Color(0xFF26957C);
  @override
  Color get iconsWhit => const Color(0xFFFFFFFF);
  @override
  Color get iconsBG => const Color(0xFF16302A);
  @override
  Color get iconsBGLocation => const Color(0x4DEDECE8);
  @override
  Color get iconDisabled => const Color(0xFF5A5D5A);
  @override
  Color get iconDownloaded => const Color(0xFF5A5D5A);

  // === Borders ===
  @override
  Color get border => const Color(0xFF2A2E2B);
  @override
  Color get borderActive => const Color(0xFF26957C);
  @override
  Color get borderDefault => const Color(0xFF3A3E3B);

  // === Keyboard ===
  @override
  Color get keyboardHrof => const Color(0xFFFFFFFF);
  @override
  Color get keyboardBG => const Color(0xFF2A2E2B);
  @override
  Color get keyboardBGHrof => const Color(0xFF3A3E3B);
  @override
  Color get keyboardBGHrof2 => const Color(0xFF4A4D4A);

  // === Shadows ===
  @override
  Color get containerShadow => const Color(0x33000000);
  @override
  Color get defaultButtonShadow => const Color(0x33000000);
  @override
  Color get defaultContainerShadow => const Color(0x33000000);
  @override
  Color get defaultStatesBarShadow => const Color(0x33000000);
  @override
  Color get shadow => const Color(0x66000000);
  @override
  Color get progressBackColor => const Color(0xFF2A2E2B);
  @override
  Color get progressValue => const Color(0xFF26957C);
  @override
  Color get progressBackground => const Color(0xFF2A2E2B);

  // === Overlays ===
  @override
  Color get overlayBGScreen => const Color(0x99000000);
  @override
  Color get overlayBrand85 => const Color(0xD926957C);
  @override
  Color get overlayBrand30 => const Color(0x4D26957C);
  @override
  Color get overlayBrand10 => const Color(0x1A26957C);
  @override
  Color get overlayIconBack => const Color(0x33FFFFFF);
  @override
  Color get overlayCarfEng => const Color(0xFF1A1D1B);

  // === Extra tokens ===
  @override
  Color cyan = const Color(0xFF5CC8E6);
  @override
  Color darkBlue = const Color(0xFF9DB2F4);
  @override
  Color red = const Color(0xFFEF6B67);
  @override
  Color redFaded = const Color(0xFF5A2C2A);
  @override
  Color pink = const Color(0xFFEC86B3);
  @override
  Color darkRed = const Color(0xFFF29894);
  @override
  Color darkYellow = const Color(0xFFF0B65A);
  @override
  Color purple = const Color(0xFF9B87F5);
  @override
  Color yellow = const Color(0xFFF5D772);
  @override
  Color get heavyBlueColor => const Color(0xFFEDECE8);
}
