import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../font_styles.dart';

ThemeData get lightApplicationTheme {
  print("dasdasdasdsadasd");
  return ThemeData(
    useMaterial3: true,
    // main colors
    primaryColor: appColors.primary,
    canvasColor: appColors.white,
    // primarySwatch: AppThemes().createMaterialColor(appColors.primary),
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
        // floatingLabelStyle: defaultTextStyle(fontSize: 18.sp),
        // labelStyle: defaultTextStyle(),
        // prefixIconColor: ThemeConstants.defaultMaterialStateColor(
        //   iconColor: appColors.black,
        // ),
        // suffixIconColor: ThemeConstants.defaultMaterialStateColor(
        //   iconColor: appColors.black,
        // ),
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

    dividerTheme: DividerThemeData(color: appColors.greyLight, space: 16),
    // ripple effect color
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(appColors.primary),
      trackColor: WidgetStateProperty.all(appColors.white),
    ),
    // cardview theme
    cardTheme: CardThemeData(
      color: appColors.grey,
      surfaceTintColor: appColors.grey,
      shadowColor: appColors.containerShadow,
      elevation: 3,
    ),
    // app bar theme
    appBarTheme: AppBarTheme(
      // toolbarHeight: 90.sp,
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
      // landscapeLayout: BottomNavigationBarLandscapeLayout.spread
    ),
    // Tab Bar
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
        // color: appColors.greyDark,
      ),
    ),
    // Button themes
    buttonTheme: ButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      disabledColor: appColors.greyLight,
      buttonColor: appColors.primary,
      // splashColor: appColors.primaryLight,
    ),
    // iconButtonTheme: IconButtonThemeData(
    //   style: ButtonStyle(
    //     // shape: MaterialStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(8).r,)),
    //     iconColor: ThemeConstants.defaultMaterialStateColor(),
    //   ),
    // ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: appColors.primary),
          ),
        ),
        // backgroundColor: MaterialStateProperty.all(appColors.action),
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
        // textStyle: TextStyles.font16BlackBold.copyWith(color: appColors.white, fontSize: 14.sp),
        // backgroundColor: appColors.action,
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    radioTheme: RadioThemeData(
      // fillColor: ThemeConstants.defaultMaterialStateColor(
      //   iconColor: appColors.primaryDark,
      // ),
    ),
    // text theme
    textTheme: TextTheme(
      // displayLarge:
      //     getExtraBoldStyle(color: appColors.black, fontSize: 20.sp, height: 2),
      // displayMedium:
      //     getSemiBoldStyle(color: appColors.black, fontSize: 18.sp, height: 2),
      // displaySmall:
      //     getSemiBoldStyle(color: appColors.black, height: 2),
      // headlineLarge:
      //     getSemiBoldStyle(color: appColors.black, fontSize: 18.sp, height: 2),
      // headlineMedium:
      //     getSemiBoldStyle(color: appColors.black, height: 2),
      // headlineSmall:
      //     getSemiBoldStyle(color: appColors.black, fontSize: 14.sp, height: 2),
      // titleLarge: TextStyles.font16BlackBold.copyWith(color: appColors.black),
      // titleMedium: TextStyles.font16BlackBold.copyWith(color: appColors.black, fontSize: 14.sp),
      // titleSmall: TextStyles.font16BlackBold.copyWith(color: appColors.black, fontSize: 10.sp),
      // //Input Field Text
      // bodyLarge: ThemeConstants.defaultTextStyle(
      //   fontSize: 16.sp,
      //   color: appColors.black,
      // ),
      // bodyMedium: TextStyles.font16BlackRegular.copyWith(color: appColors.black),
      // bodySmall: TextStyles.font16BlackRegular.copyWith(color: appColors.black, fontSize: 12.sp),
      // labelLarge: TextStyles.font16BlackRegular.copyWith(color: appColors.primary),
      // labelMedium: TextStyles.font16BlackRegular.copyWith(color: appColors.primary),
      // labelSmall: TextStyles.font16BlackRegular.copyWith(color: appColors.black, fontSize: 12.sp),
    ),
    iconTheme: IconThemeData(
      size: 24,
      // color: ThemeConstants.defaultMaterialStateColor(
      //   iconColor: appColors.greyDark,
      // ),
    ),
    // input decoration theme (text form field)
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
    // label style
    // switch style
    // switchTheme: SwitchThemeData(
    //   thumbColor: MaterialStateProperty.all(appColors.white),
    //   trackColor: MaterialStateProperty.all(appColors.primary),
    //   overlayColor: MaterialStateProperty.all(appColors.greyLight),
    // ),
  );
}
