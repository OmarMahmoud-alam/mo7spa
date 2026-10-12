import 'package:flutter/material.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';

/// Keeps the [appColors] palette in step with the app's theme mode.
///
/// Most widgets read [appColors] directly instead of `Theme.of`, so when the
/// palette flips every element below is marked dirty to repaint with the new
/// colors (state and navigation are kept).
class AppThemeSync extends StatefulWidget {
  final ThemeModeEnum mode;
  final Widget child;

  const AppThemeSync({super.key, required this.mode, required this.child});

  static Brightness resolve(ThemeModeEnum mode, Brightness platform) {
    switch (mode) {
      case ThemeModeEnum.dark:
        return Brightness.dark;
      case ThemeModeEnum.system:
        return platform;
      case ThemeModeEnum.light:
      case ThemeModeEnum.islamic:
        return Brightness.light;
    }
  }

  @override
  State<AppThemeSync> createState() => _AppThemeSyncState();
}

class _AppThemeSyncState extends State<AppThemeSync> {
  @override
  Widget build(BuildContext context) {
    final brightness = AppThemeSync.resolve(
      widget.mode,
      MediaQuery.platformBrightnessOf(context),
    );
    if (AppThemes().applyBrightness(brightness)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        void rebuild(Element el) {
          el.markNeedsBuild();
          el.visitChildren(rebuild);
        }

        (context as Element).visitChildren(rebuild);
      });
    }
    return widget.child;
  }
}

extension ThemeModeEnumX on ThemeModeEnum {
  ThemeMode get material {
    switch (this) {
      case ThemeModeEnum.dark:
        return ThemeMode.dark;
      case ThemeModeEnum.system:
        return ThemeMode.system;
      case ThemeModeEnum.light:
      case ThemeModeEnum.islamic:
        return ThemeMode.light;
    }
  }
}
