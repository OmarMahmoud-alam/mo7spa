import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/ocr_line.dart';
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
  qrTests();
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
    test('browser screenshot: masked password is left empty', () {
      const page = '''demo.platinumsys.io/#/auth/login
Gmail Google Play Cons... Excel YouTube Translate notebook
English
Sign in
Welcome
Enter Your Username And Password
Username*
eng.omar.control@gmail.com
Password*
•
Reset Password
Login''';
      final f = SmartFillParser.parse(page);
      expect(f.type, VaultEntryType.password);
      expect(f.title, 'Platinumsys');
      expect(v(f, SmartFillLabels.user), 'eng.omar.control@gmail.com');
      expect(v(f, SmartFillLabels.password), isNull);
    });
    test('labels read before values never put the email in the password', () {
      final f = SmartFillParser.parse(
        'site.io/login\nUsername*\nPassword*\neng.omar@gmail.com\n••••••\nLogin',
      );
      expect(v(f, SmartFillLabels.user), 'eng.omar@gmail.com');
      expect(v(f, SmartFillLabels.password), isNull);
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

  group('text-only heuristics', () {
    test('bookmark-bar text is never a username or password', () {
      final f = SmartFillParser.parse(
        'demo.platinumsys.io/#/auth/login\nUsername*\nAll Bookmarks\n'
        'Password*\neng.omar.control@gmail.com\nLogin',
      );
      expect(v(f, SmartFillLabels.user), 'eng.omar.control@gmail.com');
      expect(v(f, SmartFillLabels.password), isNull);
    });
    test('ellipsised values are rejected', () {
      final f = SmartFillParser.parse(
        'site.io\nUsername: Google Play Cons...\nPassword: ...L Database ER diagr\n'
        'me@site.io',
      );
      expect(v(f, SmartFillLabels.user), 'me@site.io');
      expect(v(f, SmartFillLabels.password), isNull);
    });
    test('email is preferred over a non-handle user value', () {
      final f = SmartFillParser.parse(
        'site.io\nUsername*\nSome Random Words\nPassword: abc12345\nme@site.io',
      );
      expect(v(f, SmartFillLabels.user), 'me@site.io');
      expect(v(f, SmartFillLabels.password), 'abc12345');
    });
    test('plain handle is kept; spaced password only on the same line', () {
      final f = SmartFillParser.parse(
        'site.io\nUser: omar92\nPassword: a b c1',
      );
      expect(v(f, SmartFillLabels.user), 'omar92');
      expect(v(f, SmartFillLabels.password), 'a b c1');
      final g = SmartFillParser.parse(
        'site.io\nUser: omar92\nPassword\nsome words',
      );
      expect(v(g, SmartFillLabels.password), isNull);
    });
  });

  group('parseLines (spatial)', () {
    OcrLine ln(String t, double l, double top, double r, double h) =>
        OcrLine(t, l, top, r, top + h);

    test('browser screenshot with scrambled ML Kit order', () {
      final f = SmartFillParser.parseLines([
        ln('Platinum SYSTEMS', 1150, 480, 1400, 30),
        ln('Username*', 1100, 635, 1230, 22),
        ln('All Bookmarks', 1500, 60, 1680, 20),
        ln('Password*', 1100, 775, 1220, 22),
        ln('Database ER diagr...', 1050, 60, 1230, 20),
        ln('demo.platinumsys.io/#/auth/login', 190, 15, 640, 22),
        ln('Gmail', 60, 60, 120, 20),
        ln('Google Play Cons...', 150, 60, 330, 20),
        ln('Welcome', 1100, 540, 1250, 30),
        ln('Enter Your Username And Password', 1100, 585, 1500, 22),
        ln('eng.omar.control@gmail.com', 1115, 665, 1470, 24),
        ln('•', 1115, 802, 1127, 20),
        ln('Reset Password', 1100, 850, 1260, 22),
        ln('Login', 1250, 920, 1320, 24),
        ln('English', 1500, 400, 1580, 20),
        ln('Sign in', 1100, 500, 1200, 30),
      ]);
      expect(f.type, VaultEntryType.password);
      expect(f.title, 'Platinumsys');
      expect(v(f, SmartFillLabels.url), 'demo.platinumsys.io/#/auth/login');
      expect(v(f, SmartFillLabels.user), 'eng.omar.control@gmail.com');
      expect(f.fields.any((x) => x.label == SmartFillLabels.password), isFalse);
    });

    test('label left of value on the same row', () {
      final f = SmartFillParser.parseLines([
        ln('Password:', 100, 300, 230, 24),
        ln('hunter22', 300, 302, 420, 22),
        ln('Username:', 100, 200, 235, 24),
        ln('omar92', 300, 201, 390, 22),
        ln('site.io', 100, 100, 200, 22),
      ]);
      expect(f.type, VaultEntryType.password);
      expect(v(f, SmartFillLabels.user), 'omar92');
      expect(v(f, SmartFillLabels.password), 'hunter22');
    });

    test('value far below a label is not paired', () {
      final f = SmartFillParser.parseLines([
        ln('Username', 100, 100, 220, 24),
        ln('All Bookmarks', 100, 600, 300, 24),
        ln('me@site.io', 100, 900, 300, 24),
        ln('Password', 100, 140, 220, 24),
      ]);
      expect(v(f, SmartFillLabels.user), 'me@site.io');
      expect(v(f, SmartFillLabels.password), isNull);
    });
  });

  test('empty / random text yields nothing', () {
    expect(SmartFillParser.parse('').isEmpty, isTrue);
    expect(SmartFillParser.parse('hello world 12 345 6789').isEmpty, isTrue);
  });

  test(
    'browser login with only the email step (tabs and bookmarks ignored)',
    () {
      OcrLine l(String t, double x, double y, double w) =>
          OcrLine(t, x, y, x + w, y + 24);
      final lines = [
        l('Your Repositories', 215, 0, 140),
        l('Platinum', 880, 0, 70),
        l('ChatGPT: Chat, Work, Create', 1212, 0, 230),
        l('chatgpt.com', 216, 52, 117),
        l('Install', 1580, 52, 52),
        l('Gmail', 107, 103, 45),
        l('Google Play Cons...', 206, 103, 153),
        l('Excel', 421, 103, 42),
        l('YouTube', 516, 103, 66),
        l('Database ER diagr...', 1441, 103, 159),
        l('All Bookma', 1914, 103, 86),
        l('ChatGPT', 18, 166, 100),
        l('ChatGPT', 353, 166, 83),
        l('Log in', 1801, 166, 50),
        l('Sign up for fr', 1892, 166, 108),
        l('New chat', 48, 231, 76),
        l('Images', 48, 276, 57),
        l('Plugins', 48, 321, 58),
        l('Deep research', 48, 366, 115),
        l('See plans and pricing', 48, 411, 169),
        l('Help', 48, 456, 37),
        l('Settings', 48, 501, 65),
        l('Log in or sign up', 916, 388, 211),
        l("You'll get smarter responses and can upload files,", 808, 440, 427),
        l('images, and more.', 942, 468, 158),
        l('Continue with Google', 935, 545, 199),
        l('Continue with Apple', 942, 620, 186),
        l('Continue with phone', 940, 695, 190),
        l('OR', 1010, 760, 23),
        l('eng.omar.control@gmail.com', 813, 821, 266),
        l('Continue', 980, 896, 83),
        l('Get responses tailored to you', 21, 965, 237),
        l('Log in to get answers based on', 21, 996, 225),
        l('Log in', 135, 1106, 48),
      ];
      final f = SmartFillParser.parseLines(lines);
      expect(f.type, VaultEntryType.password);
      expect(f.title, 'Chatgpt');
      expect(v(f, SmartFillLabels.url), 'chatgpt.com');
      expect(v(f, SmartFillLabels.user), 'eng.omar.control@gmail.com');
      expect(v(f, SmartFillLabels.password), isNull);
      expect(
        f.fields.map((e) => e.value),
        isNot(contains('Chat, Work, Create')),
      );
    },
  );
}

void qrTests() {
  group('parseQr', () {
    test('wifi', () {
      final f = SmartFillParser.parseQr(r'WIFI:T:WPA;S:Home;P:pa\;ss;;');
      expect(f.type, VaultEntryType.wifi);
      expect(v(f, SmartFillLabels.ssid), 'Home');
      expect(v(f, SmartFillLabels.password), 'pa;ss');
    });
    test('otpauth', () {
      final f = SmartFillParser.parseQr(
        'otpauth://totp/GitHub:omar@x.com?secret=ABC&issuer=GitHub',
      );
      expect(f.type, VaultEntryType.security);
      expect(f.title, 'GitHub');
      expect(v(f, 'رابط Authenticator'), startsWith('otpauth://'));
      expect(secret(f, 'رابط Authenticator'), isTrue);
    });
    test('url', () {
      final f = SmartFillParser.parseQr('https://www.example.com/login');
      expect(f.type, VaultEntryType.password);
      expect(f.title, 'example.com');
      expect(v(f, SmartFillLabels.url), 'https://www.example.com/login');
    });
    test('mailto and unknown', () {
      expect(
        v(
          SmartFillParser.parseQr('mailto:a@b.com?subject=x'),
          SmartFillLabels.user,
        ),
        'a@b.com',
      );
      expect(SmartFillParser.parseQr('hello').isEmpty, isTrue);
    });
  });
}
