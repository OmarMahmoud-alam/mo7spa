import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/smart_fill_parser.dart';
import 'package:mo7spa/features/vault/data/vault_templates.dart';

String? v(SmartFill f, String label) {
  for (final x in f.fields) {
    if (x.label == label) return x.value;
  }
  return null;
}

bool secret(SmartFill f, String label) =>
    f.fields.firstWhere((x) => x.label == label).secret;

void main() {
  test('labels used by the parser exist in the templates', () {
    final all = {
      for (final t in VaultEntryType.values)
        for (final f in VaultTemplates.fieldsFor(t)) f.label: f.secret,
    };
    for (final l in [
      SmartFillLabels.site,
      SmartFillLabels.url,
      SmartFillLabels.user,
      SmartFillLabels.password,
      SmartFillLabels.ssid,
      SmartFillLabels.codes,
      SmartFillLabels.transferKind,
      SmartFillLabels.bank,
      SmartFillLabels.transferNumber,
      SmartFillLabels.holder,
      SmartFillLabels.cardNumber,
      SmartFillLabels.expiry,
      SmartFillLabels.cvv,
      SmartFillLabels.docType,
      SmartFillLabels.docNumber,
    ]) {
      expect(all.containsKey(l), isTrue, reason: l);
    }
  });

  group('IBAN', () {
    test('Egyptian IBAN with spaces and OCR O/0', () {
      final f = SmartFillParser.parse(
        'Banque Misr\nIBAN: EG38 0O19 0005 0000 0000 2631 8000 2\nAccount Name',
      );
      expect(f.type, VaultEntryType.transfer);
      expect(v(f, SmartFillLabels.transferKind), 'IBAN');
      expect(
        v(f, SmartFillLabels.transferNumber),
        'EG380019000500000000263180002',
      );
      expect(v(f, SmartFillLabels.bank), 'بنك مصر');
    });

    test('generic IBAN passes mod-97', () {
      final f = SmartFillParser.parse(
        'Pay to gb82 west 1234 5698 7654 32 thanks',
      );
      expect(f.type, VaultEntryType.transfer);
      expect(v(f, SmartFillLabels.transferNumber), 'GB82WEST12345698765432');
    });

    test('random IBAN-like text is rejected', () {
      expect(
        SmartFillParser.parse('GB00 WEST 1234 5698 7654 32').isEmpty,
        isTrue,
      );
      expect(
        SmartFillParser.parse('Ref DE12 3456 7890 1234 5678').type,
        isNull,
      );
    });
  });

  test('InstaPay address', () {
    final f = SmartFillParser.parse(
      'انسطا باي\nAhmed.Ali92 @ InstaPay\nشارك العنوان',
    );
    expect(f.type, VaultEntryType.transfer);
    expect(v(f, SmartFillLabels.transferKind), 'InstaPay');
    expect(v(f, SmartFillLabels.transferNumber), 'ahmed.ali92@instapay');
  });

  group('wallet', () {
    test('Vodafone Cash number with spaces', () {
      final f = SmartFillParser.parse(
        'فودافون كاش\nرقم المحفظة\n010 1234 5678',
      );
      expect(f.type, VaultEntryType.transfer);
      expect(v(f, SmartFillLabels.transferKind), 'محفظة');
      expect(v(f, SmartFillLabels.transferNumber), '01012345678');
    });
    test('+20 prefix and Arabic digits', () {
      final f = SmartFillParser.parse(
        'Orange Cash wallet\n+20 ١٢٧ ٣٤٥ ٦٧٨٩'.replaceAll('١٢٧', '127'),
      );
      expect(v(f, SmartFillLabels.transferNumber), '01273456789');
    });
    test('phone number without wallet words is ignored', () {
      expect(
        SmartFillParser.parse('Call me 01012345678 tomorrow').isEmpty,
        isTrue,
      );
    });
  });

  group('card', () {
    test('noisy front of a card', () {
      final f = SmartFillParser.parse('''
CIB
VISA Platinum
4111 1111 1111 111I
VALID THRU 08/27
AHMED M0HAMED
''');
      expect(f.type, VaultEntryType.card);
      expect(v(f, SmartFillLabels.cardNumber), '4111 1111 1111 1111');
      expect(secret(f, SmartFillLabels.cardNumber), isTrue);
      expect(v(f, SmartFillLabels.expiry), '08/27');
      expect(v(f, SmartFillLabels.holder), 'AHMED MOHAMED');
      expect(v(f, SmartFillLabels.bank), 'CIB');
    });
    test('back: cvv and 4-digit year, dashes', () {
      final f = SmartFillParser.parse(
        'البنك الأهلي المصري\n5555-5555-5555-4444\nExp 11 / 2028\nCVV: 123\n',
      );
      expect(f.type, VaultEntryType.card);
      expect(v(f, SmartFillLabels.cardNumber), '5555 5555 5555 4444');
      expect(v(f, SmartFillLabels.expiry), '11/2028');
      expect(v(f, SmartFillLabels.cvv), '123');
      expect(secret(f, SmartFillLabels.cvv), isTrue);
      expect(v(f, SmartFillLabels.bank), 'البنك الأهلي');
    });
    test('Arabic-Indic digits', () {
      final f = SmartFillParser.parse('٤١١١ ١١١١ ١١١١ ١١١١\ncvc ٤٥٦');
      expect(v(f, SmartFillLabels.cardNumber), '4111 1111 1111 1111');
      expect(v(f, SmartFillLabels.cvv), '456');
    });
    test('16 digits failing Luhn are not a card', () {
      final f = SmartFillParser.parse('Order 4111 1111 1111 1112 total 500');
      expect(f.type, isNull);
      expect(f.isEmpty, isTrue);
    });
  });

  group('wifi', () {
    test('QR payload', () {
      final f = SmartFillParser.parse(r'WIFI:S:Home\;5G;T:WPA;P:pa\:ss;;');
      expect(f.type, VaultEntryType.wifi);
      expect(f.title, 'Home;5G');
      expect(v(f, SmartFillLabels.ssid), 'Home;5G');
      expect(v(f, SmartFillLabels.password), 'pa:ss');
      expect(secret(f, SmartFillLabels.password), isTrue);
    });
    test('open network has no password', () {
      final f = SmartFillParser.parse('WIFI:S:Cafe;T:nopass;;');
      expect(f.fields.length, 1);
    });
    test('labelled text (English and Arabic)', () {
      final a = SmartFillParser.parse('Network: Office-5G\nPassword: Abc12345');
      expect(a.type, VaultEntryType.wifi);
      expect(v(a, SmartFillLabels.password), 'Abc12345');
      final b = SmartFillParser.parse('اسم الشبكة: بيتنا\nكلمة السر: 12345678');
      expect(b.type, VaultEntryType.wifi);
      expect(v(b, SmartFillLabels.ssid), 'بيتنا');
      expect(v(b, SmartFillLabels.password), '12345678');
    });
  });

  group('login', () {
    test('url + username + password', () {
      final f = SmartFillParser.parse('''
www.facebook.com
Username : omar@mail.com
Password : P@ss w0rd!
''');
      expect(f.type, VaultEntryType.password);
      expect(f.title, 'Facebook');
      expect(v(f, SmartFillLabels.url), 'www.facebook.com');
      expect(v(f, SmartFillLabels.user), 'omar@mail.com');
      expect(v(f, SmartFillLabels.password), 'P@ss w0rd!');
      expect(secret(f, SmartFillLabels.password), isTrue);
    });
    test('Arabic labels, value on the next line, email fallback', () {
      final f = SmartFillParser.parse(
        'https://accounts.google.com/signin\nomar@gmail.com\nكلمة المرور\nxyz789',
      );
      expect(f.type, VaultEntryType.password);
      expect(f.title, 'Google');
      expect(v(f, SmartFillLabels.user), 'omar@gmail.com');
      expect(v(f, SmartFillLabels.password), 'xyz789');
    });
    test('co.uk style host', () {
      final f = SmartFillParser.parse('bbc.co.uk\nUser: a\nPass: b');
      expect(f.title, 'Bbc');
    });
  });

  group('backup codes', () {
    test('grouped digits under a header', () {
      final f = SmartFillParser.parse('''
Backup codes
1234 5678
2345 6789
3456 7890
4567 8901
''');
      expect(f.type, VaultEntryType.security);
      expect(
        v(f, SmartFillLabels.codes),
        '1234 5678\n2345 6789\n3456 7890\n4567 8901',
      );
      expect(secret(f, SmartFillLabels.codes), isTrue);
    });
    test('hyphen letters, numbered, Arabic header, two per line', () {
      final f = SmartFillParser.parse('''
أكواد الاسترداد
1. abcd-efgh   2. ijkl-mnop
3. qrst-uvwx
a1b2c3d4e5
''');
      expect(f.type, VaultEntryType.security);
      expect(v(f, SmartFillLabels.codes)!.split('\n').length, 4);
    });
    test('fewer than four codes or no header is not a code list', () {
      expect(
        SmartFillParser.parse('Backup codes\n1234 5678\n2345 6789').type,
        isNull,
      );
      expect(
        SmartFillParser.parse(
          '1234 5678\n2345 6789\n3456 7890\n4567 8901',
        ).isEmpty,
        isTrue,
      );
    });
  });

  test('Egyptian national ID', () {
    final f = SmartFillParser.parse('بطاقة تحقيق الشخصية\n٢٩٨٠١٠١٢٣٤٥٦٧٨');
    expect(f.type, VaultEntryType.document);
    expect(v(f, SmartFillLabels.docNumber), '29801012345678');
    expect(secret(f, SmartFillLabels.docNumber), isTrue);
    // impossible month -> not an ID
    expect(SmartFillParser.parse('29813012345678').isEmpty, isTrue);
  });

  test('generic labelled lines become extra fields', () {
    final f = SmartFillParser.parse(
      'Server: db1\nAdmin PIN: 4455\nRouter - none',
    );
    expect(f.type, isNull);
    expect(v(f, 'Server'), 'db1');
    expect(secret(f, 'Admin PIN'), isTrue);
    expect(secret(f, 'Server'), isFalse);
  });

  test('empty / random text yields nothing', () {
    expect(SmartFillParser.parse('').isEmpty, isTrue);
    expect(SmartFillParser.parse('hello world 12 345 6789').isEmpty, isTrue);
  });
}
