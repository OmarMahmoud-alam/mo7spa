import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:mo7spa/core/router/navigation_helper.dart';
import 'package:mo7spa/core/services/app_lock_service.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/shared/screen/splashscreen.dart' show handleAppLink;
import 'package:quick_actions/quick_actions.dart';

/// Long-press shortcuts on the app icon (iOS Home Screen Quick Actions /
/// Android app shortcuts). Each one opens an existing quick-add screen through
/// the same app links the home widget uses.
class QuickActionsService {
  static const _shortcuts = <String, ({String title, String link})>{
    'quick_pay': (title: 'صرف سريع', link: 'mo7sba://quick_add_pay'),
    'quick_add': (title: 'إيراد / صرف', link: 'mo7sba://quick_add'),
    'quick_voice': (title: 'إضافة بالصوت', link: 'mo7sba://quick_add_voice'),
    'new_transaction': (
      title: 'معاملة جديدة',
      link: 'mo7sba://add_transaction',
    ),
  };

  /// The shortcut that launched the app (or arrived during startup), kept until
  /// the dashboard is on screen.
  static Uri? _pending;
  static bool _ready = false;
  static bool _waitingForUnlock = false;

  static Future<void> init() async {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return;
    const quickActions = QuickActions();
    quickActions.initialize((type) {
      final link = _shortcuts[type]?.link;
      if (link != null) _dispatch(Uri.parse(link));
    });
    await quickActions.setShortcutItems([
      for (final e in _shortcuts.entries)
        ShortcutItem(type: e.key, localizedTitle: e.value.title),
    ]);
  }

  /// Called once the dashboard is showing; runs a shortcut that came in early.
  static void markReady() {
    _ready = true;
    final uri = _pending;
    if (uri == null) return;
    _pending = null;
    Future.delayed(const Duration(milliseconds: 400), () => _dispatch(uri));
  }

  static void _dispatch(Uri uri) {
    if (!_ready) {
      _pending = uri;
      return;
    }
    // Never open a screen (or start the microphone) behind the lock screen.
    final lock = locator<AppLockController>();
    if (lock.locked) {
      _pending = uri;
      if (!_waitingForUnlock) {
        _waitingForUnlock = true;
        void onChange() {
          if (lock.locked) return;
          lock.removeListener(onChange);
          _waitingForUnlock = false;
          final next = _pending;
          _pending = null;
          if (next != null) _dispatch(next);
        }

        lock.addListener(onChange);
      }
      return;
    }
    final ctx = NavigationService.navigatorKey.currentContext;
    if (ctx != null) handleAppLink(ctx, uri);
  }
}
