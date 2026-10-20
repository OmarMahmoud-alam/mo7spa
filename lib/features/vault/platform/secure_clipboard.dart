import 'dart:async';

import 'package:flutter/services.dart';
import 'package:mo7spa/features/vault/platform/secure_screen.dart';

/// Clipboard helper for secrets: copies, then wipes the clipboard after a
/// delay — but only if it still holds the same text.
class SecureClipboard {
  SecureClipboard._();

  static Timer? _timer;

  static Future<void> copy(
    String text, {
    Duration clearAfter = const Duration(seconds: 30),
  }) async {
    _timer?.cancel();
    await Clipboard.setData(ClipboardData(text: text));
    // Android 13+: hides the content from the clipboard preview overlay.
    try {
      await SecureScreen.channel.invokeMethod<void>('markClipboardSensitive');
    } catch (_) {}

    _timer = Timer(clearAfter, () async {
      try {
        final current = await Clipboard.getData(Clipboard.kTextPlain);
        if (current?.text == text) {
          await Clipboard.setData(const ClipboardData(text: ''));
        }
      } catch (_) {}
    });
  }
}
