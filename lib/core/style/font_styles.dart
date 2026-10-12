import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';

class AppFonts {
  AppFonts._();
  static const String defaultFont = tajawal;

  static const String tajawal = 'Tajawal';
}

class FontWeights {
  static const FontWeight thin = FontWeight.w100;
  static const FontWeight extraLight = FontWeight.w200;
  static const FontWeight light = FontWeight.w300;
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight extraBold = FontWeight.w800;
  static const FontWeight black = FontWeight.w900;
}

/// Naming should be as follows: (font size, font weight, color, text decoration)
class TextStyles {
  TextStyles._();

  /// Base style in the current theme's primary text color. Built on each call
  /// so it follows light/dark switches.
  static TextStyle _base(
    double size,
    FontWeight weight, {
    TextDecoration? decoration,
    double? decorationThickness,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: appColors.textPrimary,
      fontFamily: AppFonts.defaultFont,
      decoration: decoration,
      decorationThickness: decorationThickness,
    );
  }

  static TextStyle get font14BlackBold => _base(14, FontWeights.bold);

  static TextStyle get titleB16 {
    return TextStyle(
      color: appColors.textTitle,
      fontSize: 16,
      fontFamily: 'Tajawal',
      fontWeight: FontWeight.w700,
      height: 1.50,
    );
  }

  static TextStyle get descriptionB14 {
    return TextStyle(
      color: appColors.textTitle,
      fontSize: 14,
      fontFamily: 'Tajawal',
      fontWeight: FontWeight.w700,
      height: 1.57,
    );
  }

  static TextStyle get descriptionM14 {
    return TextStyle(
      color: appColors.textSub,
      fontSize: 14,
      fontFamily: 'Tajawal',
      fontWeight: FontWeight.w500,
      height: 1.57,
    );
  }

  static TextStyle get buttonB {
    return TextStyle(
      color: appColors.white,
      fontSize: 16,
      fontFamily: 'Tajawal',
      fontWeight: FontWeight.w700,
      height: 1.50,
    );
  }

  static TextStyle get font14BlackMedium => _base(14, FontWeights.medium);
  static TextStyle get font14BlackRegular => _base(14, FontWeights.regular);
  static TextStyle get font16BlackBold => _base(16, FontWeights.bold);
  static TextStyle get font16BlackSemiBold => _base(16, FontWeights.semiBold);
  static TextStyle get font12BlackLight => _base(12, FontWeights.light);
  static TextStyle get font12BlackBold => _base(12, FontWeights.bold);
  static TextStyle get font16BlackRegular => _base(16, FontWeights.regular);
  static TextStyle get font16PrimaryRegularUnderlined => _base(
    16,
    FontWeights.regular,
    decoration: TextDecoration.underline,
    decorationThickness: 3,
  );
  static TextStyle get font18BlackExtraBold => _base(18, FontWeights.extraBold);
  static TextStyle get font18BlackRegular => _base(18, FontWeights.regular);
  static TextStyle get font18BlackBold => _base(18, FontWeights.bold);
  static TextStyle get font20blackSemiBold => _base(20, FontWeights.semiBold);
  static TextStyle get font22BlackBlack => _base(22, FontWeights.black);
}

class FontSize {
  const FontSize._();

  static double s8 = 8.0;
  static double s10 = 10.0;
  static double s11 = 11.0;
  static double s12 = 12.0;
  static double s13 = 13.0;
  static double s14 = 14.0;
  static double s16 = 16.0;
  static double s17 = 17.0;
  static double s18 = 18.0;
  static double s20 = 20.0;
  static double s22 = 22.0;
  static double s24 = 24.0;
  static double s28 = 28.0;
  static double s32 = 32.0;
  static double s40 = 40.0;
  static double s50 = 50.0;
  static double s56 = 56.0;
}
