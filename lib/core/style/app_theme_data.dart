import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'base_theme.dart';
import 'font_styles.dart';

/// Shared radii so screens and component themes agree.
class AppRadius {
  AppRadius._();
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
}

/// Builds the Material theme for a palette. Both light and dark go through
/// here so components look the same in each mode.
ThemeData buildAppThemeData(BaseTheme c, Brightness brightness) {
  final isDark = brightness == Brightness.dark;

  TextStyle text(double size, FontWeight weight, Color color) => TextStyle(
    fontFamily: AppFonts.defaultFont,
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: brightness,
      ).copyWith(
        primary: c.primary,
        onPrimary: Colors.white,
        primaryContainer: c.primaryLight,
        onPrimaryContainer: c.primary,
        secondary: c.secondary,
        error: c.error,
        surface: c.cardBackground,
        onSurface: c.textPrimary,
        onSurfaceVariant: c.textSecondary,
        outline: c.border,
        outlineVariant: c.border,
        surfaceTint: Colors.transparent,
      );

  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
    borderSide: BorderSide(color: c.border),
  );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    fontFamily: AppFonts.defaultFont,
    primaryColor: c.primary,
    scaffoldBackgroundColor: c.scaffoldBackground,
    canvasColor: c.scaffoldBackground,
    cardColor: c.cardBackground,
    dividerColor: c.border,
    disabledColor: c.textHint,
    hintColor: c.textHint,
    splashColor: c.primary.withValues(alpha: 0.08),
    highlightColor: c.primary.withValues(alpha: 0.04),
    visualDensity: VisualDensity.adaptivePlatformDensity,
    textTheme: Typography.material2021(platform: TargetPlatform.android)
        .englishLike
        .merge(
          isDark ? Typography.whiteMountainView : Typography.blackMountainView,
        )
        .apply(
          fontFamily: AppFonts.defaultFont,
          bodyColor: c.textPrimary,
          displayColor: c.textPrimary,
        ),
    iconTheme: IconThemeData(color: c.textPrimary, size: 24),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.textPrimary,
      iconTheme: IconThemeData(color: c.textPrimary),
      titleTextStyle: text(18, FontWeight.w700, c.textPrimary),
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      color: c.cardBackground,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: c.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.border, space: 1, thickness: 1),
    listTileTheme: ListTileThemeData(
      iconColor: c.textSecondary,
      textColor: c.textPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? c.greyExtraLight : c.cardBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: text(14, FontWeight.w400, c.textHint),
      labelStyle: text(14, FontWeight.w500, c.textSecondary),
      floatingLabelStyle: text(14, FontWeight.w600, c.primary),
      prefixIconColor: c.textSecondary,
      suffixIconColor: c.textSecondary,
      errorMaxLines: 2,
      border: inputBorder,
      enabledBorder: inputBorder,
      disabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: c.primary, width: 1.5),
      ),
      errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: c.error)),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: c.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        textStyle: text(16, FontWeight.w700, Colors.white),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        textStyle: text(16, FontWeight.w700, Colors.white),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.primary,
        minimumSize: const Size(64, 48),
        side: BorderSide(color: c.border),
        shape: buttonShape,
        textStyle: text(15, FontWeight.w600, c.primary),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        shape: buttonShape,
        textStyle: text(14, FontWeight.w600, c.primary),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.cardBackground,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: c.cardBackground,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.dialogBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      titleTextStyle: text(18, FontWeight.w700, c.textPrimary),
      contentTextStyle: text(14, FontWeight.w400, c.textSecondary),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.dialogBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      textStyle: text(14, FontWeight.w500, c.textPrimary),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.cardBackground,
      selectedColor: c.primaryLight,
      disabledColor: c.greyExtraLight,
      side: BorderSide(color: c.border),
      labelStyle: text(13, FontWeight.w500, c.textPrimary),
      secondaryLabelStyle: text(13, FontWeight.w600, c.primary),
      checkmarkColor: c.primary,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: c.cardBackground,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.primaryLight,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? c.primary
              : c.textSecondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? text(12, FontWeight.w700, c.primary)
            : text(12, FontWeight.w500, c.textSecondary),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.primary,
      unselectedLabelColor: c.textSecondary,
      dividerColor: Colors.transparent,
      indicatorColor: c.primary,
      indicatorSize: TabBarIndicatorSize.label,
      labelStyle: text(14, FontWeight.w700, c.primary),
      unselectedLabelStyle: text(14, FontWeight.w500, c.textSecondary),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: c.cardBackground,
        foregroundColor: c.textSecondary,
        selectedBackgroundColor: c.primaryLight,
        selectedForegroundColor: c.primary,
        side: BorderSide(color: c.border),
        textStyle: text(13, FontWeight.w600, c.textPrimary),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? Colors.white : c.textHint,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? c.primary
            : c.greyExtraLight,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? c.primary : null,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? c.dialogBackground : c.textPrimary,
      contentTextStyle: text(
        14,
        FontWeight.w500,
        isDark ? c.textPrimary : Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.progressBackground,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.dialogBackground,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: c.primary,
      headerForegroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(c.primary.withValues(alpha: 0.5)),
    ),
  );
}
