import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../font_styles.dart';

ThemeData get darkApplicationTheme {
  return ThemeData(
    useMaterial3: true,

    primaryColor: appColors.primaryDark,
    canvasColor: appColors.greyExtraDark,
    primarySwatch: AppThemes().createMaterialColor(appColors.primaryDark),
    fontFamily: AppFonts.defaultFont,
    primaryColorLight: appColors.primary,
    primaryColorDark: appColors.primaryDark,
    indicatorColor: appColors.primaryDark,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    disabledColor: appColors.grey,
    splashColor: appColors.primary.withOpacity(0.3),
    highlightColor: appColors.primary.withOpacity(0.1),
    scaffoldBackgroundColor: appColors.screenBasicsBG,
    colorScheme: ColorScheme.fromSeed(
      seedColor: appColors.primaryDark,
      primary: appColors.primaryDark,
      secondary: appColors.secondaryDark,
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
    dividerTheme: DividerThemeData(color: appColors.greyDark, space: 16),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(appColors.primaryDark),
      trackColor: WidgetStateProperty.all(appColors.greyExtraDark),
    ),
    cardTheme: CardThemeData(
      color: appColors.greyDark,
      surfaceTintColor: appColors.greyDark,
      shadowColor: appColors.containerShadow,
      elevation: 3,
    ), // app bar theme
    appBarTheme: AppBarTheme(
      surfaceTintColor: appColors.greyExtraDark,
      backgroundColor: appColors.greyExtraDark,
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: appColors.primary,
      backgroundColor: appColors.greyExtraDark,
      height: 65,
      surfaceTintColor: appColors.greyExtraDark,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      indicatorShape: CircleBorder(side: BorderSide(color: appColors.primary)),
      elevation: 10,
    ),

    tabBarTheme: TabBarThemeData(
      labelPadding: const EdgeInsets.symmetric(horizontal: 8),
      labelColor: appColors.primaryDark,
      dividerColor: appColors.transparent,
      labelStyle: TextStyles.font14BlackBold.copyWith(
        fontFamily: AppFonts.defaultFont,
      ),
      indicatorColor: appColors.primaryDark,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: appColors.primaryDark, width: 2),
        ),
      ),
      unselectedLabelColor: appColors.grey,
      overlayColor: WidgetStateProperty.all(appColors.greyDark),
      unselectedLabelStyle: TextStyles.font14BlackMedium.copyWith(
        fontFamily: AppFonts.defaultFont,
        color: appColors.grey,
      ),
    ),
    buttonTheme: ButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      disabledColor: appColors.greyDark,
      buttonColor: appColors.primaryDark,
    ),
    iconButtonTheme: IconButtonThemeData(),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: appColors.primaryDark),
          ),
        ),
        foregroundColor: WidgetStateProperty.all(appColors.white),
        shadowColor: WidgetStateProperty.all(
          appColors.primary.withOpacity(0.1),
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
    checkboxTheme: CheckboxThemeData(),
    textTheme: TextTheme(),
    iconTheme: IconThemeData(size: 24),
    // input decoration theme (text form field)
    inputDecorationTheme: InputDecorationTheme(
      floatingLabelStyle: TextStyle(fontSize: 18),
      fillColor: appColors.white,
      filled: true,
      errorMaxLines: 2,
      focusColor: appColors.primary,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 6),
      hintStyle: TextStyles.font14BlackMedium.copyWith(
        color: appColors.greyExtraDarkWithOpacity,
      ),
      activeIndicatorBorder: BorderSide(color: appColors.greyDark),
      outlineBorder: BorderSide(color: appColors.greyDark),
    ),
  );
}
