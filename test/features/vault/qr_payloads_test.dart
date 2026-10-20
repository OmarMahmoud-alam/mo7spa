import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/qr_payloads.dart';

void main() {
  test('basic WPA', () {
    expect(
      QrPayloads.wifi(ssid: 'Home', password: 'secret123'),
      'WIFI:T:WPA;S:Home;P:secret123;H:false;;',
    );
  });
  test('escapes special characters', () {
    expect(
      QrPayloads.wifi(ssid: r'a;b,c:d"e\f', password: r'p;w:"\,'),
      r'WIFI:T:WPA;S:a\;b\,c\:d\"e\\f;P:p\;w\:\"\\\,;H:false;;',
    );
  });
  test('no password is nopass', () {
    expect(QrPayloads.wifi(ssid: 'Cafe'), 'WIFI:T:nopass;S:Cafe;H:false;;');
  });
  test('WEP and open from a security field', () {
    const base = [
      VaultField(label: 'اسم الشبكة', value: 'N'),
      VaultField(label: 'الباسورد', value: 'pw', secret: true),
    ];
    expect(
      QrPayloads.wifiFromFields([
        ...base,
        const VaultField(label: 'الأمان', value: 'WEP'),
      ]),
      'WIFI:T:WEP;S:N;P:pw;H:false;;',
    );
    expect(
      QrPayloads.wifiFromFields([
        ...base,
        const VaultField(label: 'Security', value: 'Open'),
      ]),
      'WIFI:T:nopass;S:N;H:false;;',
    );
    expect(QrPayloads.wifiFromFields(base), 'WIFI:T:WPA;S:N;P:pw;H:false;;');
  });
  test('no ssid gives null', () {
    expect(QrPayloads.wifiFromFields(const []), isNull);
  });
}
