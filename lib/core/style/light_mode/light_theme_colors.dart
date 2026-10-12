import 'package:flutter/material.dart';

import '../base_theme.dart';
import 'light_theme.dart';

/// Calm light palette: warm off-white surfaces, pine-green brand.
class LightTheme implements BaseTheme {
  @override
  String get name => "light";

  @override
  ThemeData get appTheme => lightApplicationTheme;

  // === Primary / Secondary ===
  @override
  Color get primary => const Color(0xFF0E7C66);
  @override
  Color get primaryLight => const Color(0xFFE4F2EE);
  @override
  Color get primaryDark => const Color(0xFF0B4F44);
  @override
  Color get darkGreen => const Color(0xFF0B4F44);

  @override
  Color get primary50 => const Color(0xFFE4F2EE);
  @override
  Color get primary200 => const Color(0xFFA6D6CA);
  @override
  Color get primary300 => const Color(0xFF6FBDA9);
  @override
  Color get primary400 => const Color(0xFF3FA088);
  @override
  Color get primary600 => const Color(0xFF0C6B58);
  @override
  Color get primary700 => const Color(0xFF0B5A4B);

  @override
  Color get secondary => const Color(0xFF5B5BD6);
  @override
  Color get secondaryLight => const Color(0xFFEEEEFB);
  @override
  Color get secondaryDark => const Color(0xFF2E2E7A);

  // === Status ===
  @override
  Color get error => const Color(0xFFD9534F);
  @override
  Color get error50 => const Color(0xFFFBEDEC);
  @override
  Color get error300 => const Color(0xFFE88A87);

  @override
  Color get success => const Color(0xFF2E9E6B);
  @override
  Color get warning => const Color(0xFFE9A23B);

  // === Neutrals ===
  @override
  Color get neutral0 => const Color(0xFFFFFFFF);
  @override
  Color get neutral100 => const Color(0xFFE2E0DA);
  @override
  Color get neutral500 => const Color(0xFF7A776F);
  @override
  Color get neutral900 => const Color(0xFF2B2A27);

  // === Backgrounds ===
  @override
  Color get background => const Color(0xFFF6F5F1);
  @override
  Color get scaffoldBackground => const Color(0xFFF6F5F1);
  @override
  Color get cardBackground => const Color(0xFFFFFFFF);
  @override
  Color get surface => const Color(0xFFFFFFFF);
  @override
  Color get dialogBackground => const Color(0xFFFFFFFF);
  @override
  Color get screenBasicsBG => const Color(0xFFF6F5F1);
  @override
  Color get screenBasicsHeader => const Color(0xFFE4F2EE);
  @override
  Color get screenBasicsLine => const Color(0xFFE2E0DA);
  @override
  Color get screenBasicsLineWhite => const Color(0xFFFFFFFF);
  @override
  Color get screenBasicsHeaderBlack => const Color(0xFF2B2A27);
  @override
  Color get screenbasicMenu => const Color(0xFFFFFFFF);

  // === Text ===
  @override
  Color get textPrimary => const Color(0xFF1C1B19);
  @override
  Color get textSecondary => const Color(0xFF6B6860);
  @override
  Color get textHint => const Color(0xFFA19E96);
  @override
  Color get textBrand => const Color(0xFF0E7C66);
  @override
  Color get textTitle => const Color(0xFF1C1B19);
  @override
  Color get textSub => const Color(0xFF6B6860);

  // === Grey scale ===
  @override
  Color get grey => const Color(0xFF9A978F);
  @override
  Color get greyDark => const Color(0xFF5A5852);
  @override
  Color get greyExtraDark => const Color(0xFF2B2A27);
  @override
  Color get greyExtraDarkWithOpacity => const Color(0xD52B2A27);
  @override
  Color get greySemiLight => const Color(0xFFFBFAF8);
  @override
  Color get greyExtraLight => const Color(0xFFF1EFEA);
  @override
  Color get greyLight => const Color(0xFFE2E0DA);

  // === Blues ===
  @override
  Color get blue => const Color(0xFF4C6FE0);
  @override
  Color get blueLight => const Color(0xFFC9D5F7);
  @override
  Color get blueExtraLight => const Color(0xFFEDF1FC);

  // === Oranges ===
  @override
  Color orange = const Color(0xFFE08A2E);
  @override
  Color orangeFaded = const Color(0xFFF6D9B5);
  @override
  Color get orangeLight => const Color(0xFFFBE6CB);
  @override
  Color get orangeExtraLight => const Color(0xFFFDF4E8);
  @override
  Color get orangeDark => const Color(0xFFB86A17);

  // === Greens ===
  @override
  Color get green => const Color(0xFF2E9E6B);
  @override
  Color get greenLight => const Color(0xFF7FD3AA);
  @override
  Color get greenFaded => const Color(0xFFBFE5D2);
  @override
  Color get greenDark => const Color(0xFF1F7A51);

  // === Others ===
  @override
  Color get btmNavSelectedIconColor => const Color(0xFF0E7C66);

  @override
  Color get white => const Color(0xFFFFFFFF);
  @override
  Color get transparent => Colors.transparent;

  @override
  Color get black => const Color(0xFF1C1B19);
  @override
  Color get lightBlack => const Color(0xFF5A5852);
  @override
  Color get blackWithOpacity => const Color(0x33000000);

  @override
  Color get cardBG => const Color(0xFFFFFFFF);
  @override
  Color get whitePlus => const Color(0xFFFFFFFF);
  @override
  Color get disablegray => const Color(0xFFC4C1BA);
  @override
  Color get lllustrationBG => const Color(0xFFE4F2EE);

  // === Buttons ===
  @override
  Color get buttonPrimary => const Color(0xFF0E7C66);
  @override
  Color get buttonPrimaryDisable => const Color(0xFFA6D6CA);
  @override
  Color get buttonPrimaryError => const Color(0xFFD9534F);
  @override
  Color get buttonPrimaryError50 => const Color(0xFFFBEDEC);
  @override
  Color get buttonPrimary50 => const Color(0xFFE4F2EE);

  // === Icons ===
  @override
  Color get iconsActive => const Color(0xFF0E7C66);
  @override
  Color get iconsWhit => const Color(0xFFFFFFFF);
  @override
  Color get iconsBG => const Color(0xFFE4F2EE);
  @override
  Color get iconsBGLocation => const Color(0x4D2B2A27);
  @override
  Color get iconDisabled => const Color(0xFFB0ADA5);
  @override
  Color get iconDownloaded => const Color(0xFFB0ADA5);

  // === Borders ===
  @override
  Color get border => const Color(0xFFECEAE4);
  @override
  Color get borderActive => const Color(0xFF0E7C66);
  @override
  Color get borderDefault => const Color(0xFFD6D3CC);

  // === Keyboard ===
  @override
  Color get keyboardHrof => const Color(0xFF000000);
  @override
  Color get keyboardBG => const Color(0xFF969A9D);
  @override
  Color get keyboardBGHrof => const Color(0xFFFCFCFE);
  @override
  Color get keyboardBGHrof2 => const Color(0xFFABB0BA);

  // === Shadows ===
  @override
  Color get containerShadow => const Color(0x1A2B2A27);
  @override
  Color get defaultButtonShadow => const Color(0x12000000);
  @override
  Color get defaultContainerShadow => const Color(0x14000000);
  @override
  Color get defaultStatesBarShadow => const Color(0x14000000);
  @override
  Color get shadow => const Color(0x332B2A27);
  @override
  Color get progressBackColor => const Color(0xFFECEAE4);
  @override
  Color get progressValue => const Color(0xFF0E7C66);
  @override
  Color get progressBackground => const Color(0xFFECEAE4);

  // === Overlays ===
  @override
  Color get overlayBGScreen => const Color(0x7F000000);
  @override
  Color get overlayBrand85 => const Color(0xD90E7C66);
  @override
  Color get overlayBrand30 => const Color(0x4D0E7C66);
  @override
  Color get overlayBrand10 => const Color(0x1A0E7C66);
  @override
  Color get overlayIconBack => const Color(0x33FFFFFF);
  @override
  Color get overlayCarfEng => const Color(0xFFFFFFFF);

  // === Extra tokens ===
  @override
  Color cyan = const Color(0xFF1A9FC4);
  @override
  Color darkBlue = const Color(0xFF2F4FB0);
  @override
  Color red = const Color(0xFFD9534F);
  @override
  Color redFaded = const Color(0xFFF2B8B6);
  @override
  Color pink = const Color(0xFFD9558F);
  @override
  Color darkRed = const Color(0xFFB23A36);
  @override
  Color darkYellow = const Color(0xFFE9A23B);
  @override
  Color purple = const Color(0xFF6E56CF);
  @override
  Color yellow = const Color(0xFFF2C94C);
  @override
  Color get heavyBlueColor => const Color(0xFF1C1B19);
}
