import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../font_styles.dart';

ThemeData get darkApplicationTheme {
  return ThemeData(
    useMaterial3: true,

    // main colors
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
      // onPrimary: appColors.greyExtraDark, // header text color
      // onPrimaryContainer: appColors.greyExtraDark, // body text color
      // onSecondary: appColors.greyExtraDark,
      // background: appColors.greyExtraDark,
      // onBackground: appColors.white, // body text color
      // surface: appColors.greyExtraDark,
      // surfaceTint: appColors.greyExtraDark,
      // onSurface: appColors.primaryDark, // body text color
      // onSurfaceVariant: appColors.white, // EX: range picker text color
    ),
    datePickerTheme: DatePickerThemeData(
      headerBackgroundColor: appColors.primary,
      headerForegroundColor: appColors.white,
      rangePickerHeaderForegroundColor: appColors.heavyBlueColor,
      inputDecorationTheme: InputDecorationTheme(
        floatingLabelStyle: TextStyle(fontSize: 18),
        // floatingLabelStyle: defaultTextStyle(fontSize: 18.sp),
        // labelStyle: defaultTextStyle(),
        // prefixIconColor: ThemeConstants.defaultMaterialStateColor(),
        // suffixIconColor: ThemeConstants.defaultMaterialStateColor(),
        // isCollapsed: true,
        // isDense: true,
        fillColor: appColors.white,
        filled: true,
        errorMaxLines: 2,
        // floatingLabelBehavior: FloatingLabelBehavior.never,
        // alignLabelWithHint: true,
        // floatingLabelAlignment: FloatingLabelAlignment.start,
        focusColor: appColors.primaryDark,
        // content padding
        contentPadding: const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 6),
        // hint style
        hintStyle: TextStyles.font14BlackMedium.copyWith(
          color: appColors.greyExtraDarkWithOpacity,
        ),
        // labelStyle: TextStyles.font16BlackRegular.copyWith(color: appColors.primary, fontSize: 14.sp),
        // errorStyle: TextStyles.font16BlackRegular.copyWith(color: appColors.error, fontSize: 12.sp),
        // helperStyle: TextStyles.font12BlackLight.copyWith(),
        activeIndicatorBorder: BorderSide(color: appColors.grey),
        outlineBorder: BorderSide(color: appColors.grey),
        // border: ThemeConstants.defaultInputBorder(
        //   borderColor: appColors.greyLight,
        // ),
        // disabledBorder: ThemeConstants.defaultInputBorder(
        //   borderColor: appColors.greyLight,
        //   borderRadius: BorderRadius.circular(12),
        // ),
        // enabledBorder: ThemeConstants.defaultInputBorder(
        //   borderColor: appColors.greyLight,
        //   borderRadius: BorderRadius.circular(12),
        // ),
        // focusedBorder: ThemeConstants.defaultInputBorder(
        //   borderColor: appColors.greyLight,
        //   borderRadius: BorderRadius.circular(12),
        // ),
        // focusedErrorBorder: ThemeConstants.defaultInputBorder(
        //   borderColor: appColors.error,
        //   shadowColor: appColors.error.withOpacity(0.4),
        // ),
        // errorBorder: ThemeConstants.defaultInputBorder(
        //   borderColor: appColors.error.withOpacity(0.4),
        //   shadowColor: appColors.error.withOpacity(0.4),
        // ),
      ),
    ),
    dividerTheme: DividerThemeData(color: appColors.greyDark, space: 16),
    // ripple effect color
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(appColors.primaryDark),
      trackColor: WidgetStateProperty.all(appColors.greyExtraDark),
    ),
    // cardview theme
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

    // Tab Bar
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
    // Button themes
    buttonTheme: ButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      disabledColor: appColors.greyDark,
      buttonColor: appColors.primaryDark,
    ),
    iconButtonTheme: IconButtonThemeData(
      // style: ButtonStyle(iconColor: ThemeConstants.defaultMaterialStateColor()),
    ),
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
    radioTheme: RadioThemeData(
      // fillColor: ThemeConstants.defaultMaterialStateColor(
      //   iconColor: appColors.primary,
      // ),
    ),
    checkboxTheme: CheckboxThemeData(
      // fillColor: ThemeConstants.defaultMaterialStateColor(
      //   iconColor: appColors.primary,
      // ),
      // checkColor: ThemeConstants.defaultMaterialStateColor(
      //   iconColor: appColors.white,
      // ),
    ),
    // text theme
    textTheme: TextTheme(
      // bodyLarge: ThemeConstants.defaultTextStyle(
      //   fontSize: 16,
      //   color: appColors.white,
      // ),
    ),
    iconTheme: IconThemeData(
      size: 24,
      // color: ThemeConstants.defaultMaterialStateColor(
      //   iconColor: appColors.grey,
      // ),
    ),
    // input decoration theme (text form field)
    inputDecorationTheme: InputDecorationTheme(
      floatingLabelStyle: TextStyle(fontSize: 18),
      // prefixIconColor: ThemeConstants.defaultMaterialStateColor(),
      // suffixIconColor: ThemeConstants.defaultMaterialStateColor(),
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
      // border: ThemeConstants.defaultInputBorder(
      //   borderColor: appColors.greyDark,
      // ),
      // disabledBorder: ThemeConstants.defaultInputBorder(
      //   borderColor: appColors.greyDark,
      //   borderRadius: BorderRadius.circular(12),
      // ),
      // enabledBorder: ThemeConstants.defaultInputBorder(
      //   borderColor: appColors.greyDark,
      //   borderRadius: BorderRadius.circular(12),
      // ),
      // focusedBorder: ThemeConstants.defaultInputBorder(
      //   borderColor: appColors.greyDark,
      //   borderRadius: BorderRadius.circular(12),
      // ),
      // focusedErrorBorder: ThemeConstants.defaultInputBorder(
      //   borderColor: appColors.error,
      //   shadowColor: appColors.error.withOpacity(0.4),
      // ),
      // errorBorder: ThemeConstants.defaultInputBorder(
      //   borderColor: appColors.error.withOpacity(0.4),
      //   shadowColor: appColors.error.withOpacity(0.4),
      // ),
    ),
  );
}
