import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../font_styles.dart';

ThemeData get lightApplicationTheme {
  print("dasdasdasdsadasd");
  return ThemeData(
    useMaterial3: true,
    primaryColor: appColors.primary,
    canvasColor: appColors.white,
    fontFamily: AppFonts.defaultFont,
    primaryColorLight: appColors.primaryLight,
    primaryColorDark: appColors.primaryDark,
    indicatorColor: appColors.primary,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    disabledColor: appColors.greyExtraDark,
    splashColor: appColors.primaryLight.withOpacity(0.3),
    highlightColor: appColors.primaryLight.withOpacity(0.1),
    scaffoldBackgroundColor: appColors.screenBasicsBG,
    colorScheme: ColorScheme.fromSeed(
      seedColor: appColors.primary,
      primary: appColors.primary,
      secondary: appColors.secondary,
    ),
    datePickerTheme: DatePickerThemeData(
      headerBackgroundColor: appColors.primary,
      headerForegroundColor: appColors.white,
      rangePickerHeaderForegroundColor: appColors.heavyBlueColor,
      inputDecorationTheme: InputDecorationTheme(
        floatingLabelStyle: TextStyle(fontSize: 18),
        fillColor: appColors.white,
        filled: true,
        errorMaxLines: 2,
        focusColor: appColors.primaryDark,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 6),
        hintStyle: TextStyles.font14BlackMedium.copyWith(
          color: appColors.greyExtraDarkWithOpacity,
        ),
        activeIndicatorBorder: BorderSide(color: appColors.grey),
        outlineBorder: BorderSide(color: appColors.grey),
      ),
    ),

    dividerTheme: DividerThemeData(color: appColors.greyLight, space: 16),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(appColors.primary),
      trackColor: WidgetStateProperty.all(appColors.white),
    ),
    cardTheme: CardThemeData(
      color: appColors.grey,
      surfaceTintColor: appColors.grey,
      shadowColor: appColors.containerShadow,
      elevation: 3,
    ),
    appBarTheme: AppBarTheme(
      surfaceTintColor: appColors.greySemiLight,
      backgroundColor: appColors.greySemiLight,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: appColors.primaryLight,
      backgroundColor: appColors.white,
      height: 65,
      surfaceTintColor: appColors.white,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      indicatorShape: CircleBorder(
        side: BorderSide(color: appColors.primaryLight),
      ),
      elevation: 10,
    ),
    tabBarTheme: TabBarThemeData(
      labelPadding: const EdgeInsets.symmetric(horizontal: 8),
      labelColor: appColors.primary,
      dividerColor: appColors.transparent,
      labelStyle: TextStyles.font14BlackBold.copyWith(
        fontFamily: AppFonts.defaultFont,
      ),
      indicatorColor: appColors.primary,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        border: Border(bottom: BorderSide(color: appColors.primary, width: 2)),
      ),
      unselectedLabelColor: appColors.greyDark,
      overlayColor: WidgetStateProperty.all(appColors.greyLight),
      unselectedLabelStyle: TextStyles.font14BlackMedium.copyWith(
        fontFamily: AppFonts.defaultFont,
      ),
    ),
    buttonTheme: ButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      disabledColor: appColors.greyLight,
      buttonColor: appColors.primary,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: appColors.primary),
          ),
        ),
        foregroundColor: WidgetStateProperty.all(appColors.white),
        shadowColor: WidgetStateProperty.all(
          appColors.primaryDark.withOpacity(0.1),
        ),
        elevation: WidgetStateProperty.all(2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: appColors.white,
      surfaceTintColor: appColors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: appColors.white,
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    radioTheme: RadioThemeData(),
    textTheme: TextTheme(),
    iconTheme: IconThemeData(size: 24),
    // input decoration theme (text form field)
    inputDecorationTheme: InputDecorationTheme(
      floatingLabelStyle: TextStyle(fontSize: 18),
      fillColor: appColors.white,
      filled: true,
      errorMaxLines: 2,
      focusColor: appColors.primaryDark,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 6),
      hintStyle: TextStyles.font14BlackMedium.copyWith(
        color: appColors.greyExtraDarkWithOpacity,
      ),
      activeIndicatorBorder: BorderSide(color: appColors.grey),
      outlineBorder: BorderSide(color: appColors.grey),
    ),
  );
}
