import 'package:flutter/material.dart';

import 'light_theme.dart';
import '../base_theme.dart';
import 'package:flutter/material.dart';

class LightTheme implements BaseTheme {
  @override
  String get name => "light";

  @override
  ThemeData get appTheme => ThemeData.light();

  // === Primary / Secondary ===
  @override
  Color get primary => const Color(0xFF20A566);
  @override
  Color get primaryLight => const Color(0xFFDEF2E9);
  @override
  Color get primaryDark => const Color(0xFF0A0A10);
  @override
  Color get darkGreen => const Color(0xff093F25);

  @override
  Color get primary50 => const Color(0xffE9F6F0);
  @override
  Color get primary200 => const Color(0xFF98D6B9);
  @override
  Color get primary300 => const Color(0xff6AC398);
  @override
  Color get primary400 => const Color(0xff4DB785);
  @override
  Color get primary600 => const Color(0xFF1D965D);
  @override
  Color get primary700 => const Color(0xff177548);

  @override
  Color get secondary => const Color(0xFF596097);
  @override
  Color get secondaryLight => const Color(0xFFECF0FD);
  @override
  Color get secondaryDark => const Color(0xFF202244);

  // === Status ===
  @override
  Color get error => const Color(0xffE57373);
  @override
  Color get error50 => const Color(0xffFCF1F1);
  @override
  Color get error300 => const Color(0xffE57373);

  @override
  Color get success => const Color(0xFF388E3C);
  @override
  Color get warning => const Color(0xFFFBC02D);

  // === Neutrals ===
  @override
  Color get neutral0 => const Color(0xFFFFFFFF);
  @override
  Color get neutral100 => const Color(0xffD4D4D4);
  @override
  Color get neutral500 => const Color(0xFF757575);
  @override
  Color get neutral900 => const Color(0xFF313131);

  // === Backgrounds ===
  @override
  Color get background => const Color(0xffF9F9F9);
  @override
  Color get scaffoldBackground => const Color(0xFFF9F9FB);
  @override
  Color get cardBackground => Colors.white;
  @override
  Color get surface => Colors.white;
  @override
  Color get dialogBackground => Colors.white;
  @override
  Color get screenBasicsBG => const Color(0xFFF5F5F5);
  @override
  Color get screenBasicsHeader => const Color(0xFFDEF2E9);
  @override
  Color get screenBasicsLine => const Color(0xFFD5D5D5);
  @override
  Color get screenBasicsLineWhite => const Color(0xFFFFFFFF);
  @override
  Color get screenBasicsHeaderBlack => const Color(0xFF313131);
  @override
  Color get screenbasicMenu => const Color(0xFFFFFFFF);

  // === Text ===
  @override
  Color get textPrimary => const Color(0xFF212121);
  @override
  Color get textSecondary => const Color(0xFF616161);
  @override
  Color get textHint => const Color(0xFF9E9E9E);
  @override
  Color get textBrand => const Color(0xFF20A566);
  @override
  Color get textTitle => const Color(0xFF313131);
  @override
  Color get textSub => const Color(0xFF6A6A6A);

  // === Grey scale ===
  @override
  Color get grey => const Color(0xFF979898);
  @override
  Color get greyDark => const Color(0xff565859);
  @override
  Color get greyExtraDark => const Color(0xFF2A2C2D);
  @override
  Color get greyExtraDarkWithOpacity => const Color(0xD52A2C2D);
  @override
  Color get greySemiLight => const Color(0xFFFDFDFD);
  @override
  Color get greyExtraLight => const Color(0xFFF6F6F6);
  @override
  Color get greyLight => const Color(0xFFDCDDDD);

  // === Blues ===
  @override
  Color get blue => const Color(0xFF3E6DEF);
  @override
  Color get blueLight => const Color(0xFFC3D2FA);
  @override
  Color get blueExtraLight => const Color(0xFFECF0FD);

  // === Oranges ===
  @override
  Color get orange => const Color(0xffFF5F00);
  @override
  Color get orangeFaded => const Color(0xffffcea1);
  @override
  Color get orangeLight => const Color(0xFFFFE3BE);
  @override
  Color get orangeExtraLight => const Color(0xFFFFF6EA);
  @override
  Color get orangeDark => const Color(0xFFFFF6EA);

  // === Greens ===
  @override
  Color get green => const Color(0xff21A42E);
  @override
  Color get greenLight => const Color(0xFF36FFA5);
  @override
  Color get greenFaded => const Color(0xCF8AD5AE);
  @override
  Color get greenDark => const Color(0xCF258150);

  // === Others ===
  @override
  Color get btmNavSelectedIconColor => const Color(0xFF596097);

  @override
  Color get white => const Color(0xFFFFFFFF);
  @override
  Color get transparent => Colors.transparent;

  @override
  Color get black => Colors.black;
  @override
  Color get lightBlack => const Color(0xFF606268);
  @override
  Color get blackWithOpacity => const Color(0x33000000);

  @override
  Color get cardBG => const Color(0xFFFFFFFF);
  @override
  Color get whitePlus => const Color(0xFFFFFFFF);
  @override
  Color get disablegray => const Color(0xFFBDBDBD);
  @override
  Color get lllustrationBG => const Color(0xFFDEF2E9);

  // === Buttons ===
  @override
  Color get buttonPrimary => const Color(0xFF20A566);
  @override
  Color get buttonPrimaryDisable => const Color(0xFF98D6B9);
  @override
  Color get buttonPrimaryError => const Color(0xffE57373);
  @override
  Color get buttonPrimaryError50 => const Color(0xffFCF1F1);
  @override
  Color get buttonPrimary50 => const Color(0xffE9F6F0);

  // === Icons ===
  @override
  Color get iconsActive => const Color(0xFF20A566);
  @override
  Color get iconsWhit => const Color(0xFFFFFFFF);
  @override
  Color get iconsBG => const Color(0xFFDEF2E9);
  @override
  Color get iconsBGLocation => const Color(0x4D313131);
  @override
  Color get iconDisabled => const Color(0xFFA3A3A3);
  @override
  Color get iconDownloaded => const Color(0xFFA3A3A3);

  // === Borders ===
  @override
  Color get border => const Color(0xFFE0E0E0);
  @override
  Color get borderActive => const Color(0xFF20A566);
  @override
  Color get borderDefault => const Color(0xFFA3A3A3);

  // === Keyboard ===
  @override
  Color get keyboardHrof => const Color(0xFF000000);
  @override
  Color get keyboardBG => const Color(0xff969A9D);
  @override
  Color get keyboardBGHrof => const Color(0xFFFCFCFE);
  @override
  Color get keyboardBGHrof2 => const Color(0xFFABB0BA);

  // === Shadows ===
  @override
  Color get containerShadow => const Color(0x66BBBBBB);
  @override
  Color get defaultButtonShadow => const Color(0x17000000);
  @override
  Color get defaultContainerShadow => const Color(0x26252526);
  @override
  Color get defaultStatesBarShadow => const Color(0x27000000);
  @override
  Color get shadow => Colors.black12;
  @override
  Color get progressBackColor => const Color(0x5A7388A9);
  @override
  Color get progressValue => const Color(0xFF20A566);

  // === Overlays ===
  @override
  Color get overlayBGScreen => const Color(0x7f000000);
  @override
  Color get overlayBrand85 => const Color(0xD920A566);
  @override
  Color get overlayBrand30 => const Color(0x4D20A566);
  @override
  Color get overlayBrand10 => const Color(0x1A20A566);
  @override
  Color get overlayIconBack => const Color(0x33FFFFFF);
  @override
  Color get overlayCarfEng => const Color(0xffffffff);

  // === Extra tokens ===
  @override
  Color cyan = const Color(0xff00C3FF);
  @override
  Color darkBlue = const Color(0xff2465ae);
  @override
  Color red = const Color(0xffF30A0A);
  @override
  Color redFaded = const Color(0xD2FA7878);
  @override
  Color pink = const Color(0xFFF448CD);
  @override
  Color darkRed = const Color(0xffFF2300);
  @override
  Color darkYellow = const Color(0xffFCC046);
  @override
  Color purple = const Color(0xff6100D6);
  @override
  Color yellow = const Color(0xffFFF700);
  @override
  Color get heavyBlueColor => const Color(0xff000000);

  @override
  set orange(Color orange) {}

  @override
  set orangeFaded(Color orangeFaded) {}

  @override
  Color get progressBackground => throw UnimplementedError();
}
