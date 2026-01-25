import 'package:flutter/material.dart';

import '../light_mode/light_theme.dart';
import '../base_theme.dart';
import 'dark_theme.dart';

class DarkTheme implements BaseTheme {
  @override
  ThemeData get appTheme => darkApplicationTheme;
  @override
  String get name => "dark";

  @override
  Color get primary => const Color(0xFFFFFFFF);
  @override
  Color get darkGreen => const Color(0xFFddddFF);
  @override
  Color get btmNavSelectedIconColor => const Color(0xFFFFFFFF);
  @override
  Color get primaryLight => const Color(0xFFFFFFFF);
  @override
  Color get primaryDark => const Color(0xFFFFFFFF);

  @override
  Color get secondary => const Color(0xFF7C83B6);
  @override
  Color get secondaryLight => const Color(0xFF1A2E64);
  @override
  Color get secondaryDark => const Color(0xFF3B3F52);
  @override
  Color get textHint => const Color(0xFF223263);
  @override
  Color get background => const Color(0xFF121212);

  @override
  Color get error => const Color(0xFFE37171);

  @override
  Color get success => const Color(0xFF7ADD86);

  @override
  Color get white => Colors.black;
  @override
  Color get transparent => Colors.transparent;

  @override
  // TODO: implement grey
  Color get grey => const Color(0xFF979898);

  @override
  // TODO: implement greyDark
  Color get greyDark => const Color(0xFFDCDDDD);
  @override
  // TODO: implement greySemiLight
  Color get greySemiLight => const Color(0xFF1E1E1F);
  @override
  // TODO: implement greyExtraDark
  Color get greyExtraDark => const Color(0xFFFDFDFD);

  @override
  // TODO: implement greyExtraDarkWithOpacity
  Color get greyExtraDarkWithOpacity => const Color(0xD5FDFDFD);

  @override
  // TODO: implement greyExtraLight
  Color get greyExtraLight => const Color(0xFF343536);

  @override
  // TODO: implement greyLight
  Color get greyLight => const Color(0xFF565859);

  @override
  // TODO: implement blue
  Color get blue => const Color(0xFF658AF2);

  @override
  // TODO: implement blueExtraLight
  Color get blueExtraLight => const Color(0xFF1A2E64);

  @override
  // TODO: implement blueLight
  Color get blueLight => const Color(0xFF223C83);

  @override
  // TODO: implement orangeExtraLight
  Color get orangeExtraLight => const Color(0xFF684513);

  @override
  // TODO: implement orangeLight
  Color get orangeLight => const Color(0xFF8C5B19);
  @override
  // TODO: implement orangeLight
  Color get orangeDark => const Color(0xff3F2B21);

  @override
  // TODO: implement containerShadow
  Color get containerShadow => const Color(0x663C3C3C); // 40%

  @override
  // TODO: implement defaultButtonShadow
  Color get defaultButtonShadow => const Color(0x17000000); // 9%

  @override
  // TODO: implement defaultContainerShadow
  Color get defaultContainerShadow => const Color(0x26222222); // 15%

  @override
  // TODO: implement defaultStatesBarShadow
  Color get defaultStatesBarShadow => const Color(0x271A1A1A); // 15.3%

  @override
  // TODO: implement progressBackColor
  Color get progressBackColor => const Color(0xFF4B5E70);

  @override
  // TODO: implement black
  Color get black => Colors.white;
  @override
  // TODO: implement black
  Color get lightBlack => const Color(0xFF606268);

  @override
  // TODO: implement blackWithOpacity
  Color get blackWithOpacity => const Color(0x331A1A1A);

  @override
  // TODO: implement green
  Color get green => const Color(0xFF3ECF4F);

  @override
  // TODO: implement greenDark
  Color get greenDark => const Color(0xCF1B5E3D);

  @override
  // TODO: implement greenFaded
  Color get greenFaded => const Color(0xCF72C59C);

  @override
  // TODO: implement greenLight
  Color get greenLight => const Color(0xFF5EFFB8);

  @override
  Color cyan = const Color(0xff00C3FF);

  @override
  Color heavyBlueColor = const Color(0xffffffff);

  @override
  Color red = const Color(0xffF30A0A);

  @override
  Color darkBlue = const Color(0xff2465ae);

  @override
  Color darkRed = const Color(0xffFF2300);

  @override
  Color darkYellow = const Color(0xffFCC046);

  @override
  Color orange = const Color(0xffFF5F00);

  @override
  Color orangeFaded = const Color(0xffffcea1);

  @override
  Color pink = const Color(0xFFF448CD);

  @override
  Color purple = const Color(0xff6100D6);

  @override
  Color redFaded = const Color(0xD2FA7878);

  @override
  Color yellow = const Color(0xffFFF700);

  @override
  // TODO: implement cardBackground
  Color get cardBackground => throw UnimplementedError();

  @override
  // TODO: implement dialogBackground
  Color get dialogBackground => throw UnimplementedError();

  @override
  // TODO: implement error300
  Color get error300 => throw UnimplementedError();

  @override
  // TODO: implement error50
  Color get error50 => throw UnimplementedError();

  @override
  // TODO: implement neutral0
  Color get neutral0 => throw UnimplementedError();

  @override
  // TODO: implement neutral100
  Color get neutral100 => throw UnimplementedError();

  @override
  // TODO: implement neutral500
  Color get neutral500 => throw UnimplementedError();

  @override
  // TODO: implement neutral900
  Color get neutral900 => throw UnimplementedError();

  @override
  // TODO: implement overlayBGScreen
  Color get overlayBGScreen => throw UnimplementedError();

  @override
  // TODO: implement overlayBrand10
  Color get overlayBrand10 => throw UnimplementedError();

  @override
  // TODO: implement overlayBrand30
  Color get overlayBrand30 => throw UnimplementedError();

  @override
  // TODO: implement overlayBrand85
  Color get overlayBrand85 => throw UnimplementedError();

  @override
  // TODO: implement primary200
  Color get primary200 => throw UnimplementedError();

  @override
  // TODO: implement primary300
  Color get primary300 => throw UnimplementedError();

  @override
  // TODO: implement primary400
  Color get primary400 => throw UnimplementedError();

  @override
  // TODO: implement primary50
  Color get primary50 => throw UnimplementedError();

  @override
  // TODO: implement primary600
  Color get primary600 => throw UnimplementedError();

  @override
  // TODO: implement primary700
  Color get primary700 => throw UnimplementedError();

  @override
  // TODO: implement scaffoldBackground
  Color get scaffoldBackground => throw UnimplementedError();

  @override
  // TODO: implement shadow
  Color get shadow => throw UnimplementedError();

  @override
  // TODO: implement surface
  Color get surface => throw UnimplementedError();

  @override
  // TODO: implement textPrimary
  Color get textPrimary => throw UnimplementedError();

  @override
  // TODO: implement textSecondary
  Color get textSecondary => throw UnimplementedError();

  @override
  // TODO: implement border
  Color get border => throw UnimplementedError();

  @override
  // TODO: implement borderActive
  Color get borderActive => throw UnimplementedError();

  @override
  // TODO: implement borderDefault
  Color get borderDefault => throw UnimplementedError();

  @override
  // TODO: implement buttonPrimary
  Color get buttonPrimary => throw UnimplementedError();

  @override
  // TODO: implement buttonPrimary50
  Color get buttonPrimary50 => throw UnimplementedError();

  @override
  // TODO: implement buttonPrimaryDisable
  Color get buttonPrimaryDisable => throw UnimplementedError();

  @override
  // TODO: implement buttonPrimaryError
  Color get buttonPrimaryError => throw UnimplementedError();

  @override
  // TODO: implement buttonPrimaryError50
  Color get buttonPrimaryError50 => throw UnimplementedError();

  @override
  // TODO: implement cardBG
  Color get cardBG => throw UnimplementedError();

  @override
  // TODO: implement disablegray
  Color get disablegray => throw UnimplementedError();

  @override
  // TODO: implement iconDisabled
  Color get iconDisabled => throw UnimplementedError();

  @override
  // TODO: implement iconDownloaded
  Color get iconDownloaded => throw UnimplementedError();

  @override
  // TODO: implement iconsActive
  Color get iconsActive => throw UnimplementedError();

  @override
  // TODO: implement iconsBG
  Color get iconsBG => throw UnimplementedError();

  @override
  // TODO: implement iconsBGLocation
  Color get iconsBGLocation => throw UnimplementedError();

  @override
  // TODO: implement iconsWhit
  Color get iconsWhit => throw UnimplementedError();

  @override
  // TODO: implement keyboardBG
  Color get keyboardBG => throw UnimplementedError();

  @override
  // TODO: implement keyboardBGHrof
  Color get keyboardBGHrof => throw UnimplementedError();

  @override
  // TODO: implement keyboardBGHrof2
  Color get keyboardBGHrof2 => throw UnimplementedError();

  @override
  // TODO: implement keyboardHrof
  Color get keyboardHrof => throw UnimplementedError();

  @override
  // TODO: implement lllustrationBG
  Color get lllustrationBG => throw UnimplementedError();

  @override
  // TODO: implement overlayCarfEng
  Color get overlayCarfEng => throw UnimplementedError();

  @override
  // TODO: implement overlayIconBack
  Color get overlayIconBack => throw UnimplementedError();

  @override
  // TODO: implement progressBackground
  Color get progressBackground => throw UnimplementedError();

  @override
  // TODO: implement progressValue
  Color get progressValue => throw UnimplementedError();

  @override
  // TODO: implement screenBasicsBG
  Color get screenBasicsBG => throw UnimplementedError();

  @override
  // TODO: implement screenBasicsHeader
  Color get screenBasicsHeader => throw UnimplementedError();

  @override
  // TODO: implement screenBasicsHeaderBlack
  Color get screenBasicsHeaderBlack => throw UnimplementedError();

  @override
  // TODO: implement screenBasicsLine
  Color get screenBasicsLine => throw UnimplementedError();

  @override
  // TODO: implement screenBasicsLineWhite
  Color get screenBasicsLineWhite => throw UnimplementedError();

  @override
  // TODO: implement screenbasicMenu
  Color get screenbasicMenu => throw UnimplementedError();

  @override
  // TODO: implement textBrand
  Color get textBrand => throw UnimplementedError();

  @override
  // TODO: implement textSub
  Color get textSub => throw UnimplementedError();

  @override
  // TODO: implement textTitle
  Color get textTitle => throw UnimplementedError();

  @override
  // TODO: implement warning
  Color get warning => throw UnimplementedError();

  @override
  // TODO: implement whitePlus
  Color get whitePlus => throw UnimplementedError();
}
