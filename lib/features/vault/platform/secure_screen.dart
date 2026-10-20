import 'package:flutter/services.dart';

/// Blocks screenshots / screen recording and hides the app-switcher preview
/// while the vault is on screen.
///
/// Reference-counted: every [enable] must be paired with a [disable], so
/// nested vault screens don't switch protection off for each other.
/// Platform errors are swallowed — this must never crash the app.
class SecureScreen {
  SecureScreen._();

  static const channel = MethodChannel('mo7spa/secure_screen');

  static int _count = 0;

  static Future<void> enable() async {
    _count++;
    if (_count == 1) await _invoke('enable');
  }

  static Future<void> disable() async {
    if (_count == 0) return;
    _count--;
    if (_count == 0) await _invoke('disable');
  }

  /// Excludes [path] from iCloud / iTunes backups (iOS). No-op on Android,
  /// where backup exclusion is done in XML.
  static Future<void> excludeFromBackup(String path) =>
      _invoke('excludeFromBackup', {'path': path});

  static Future<void> _invoke(String method, [Object? args]) async {
    try {
      await channel.invokeMethod<void>(method, args);
    } catch (_) {
      // Unsupported platform / test environment: ignore.
    }
  }
}
