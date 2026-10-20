import 'package:flutter/services.dart';
import 'package:mo7spa/features/vault/data/ocr_line.dart';

/// On-device OCR (ML Kit on Android, Vision on iOS). No network involved.
/// The recognised text is returned to the caller and never logged here.
class TextScanner {
  TextScanner._();

  static const channel = MethodChannel('mo7spa/text_scan');

  /// Recognised lines (text + pixel box, origin top-left) of the image at
  /// [imagePath]. Throws a [PlatformException] when recognition fails.
  static Future<List<OcrLine>> recognize(String imagePath) async {
    final res = await channel.invokeListMethod<Map>('recognize', {
      'path': imagePath,
    });
    double n(Object? o) => (o as num).toDouble();
    return [
      for (final m in res ?? const <Map>[])
        OcrLine(
          m['text'] as String,
          n(m['l']),
          n(m['t']),
          n(m['r']),
          n(m['b']),
        ),
    ];
  }
}
