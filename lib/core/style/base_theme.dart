import 'package:flutter/material.dart';

abstract class BaseTheme {
  String get name;
  ThemeData get appTheme;

  Color get primary;
  Color get primaryLight;
  Color get primaryDark;

  Color get secondary;
  Color get secondaryLight;
  Color get secondaryDark;

  Color get textHint;

  Color get background;
  Color get error;
  Color get success;

  Color get btmNavSelectedIconColor;

  Color get white;
  Color get transparent => Colors.transparent;

  Color get greyExtraLight;
  Color get greyLight;
  Color get greySemiLight;
  Color get greyDark;
  Color get greyExtraDark;
  Color get greyExtraDarkWithOpacity;
  Color get grey;

  Color get blueExtraLight;
  Color get blueLight;
  Color get blue;

  Color get orangeExtraLight;
  Color get orangeLight;
  Color get orangeDark;

  Color get progressBackColor;
  Color get containerShadow;
  Color get defaultButtonShadow;
  Color get defaultContainerShadow;
  Color get defaultStatesBarShadow;
  Color get black;
  Color get lightBlack;
  Color get blackWithOpacity;

  Color get green;
  Color get greenLight;
  Color get greenFaded;
  Color get greenDark;
  Color get heavyBlueColor;
  Color get darkGreen;

  Color darkRed = const Color(0xffFF2300);
  Color orange = const Color(0xffFF5F00);
  Color orangeFaded = const Color(0xffffcea1);
  Color cyan = const Color(0xff00C3FF);
  Color darkBlue = const Color(0xff2465ae);
  Color red = const Color(0xffF30A0A);
  Color redFaded = const Color(0xD2FA7878);
  Color pink = const Color(0xFFF448CD);
  Color darkYellow = const Color(0xffFCC046);
  Color yellow = const Color(0xffFFF700);
  Color purple = const Color(0xff6100D6);
  
  
  // --- Brand Colors ---

  Color get primary50;
  Color get primary200;
  Color get primary300;
  Color get primary400;
  Color get primary600;
  Color get primary700;


  // --- Neutral Palette ---
  Color get neutral0;
  Color get neutral100;
  Color get neutral500;
  Color get neutral900;

  // --- Text Colors ---
  Color get textPrimary;
  Color get textSecondary;
  Color get textBrand;
  Color get textTitle;
  Color get textSub;

  // --- Error / Success / Warning ---
  Color get error50;
  Color get error300;
  Color get warning;

  // --- Backgrounds ---
  Color get scaffoldBackground;
  Color get cardBackground;
  Color get surface;
  Color get dialogBackground;
  Color get screenBasicsBG;
  Color get screenBasicsHeader;
  Color get screenBasicsLine;
  Color get screenBasicsLineWhite;
  Color get screenBasicsHeaderBlack;
  Color get screenbasicMenu;

  // --- Overlays ---
  Color get overlayBGScreen;
  Color get overlayBrand85;
  Color get overlayBrand30;
  Color get overlayBrand10;
  Color get overlayIconBack;
  Color get overlayCarfEng;

  // --- Buttons ---
  Color get buttonPrimary;
  Color get buttonPrimaryDisable;
  Color get buttonPrimaryError;
  Color get buttonPrimaryError50;
  Color get buttonPrimary50;

  // --- Icons ---
  Color get iconsActive;
  Color get iconsWhit;
  Color get iconsBG;
  Color get iconsBGLocation;
  Color get iconDisabled;
  Color get iconDownloaded;

  // --- Borders ---
  Color get border;
  Color get borderActive;
  Color get borderDefault;

  // --- Keyboard ---
  Color get keyboardHrof;
  Color get keyboardBG;
  Color get keyboardBGHrof;
  Color get keyboardBGHrof2;

  // --- Shadows ---
  Color get shadow;


  // --- Misc Colors ---
  Color get lllustrationBG;
  Color get cardBG;
  Color get whitePlus;
  Color get disablegray;

  // --- Progress ---
  Color get progressBackground;
  Color get progressValue;
}
