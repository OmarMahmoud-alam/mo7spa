import 'package:flutter/services.dart';

/// On-device OCR (ML Kit on Android, Vision on iOS). No network involved.
/// The recognised text is returned to the caller and never logged here.
class TextScanner {
  TextScanner._();

  static const channel = MethodChannel('mo7spa/text_scan');

  /// Full text of the image at [imagePath], lines joined by `\n`.
  /// Throws a [PlatformException] when recognition fails.
  static Future<String> recognize(String imagePath) async {
    final text = await channel.invokeMethod<String>('recognize', {
      'path': imagePath,
    });
    return text ?? '';
  }
}
