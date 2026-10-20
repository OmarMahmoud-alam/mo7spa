import 'package:mo7spa/features/vault/data/models/vault_entry.dart';

/// Builds QR payloads. Pure Dart; values are never logged.
abstract final class QrPayloads {
  static final _escapeRe = RegExp(r'([\\;,:"])');

  /// Escapes `\ ; , : "` as the Wi-Fi QR format requires.
  static String escapeWifi(String s) =>
      s.replaceAllMapped(_escapeRe, (m) => '\\${m[1]}');

  /// `WIFI:T:<WPA|WEP|nopass>;S:<ssid>;P:<password>;H:false;;`
  static String wifi({
    required String ssid,
    String password = '',
    String security = 'WPA',
  }) {
    final t = password.isEmpty ? 'nopass' : security;
    final p = t == 'nopass' ? '' : 'P:${escapeWifi(password)};';
    return 'WIFI:T:$t;S:${escapeWifi(ssid)};${p}H:false;;';
  }

  static final _securityLabel = RegExp(
    r'النوع|الامان|الأمان|security|encryption|type',
    caseSensitive: false,
  );

  /// Security type from a field labelled like النوع/الأمان/Security
  /// (WEP / open / nopass); WPA otherwise.
  static String wifiSecurity(List<VaultField> fields) {
    for (final f in fields) {
      if (!_securityLabel.hasMatch(f.label)) continue;
      final v = f.value.trim().toLowerCase();
      if (v.contains('wep')) return 'WEP';
      if (v.contains('nopass') ||
          v.contains('open') ||
          v.contains('none') ||
          v.contains('مفتوح') ||
          v.contains('بدون')) {
        return 'nopass';
      }
    }
    return 'WPA';
  }

  /// Payload for a Wi-Fi entry, or null when it has no network name.
  static String? wifiFromFields(List<VaultField> fields) {
    String? ssid;
    String pw = '';
    for (final f in fields) {
      final l = f.label.trim();
      if (ssid == null && l == 'اسم الشبكة' && f.value.isNotEmpty) {
        ssid = f.value;
      } else if (pw.isEmpty && l == 'الباسورد') {
        pw = f.value;
      }
    }
    // Fall back to the first non-secret / first secret field.
    ssid ??= fields
        .where((f) => !f.secret && f.value.isNotEmpty)
        .firstOrNull
        ?.value;
    if (pw.isEmpty) {
      pw = fields.where((f) => f.secret).firstOrNull?.value ?? '';
    }
    if (ssid == null) return null;
    return wifi(ssid: ssid, password: pw, security: wifiSecurity(fields));
  }
}
