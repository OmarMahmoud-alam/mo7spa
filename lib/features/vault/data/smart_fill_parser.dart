import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/ocr_line.dart';

/// What [SmartFillParser] found in a block of (usually OCR'd) text.
///
/// Field labels are the exact ones from `VaultTemplates`, so the editor can
/// drop values on the template rows. None of this prints its values.
class SmartFill {
  final VaultEntryType? type;
  final String? title;
  final List<VaultField> fields;

  const SmartFill({this.type, this.title, this.fields = const []});

  static const empty = SmartFill();

  /// Nothing usable was recognised.
  bool get isEmpty => type == null && fields.isEmpty;

  /// Number of fields that carry a value.
  int get filledCount => fields.where((f) => f.value.isNotEmpty).length;

  @override
  String toString() => 'SmartFill(type: $type, fields: ${fields.length})';
}

// Template labels (kept in sync with VaultTemplates; a test checks this).
abstract final class SmartFillLabels {
  static const site = 'الموقع/التطبيق';
  static const url = 'الرابط';
  static const user = 'اسم المستخدم/الإيميل';
  static const password = 'الباسورد';
  static const ssid = 'اسم الشبكة';
  static const codes = 'أكواد الطوارئ';
  static const transferKind = 'النوع (IBAN/InstaPay/محفظة)';
  static const bank = 'البنك';
  static const transferNumber = 'الرقم/العنوان';
  static const holder = 'اسم صاحب الكارت';
  static const cardNumber = 'رقم الكارت';
  static const expiry = 'تاريخ الانتهاء';
  static const cvv = 'CVV';
  static const docType = 'نوع الوثيقة';
  static const docNumber = 'الرقم';
}

enum _Kind { user, pass, ssid, url, site, known, other }

class _Pair {
  final String label;
  final String value;
  final _Kind kind;

  /// The value was on the same line as the label ("Password: x"), i.e. the
  /// user/source explicitly tied them together.
  final bool sameLine;
  const _Pair(this.label, this.value, this.kind, {this.sameLine = false});
}

/// Turns recognised text into vault fields. Pure Dart; tolerant of OCR noise
/// (spaces/dashes inside numbers, O/0 and I/1 mix-ups, case, Arabic digits).
abstract final class SmartFillParser {
  /// OCR output with geometry. Rebuilds reading order, pairs each bare label
  /// (Username*, Password, ...) with the value physically next to it (right on
  /// the same row, or just below it), then runs [parse] on the result.
  static SmartFill parseLines(List<OcrLine> input) {
    final lines = input.where((l) => l.text.trim().isNotEmpty).toList();
    if (lines.isEmpty) return SmartFill.empty;

    // ---- Rows, top to bottom, items left to right.
    final byY = [...lines]..sort((a, b) => a.cy.compareTo(b.cy));
    final rows = <List<OcrLine>>[];
    for (final l in byY) {
      if (rows.isNotEmpty) {
        final r = rows.last;
        final top = r.map((e) => e.t).reduce((a, b) => a < b ? a : b);
        final bot = r.map((e) => e.b).reduce((a, b) => a > b ? a : b);
        final overlap = (l.b < bot ? l.b : bot) - (l.t > top ? l.t : top);
        final minH = l.h < (bot - top) ? l.h : (bot - top);
        if (minH > 0 && overlap >= 0.5 * minH) {
          r.add(l);
          continue;
        }
      }
      rows.add([l]);
    }
    for (final r in rows) {
      r.sort((a, b) => a.l.compareTo(b.l));
    }
    _dropBrowserChrome(rows);
    final ordered = <OcrLine>[for (final r in rows) ...r];

    // ---- Pair bare labels with a spatial neighbour.
    final pageW = ordered.map((e) => e.r).reduce((a, b) => a > b ? a : b);
    final values = <OcrLine, OcrLine>{}; // label line -> value line
    final taken = <OcrLine>{};
    final labels = [
      for (final l in ordered)
        if (_bareLabelKind(l.text) != null) l,
    ];
    bool eligible(OcrLine v) {
      final t = v.text.trim();
      return t.isNotEmpty &&
          _classify(_stripLabel(t)) == _Kind.other &&
          !_pairRe.hasMatch(t);
    }

    for (final lab in labels) {
      final h = lab.h <= 0 ? 1.0 : lab.h;
      OcrLine? right;
      for (final v in ordered) {
        if (identical(v, lab) || taken.contains(v)) continue;
        final sameRow = (v.cy - lab.cy).abs() < 0.6 * (v.h > h ? v.h : h);
        final gap = v.l - lab.r;
        if (sameRow &&
            gap > -0.5 * h &&
            gap <= 10 * h &&
            gap <= 0.6 * pageW &&
            (right == null || v.l < right.l)) {
          right = v;
        }
      }
      OcrLine? below;
      for (final v in ordered) {
        if (identical(v, lab) || taken.contains(v)) continue;
        final dy = v.t - lab.b;
        if (dy < -0.3 * h || dy > 3 * h || v.cy <= lab.cy) continue;
        final xOverlap =
            (v.r < lab.r ? v.r : lab.r) - (v.l > lab.l ? v.l : lab.l);
        final nearX = (v.l - lab.l).abs() <= 2 * h;
        if (xOverlap <= 0 && !nearX) continue;
        if (below == null || v.t < below.t) below = v;
      }
      // The closest thing below must itself be a plain value (not another
      // label or a button), otherwise this label has no value.
      final pick = right != null && eligible(right)
          ? right
          : (below != null && eligible(below) ? below : null);
      if (pick != null) {
        values[lab] = pick;
        taken.add(pick);
      }
    }

    // ---- Rebuild text in reading order.
    final out = StringBuffer();
    for (final l in ordered) {
      if (taken.contains(l)) continue;
      final kind = _bareLabelKind(l.text);
      if (kind == null) {
        out.writeln(l.text.trim());
        continue;
      }
      final label = _stripLabel(l.text);
      final v = values[l];
      if (v != null) {
        out.writeln('$label: ${v.text.trim()}');
      } else if (kind != _Kind.ssid) {
        // No value nearby. Keep the label (it still says "login form") with a
        // masked placeholder so the next unrelated line can't be taken.
        out.writeln('$label: •');
      }
    }
    return parse(out.toString());
  }

  static String _stripLabel(String t) =>
      t.trim().replaceFirst(RegExp(r'[\s*:：]+$'), '').trim();

  /// pass/user/ssid when [text] is a label with no value on its own line.
  static _Kind? _bareLabelKind(String text) {
    final s = _stripLabel(text);
    if (s.isEmpty || s.length > 25 || RegExp(r'[:：=]').hasMatch(s)) {
      return null;
    }
    final k = _classify(s);
    return k == _Kind.pass || k == _Kind.user || k == _Kind.ssid ? k : null;
  }

  /// Routes a decoded QR payload: Wi-Fi, otpauth (Authenticator), mailto:,
  /// tel: and URLs. Anything else (or an empty result) is [SmartFill.empty]
  /// so the caller can fall back to OCR text.
  static SmartFill parseQr(String payload) {
    final p = payload.trim();
    if (p.isEmpty) return SmartFill.empty;
    final lower = p.toLowerCase();
    if (lower.startsWith('wifi:')) return _wifiQr(p) ?? SmartFill.empty;
    if (lower.startsWith('otpauth://') ||
        lower.startsWith('otpauth-migration://')) {
      String? issuer;
      var label = '';
      final u = Uri.tryParse(p);
      if (u != null && lower.startsWith('otpauth://')) {
        issuer = u.queryParameters['issuer'];
        try {
          label = Uri.decodeComponent(u.path.replaceFirst('/', ''));
        } catch (_) {}
        final c = label.indexOf(':');
        if (c >= 0) {
          issuer ??= label.substring(0, c);
          label = label.substring(c + 1);
        }
      }
      final title = (issuer ?? '').trim().isNotEmpty
          ? issuer!.trim()
          : (label.trim().isNotEmpty ? label.trim() : null);
      return SmartFill(
        type: VaultEntryType.security,
        title: title,
        fields: [
          VaultField(label: 'رابط Authenticator', value: p, secret: true),
        ],
      );
    }
    if (lower.startsWith('mailto:')) {
      final addr = p.substring(7).split('?').first;
      if (addr.isEmpty) return SmartFill.empty;
      return SmartFill(
        type: VaultEntryType.password,
        fields: [VaultField(label: SmartFillLabels.user, value: addr)],
      );
    }
    if (lower.startsWith('tel:')) {
      final n = p.substring(4);
      if (n.isEmpty) return SmartFill.empty;
      return SmartFill(
        type: VaultEntryType.general,
        fields: [VaultField(label: 'رقم التليفون', value: n)],
      );
    }
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      final host = Uri.tryParse(p)?.host ?? '';
      return SmartFill(
        type: VaultEntryType.password,
        title: host.isEmpty ? null : host.replaceFirst(RegExp(r'^www\.'), ''),
        fields: [VaultField(label: SmartFillLabels.url, value: p)],
      );
    }
    return SmartFill.empty;
  }

  static SmartFill parse(String text) {
    var raw = _latinDigits(
      text.replaceAll('\r\n', '\n').replaceAll('\r', '\n'),
    );
    if (raw.trim().isEmpty) return SmartFill.empty;

    final qr = _wifiQr(raw);
    if (qr != null) return qr;

    // Same-length copies so offsets line up.
    final norm = _arNormalize(raw);
    var fixed = _fixDigitRuns(raw);
    final used = <String>[]; // compact values already placed in a field

    String mask(String s, int start, int end) =>
        s.replaceRange(start, end, '#' * (end - start));

    // ---- IBAN -----------------------------------------------------------
    String? iban;
    final eg = RegExp(
      r'(?<![A-Za-z0-9])EG[ \-]?((?:[0-9OIl][ \-]?){27})(?![0-9OIl])',
      caseSensitive: false,
    ).firstMatch(raw);
    if (eg != null) {
      final digits = eg[1]!
          .replaceAll(RegExp(r'[ \-]'), '')
          .replaceAll(RegExp('[Oo]'), '0')
          .replaceAll(RegExp('[Il]'), '1');
      iban = 'EG$digits';
      fixed = mask(fixed, eg.start, eg.end);
    } else {
      final g = _genericIban(raw);
      if (g != null) {
        iban = g.$1;
        fixed = mask(fixed, g.$2, g.$3);
      }
    }
    if (iban != null) used.add(iban.toLowerCase());

    // ---- InstaPay -------------------------------------------------------
    String? insta;
    final im = RegExp(
      r'([A-Za-z0-9._\-]{2,})[ ]?@[ ]?instapay\b',
      caseSensitive: false,
    ).firstMatch(raw);
    if (im != null) {
      insta = '${im[1]!.toLowerCase()}@instapay';
      fixed = mask(fixed, im.start, im.end);
      used.add(insta);
    }
    // Emails are looked for with InstaPay addresses hidden.
    final noInsta = im == null ? raw : mask(raw, im.start, im.end);

    // ---- Wallet number (needs a wallet word nearby) --------------------
    String? wallet;
    {
      final fl = fixed.split('\n');
      final nl = norm.split('\n');
      final re = RegExp(
        r'(?<!\d)(?<!\d[ \-])(?:(?:\+|00)?20[ \-]?0?|0)1[0125](?:[ \-]?\d){8}(?![ \-]?\d)',
      );
      for (var i = 0; i < fl.length && wallet == null; i++) {
        final m = re.firstMatch(fl[i]);
        if (m == null) continue;
        final lo = i - 2 < 0 ? 0 : i - 2;
        final hi = i + 2 >= nl.length ? nl.length - 1 : i + 2;
        final ctx = nl.sublist(lo, hi + 1).join('\n').toLowerCase();
        if (!_walletWords.hasMatch(ctx)) continue;
        var d = m[0]!.replaceAll(RegExp(r'\D'), '');
        if (d.startsWith('0020')) {
          d = d.substring(4);
        } else if (d.startsWith('20') && d.length > 11) {
          d = d.substring(2);
        }
        if (!d.startsWith('0')) d = '0$d';
        if (d.length != 11) continue;
        wallet = d;
        used.add(d);
        // Mask that line segment in `fixed`.
        var offset = 0;
        for (var k = 0; k < i; k++) {
          offset += fl[k].length + 1;
        }
        fixed = mask(fixed, offset + m.start, offset + m.end);
      }
    }

    // ---- Egyptian national ID ------------------------------------------
    String? nationalId;
    for (final m in RegExp(
      r'(?<!\d)(?<!\d[ \-])[23](?:[ \-]?\d){13}(?![ \-]?\d)',
    ).allMatches(fixed)) {
      final d = m[0]!.replaceAll(RegExp(r'\D'), '');
      final mm = int.parse(d.substring(3, 5));
      final dd = int.parse(d.substring(5, 7));
      if (mm < 1 || mm > 12 || dd < 1 || dd > 31) continue;
      nationalId = d;
      fixed = mask(fixed, m.start, m.end);
      used.add(d);
      break;
    }

    // ---- Card -----------------------------------------------------------
    String? cardNumber;
    final card = _findCard(fixed);
    if (card != null) {
      cardNumber = card.$1;
      fixed = mask(fixed, card.$2, card.$3);
      used.add(cardNumber);
    }

    String? expiry;
    String? cvv;
    String? holder;
    if (cardNumber != null) {
      expiry = _expiry(fixed, norm);
      final cm = RegExp(
        r'(?:cvv2?|cvc2?|csc|cid|cvn|كود الامان|رمز الامان|الامان)[^\d\n]{0,12}?(\d{3,4})(?!\d)',
        caseSensitive: false,
      ).firstMatch(_overlay(norm, fixed));
      cvv = cm?[1];
      holder = _holder(raw, cardNumber);
    }

    final bank = _bank(norm.toLowerCase());

    // ---- Label: value pairs --------------------------------------------
    final pairs = _pairs(raw);
    _Pair? first(_Kind k) {
      for (final p in pairs) {
        if (p.kind == k && p.value.isNotEmpty) return p;
      }
      return null;
    }

    final passPair = first(_Kind.pass);
    final ssidPair = first(_Kind.ssid);
    _Pair? userPair;
    for (final p in pairs) {
      if (p.kind == _Kind.user && _validUser(p) != null) {
        userPair = p;
        break;
      }
    }
    final urlPair = first(_Kind.url);
    final sitePair = first(_Kind.site);

    final email = RegExp(
      r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}',
    ).firstMatch(noInsta)?[0];

    // Domain: from a URL pair, or free-floating (emails hidden).
    var emailFree = noInsta;
    for (final m in RegExp(
      r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}',
    ).allMatches(noInsta)) {
      emailFree = mask(emailFree, m.start, m.end);
    }
    String? urlText = urlPair != null ? _domainOf(urlPair.value)?.$2 : null;
    String? host = urlPair != null ? _domainOf(urlPair.value)?.$1 : null;
    if (host == null) {
      final d = _domainOf(emailFree);
      host = d?.$1;
      urlText = d?.$2;
    }

    // ---- Backup codes ---------------------------------------------------
    final codes = _backupCodes(raw, norm);

    // ---- Decide the type & build fields --------------------------------
    VaultEntryType? type;
    String? title;
    final fields = <VaultField>[];
    final extras = <VaultField>[];
    final consumed = <String>{}; // pair labels already placed

    void add(String label, String? value, {bool secret = false}) {
      if (value == null || value.trim().isEmpty) return;
      fields.add(VaultField(label: label, value: value.trim(), secret: secret));
    }

    if (cardNumber != null) {
      type = VaultEntryType.card;
      add(SmartFillLabels.bank, bank);
      add(SmartFillLabels.holder, holder);
      add(SmartFillLabels.cardNumber, _group4(cardNumber), secret: true);
      add(SmartFillLabels.expiry, expiry);
      add(SmartFillLabels.cvv, cvv, secret: true);
      title = bank != null ? 'كارت $bank' : 'كارت';
      if (iban != null) extras.add(VaultField(label: 'IBAN', value: iban));
    } else if (iban != null || insta != null || wallet != null) {
      type = VaultEntryType.transfer;
      final entries = <(String, String)>[
        if (iban != null) ('IBAN', iban),
        if (insta != null) ('InstaPay', insta),
        if (wallet != null) ('محفظة', wallet),
      ];
      add(SmartFillLabels.transferKind, entries.first.$1);
      add(SmartFillLabels.bank, bank);
      add(SmartFillLabels.transferNumber, entries.first.$2);
      for (final e in entries.skip(1)) {
        extras.add(VaultField(label: e.$1, value: e.$2));
      }
      title = bank != null ? '${entries.first.$1} $bank' : entries.first.$1;
    } else if (ssidPair != null) {
      type = VaultEntryType.wifi;
      add(SmartFillLabels.ssid, ssidPair.value);
      add(
        SmartFillLabels.password,
        passPair == null ? null : _validPass(passPair),
        secret: true,
      );
      title = ssidPair.value;
      consumed.addAll([ssidPair.label, if (passPair != null) passPair.label]);
    } else if (nationalId != null) {
      type = VaultEntryType.document;
      add(SmartFillLabels.docType, 'بطاقة رقم قومي');
      add(SmartFillLabels.docNumber, nationalId, secret: true);
      title = 'بطاقة الرقم القومي';
    } else if (codes != null) {
      type = VaultEntryType.security;
      add(SmartFillLabels.codes, codes.join('\n'), secret: true);
      if (host != null) title = _titleFromHost(host);
    } else if (passPair != null) {
      type = VaultEntryType.password;
      final siteName = sitePair != null && _domainOf(sitePair.value) == null
          ? sitePair.value
          : null;
      title = host != null ? _titleFromHost(host) : siteName;
      add(SmartFillLabels.site, title);
      add(SmartFillLabels.url, urlText);
      final pass = _validPass(passPair);
      final passIsEmail =
          pass != null && RegExp(r'^\S+@\S+\.[A-Za-z]{2,}$').hasMatch(pass);
      // OCR can put labels before values, pairing "Password" with the email.
      var user = userPair == null ? null : _validUser(userPair);
      // An email anywhere beats a user value that isn't email/phone/handle.
      if (email != null && (user == null || !_handleLike(user))) user = email;
      add(SmartFillLabels.user, user ?? (passIsEmail ? pass : null));
      if (!passIsEmail) {
        add(SmartFillLabels.password, pass, secret: true);
      }
      consumed.addAll([
        passPair.label,
        if (userPair != null) userPair.label,
        if (urlPair != null) urlPair.label,
        if (sitePair != null) sitePair.label,
      ]);
    } else if (host != null &&
        (email != null || userPair != null) &&
        _loginCue.hasMatch(norm.toLowerCase())) {
      // A login page that only shows the email step (no password field).
      type = VaultEntryType.password;
      title = _titleFromHost(host);
      add(SmartFillLabels.site, title);
      add(SmartFillLabels.url, urlText);
      final user = userPair != null && _realSecret(userPair.value) != null
          ? userPair.value
          : null;
      add(SmartFillLabels.user, user ?? email);
      consumed.addAll([
        if (userPair != null) userPair.label,
        if (urlPair != null) urlPair.label,
      ]);
    }

    // ---- Generic "Label: value" leftovers ------------------------------
    final have = {for (final f in fields) f.label};
    final compactUsed = used.map(_compact).where((s) => s.length >= 4).toList();
    for (final p in pairs) {
      if (p.value.isEmpty || p.kind != _Kind.other) continue;
      if (consumed.contains(p.label)) continue;
      if (have.contains(p.label)) continue;
      final cv = _compact(p.value);
      if (compactUsed.any((u) => cv.contains(u))) continue;
      have.add(p.label);
      extras.add(
        VaultField(
          label: p.label,
          value: p.value,
          secret: _secretLabel.hasMatch(_arNormalize(p.label)),
        ),
      );
    }
    fields.addAll(extras);

    if (type == null && fields.isEmpty) return SmartFill.empty;
    return SmartFill(type: type, title: title, fields: fields);
  }

  // ------------------------------------------------------------------------
  // Helpers

  static final _walletWords = RegExp(
    r'كاش|wallet|محفظ|vodafone|فودافون|orange|اورنج|اورانج|etisalat|اتصالات|we pay|وي باي|cash',
    caseSensitive: false,
  );

  static final _secretLabel = RegExp(
    r'pass|pin|cvv|cvc|code|secret|token|key|سر|رمز|كود|باسورد|مفتاح',
    caseSensitive: false,
  );

  static String _latinDigits(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    final b = StringBuffer();
    for (final r in s.runes) {
      final c = String.fromCharCode(r);
      var i = ar.indexOf(c);
      if (i < 0) i = fa.indexOf(c);
      b.write(i >= 0 ? '$i' : c);
    }
    return b.toString();
  }

  /// Char-for-char Arabic folding (same length as the input).
  static String _arNormalize(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      switch (r) {
        case 0x0623 || 0x0625 || 0x0622:
          b.write('ا');
        case 0x0649:
          b.write('ي');
        case 0x0629:
          b.write('ه');
        default:
          b.writeCharCode(r);
      }
    }
    return b.toString();
  }

  static final _digitRun = RegExp(
    r'(?<![A-Za-z0-9])[0-9OoIl][0-9OoIl \-]{6,}[0-9OoIl](?![A-Za-z0-9])',
  );

  /// Inside runs that are mostly digits, reads O as 0 and I/l as 1.
  static String _fixDigitRuns(String s) => s.replaceAllMapped(_digitRun, (m) {
    final t = m[0]!;
    var digits = 0, total = 0;
    for (final c in t.codeUnits) {
      if (c == 0x20 || c == 0x2D) continue;
      total++;
      if (c >= 0x30 && c <= 0x39) digits++;
    }
    if (total == 0 || digits / total < 0.8) return t;
    return t.replaceAll(RegExp('[Oo]'), '0').replaceAll(RegExp('[Il]'), '1');
  });

  /// `norm` with the digit-fixed/masked characters of `fixed` laid over it
  /// (so keyword + value searches see O->0 fixes and don't see the card).
  static String _overlay(String norm, String fixed) {
    final b = StringBuffer();
    for (var i = 0; i < norm.length; i++) {
      final f = fixed.codeUnitAt(i);
      final isDigitish = f >= 0x30 && f <= 0x39;
      b.write(isDigitish || f == 0x23 ? fixed[i] : norm[i]);
    }
    return b.toString();
  }

  static String _compact(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s\-]'), '');

  static String _group4(String d) => [
    for (var i = 0; i < d.length; i += 4)
      d.substring(i, i + 4 > d.length ? d.length : i + 4),
  ].join(' ');

  // ---- Wi-Fi QR ----------------------------------------------------------

  static SmartFill? _wifiQr(String raw) {
    final m = RegExp(r'WIFI:', caseSensitive: false).firstMatch(raw);
    if (m == null) return null;
    final props = <String, String>{};
    final sb = StringBuffer();
    String? key;
    var i = m.end;
    for (; i < raw.length; i++) {
      final c = raw[i];
      if (c == '\\' && i + 1 < raw.length) {
        sb.write(raw[++i]);
      } else if (c == ':' && key == null) {
        key = sb.toString().toUpperCase();
        sb.clear();
      } else if (c == ';') {
        if (key != null) {
          props[key] = sb.toString();
        } else if (sb.isEmpty) {
          break; // ';;' ends the payload
        }
        key = null;
        sb.clear();
        if (i + 1 < raw.length && raw[i + 1] == ';') break;
      } else if (c == '\n' && key == null) {
        break;
      } else {
        sb.write(c);
      }
    }
    if (key != null && sb.isNotEmpty) props[key] = sb.toString();
    final ssid = props['S'];
    if (ssid == null || ssid.isEmpty) return null;
    final open = (props['T'] ?? '').toLowerCase() == 'nopass';
    final pw = open ? null : props['P'];
    return SmartFill(
      type: VaultEntryType.wifi,
      title: ssid,
      fields: [
        VaultField(label: SmartFillLabels.ssid, value: ssid),
        if (pw != null && pw.isNotEmpty)
          VaultField(label: SmartFillLabels.password, value: pw, secret: true),
      ],
    );
  }

  // ---- IBAN --------------------------------------------------------------

  static const _ibanLengths = {
    'EG': 29,
    'SA': 24,
    'AE': 23,
    'GB': 22,
    'DE': 22,
    'FR': 27,
    'IT': 27,
    'ES': 24,
    'NL': 18,
    'BE': 16,
    'CH': 21,
    'TR': 26,
    'JO': 30,
    'KW': 30,
    'QA': 29,
    'BH': 22,
    'LB': 28,
    'IE': 22,
    'PT': 25,
    'AT': 20,
    'PL': 28,
  };

  static (String, int, int)? _genericIban(String raw) {
    final re = RegExp(
      r'(?<![A-Za-z0-9])[A-Za-z]{2}\d{2}(?:[ \-]?[A-Za-z0-9]){11,30}',
    );
    for (final m in re.allMatches(raw)) {
      final spans = <int>[]; // end offset (in raw) after each alnum char
      final buf = StringBuffer();
      for (var i = m.start; i < m.end; i++) {
        final c = raw[i];
        if (c == ' ' || c == '-') continue;
        buf.write(c.toUpperCase());
        spans.add(i + 1);
      }
      final s = buf.toString();
      final cc = s.substring(0, 2);
      final known = _ibanLengths[cc];
      final lens = known != null ? [known] : [for (var l = 15; l <= 34; l++) l];
      for (final l in lens) {
        if (l > s.length) break;
        final cand = s.substring(0, l);
        if (_mod97(cand)) return (cand, m.start, spans[l - 1]);
      }
    }
    return null;
  }

  static bool _mod97(String iban) {
    if (iban.length < 15 || iban.length > 34) return false;
    final r = iban.substring(4) + iban.substring(0, 4);
    var rem = 0;
    for (final u in r.codeUnits) {
      if (u >= 0x30 && u <= 0x39) {
        rem = (rem * 10 + (u - 0x30)) % 97;
      } else if (u >= 0x41 && u <= 0x5A) {
        rem = (rem * 100 + (u - 0x41 + 10)) % 97;
      } else {
        return false;
      }
    }
    return rem == 1;
  }

  // ---- Card --------------------------------------------------------------

  static bool _luhn(String d) {
    var sum = 0;
    var alt = false;
    for (var i = d.length - 1; i >= 0; i--) {
      var n = d.codeUnitAt(i) - 0x30;
      if (alt) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alt = !alt;
    }
    return sum % 10 == 0;
  }

  static (String, int, int)? _findCard(String s) {
    const order = [16, 15, 19, 14, 13, 18, 17];
    final runs = RegExp(r'\d+(?:[ \-]\d+)*').allMatches(s);
    final candidates = <int, (String, int, int)>{};
    for (final run in runs) {
      final groups = RegExp(r'\d+').allMatches(run[0]!).toList();
      if (groups.any((g) => g[0]!.length > 19)) continue;
      for (var i = 0; i < groups.length; i++) {
        var digits = '';
        for (var j = i; j < groups.length; j++) {
          digits += groups[j][0]!;
          if (digits.length > 19) break;
          final len = digits.length;
          if (len < 13 || candidates.containsKey(len)) continue;
          if (digits.startsWith('0') || digits.startsWith('1')) continue;
          if (RegExp(r'^(\d)\1+$').hasMatch(digits)) continue;
          if (_luhn(digits)) {
            candidates[len] = (
              digits,
              run.start + groups[i].start,
              run.start + groups[j].end,
            );
          }
        }
      }
    }
    for (final l in order) {
      if (candidates.containsKey(l)) return candidates[l];
    }
    return null;
  }

  static String? _expiry(String fixed, String norm) {
    final text = _overlay(norm, fixed);
    final re = RegExp(
      r'(?<!\d)(0[1-9]|1[0-2])[ ]?[/\\\-][ ]?(\d{4}|\d{2})(?!\d)',
    );
    final hits = <(String, bool)>[];
    for (final m in re.allMatches(text)) {
      final y = m[2]!;
      final yy = int.parse(y.length == 4 ? y.substring(2) : y);
      if (yy < 20 || yy > 60) continue;
      if (y.length == 4 && !y.startsWith('20')) continue;
      final from = m.start - 24 < 0 ? 0 : m.start - 24;
      final ctx = text.substring(from, m.start).toLowerCase();
      final kw = RegExp(
        r'thru|through|exp|valid|until|end|انتهاء|صالح|حتي|حتى',
      ).hasMatch(ctx);
      hits.add(('${m[1]}/$y', kw));
    }
    if (hits.isEmpty) return null;
    for (final h in hits) {
      if (h.$2) return h.$1;
    }
    return hits.last.$1;
  }

  static const _notNames = {
    'VALID',
    'THRU',
    'GOOD',
    'DEBIT',
    'CREDIT',
    'PLATINUM',
    'GOLD',
    'CLASSIC',
    'VISA',
    'MASTERCARD',
    'MASTER',
    'CARD',
    'BANK',
    'EGYPT',
    'MEEZA',
    'ELECTRON',
    'INTERNATIONAL',
    'COMMERCIAL',
    'NATIONAL',
    'MISR',
    'BANQUE',
    'QNB',
    'HSBC',
    'CIB',
    'NBE',
    'PREPAID',
    'MEMBER',
    'SINCE',
    'EXPIRES',
    'EXPIRY',
    'CVV',
    'CVC',
    'DATE',
    'MONTH',
    'YEAR',
    'END',
    'FROM',
    'CONTACTLESS',
    'WORLD',
    'TITANIUM',
    'SIGNATURE',
    'PAY',
    'CASH',
    'FAWRY',
    'WALLET',
    'AUTHORIZED',
    'NOT',
    'ADIB',
    'AAIB',
    'ALEX',
    'PLUS',
    'BUSINESS',
  };

  static String? _holder(String raw, String number) {
    final lines = raw.split('\n');
    var numberLine = -1;
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      if (l.replaceAll(RegExp(r'[^0-9OoIl]'), '').length >= 12 &&
          l.replaceAll(RegExp(r'\D'), '').length >= 8) {
        numberLine = i;
        break;
      }
    }
    final tok = RegExp(r"^[A-Z0][A-Z0.'\-]*$");
    String? pick(Iterable<int> idx) {
      for (final i in idx) {
        final line = lines[i].trim().replaceAll(RegExp(r'\s+'), ' ');
        final words = line.split(' ');
        if (words.length < 2 || words.length > 4) continue;
        if (!words.every((w) => tok.hasMatch(w))) continue;
        if (words.any((w) => w.replaceAll(RegExp(r"[^A-Z]"), '').length < 2)) {
          continue;
        }
        if (words.any((w) => _notNames.contains(w.replaceAll('0', 'O')))) {
          continue;
        }
        return words.map((w) => w.replaceAll('0', 'O')).join(' ');
      }
      return null;
    }

    final all = List.generate(lines.length, (i) => i);
    return pick(all.where((i) => i > numberLine)) ?? pick(all);
  }

  // ---- Bank --------------------------------------------------------------

  static final _banks = <(RegExp, String)>[
    (RegExp(r'\bcib\b|commercial international bank|التجاري الدولي'), 'CIB'),
    (RegExp(r'\bnbe\b|national bank of egypt|البنك الاهلي'), 'البنك الأهلي'),
    (RegExp(r'banque misr|بنك مصر'), 'بنك مصر'),
    (RegExp(r'\bqnb\b|قطر الوطني'), 'QNB'),
    (RegExp(r'\bhsbc\b'), 'HSBC'),
    (RegExp(r'\badib\b|مصرف ابوظبي الاسلامي'), 'ADIB'),
    (RegExp(r'\baaib\b|العربي الافريقي'), 'AAIB'),
    (RegExp(r'alex(?:andria)?[ ]?bank|بنك الاسكندريه'), 'Alex Bank'),
    (RegExp(r'fawry|فوري'), 'Fawry'),
    (RegExp(r'meeza|ميزه'), 'Meeza'),
  ];

  static String? _bank(String lowerNorm) {
    for (final b in _banks) {
      if (b.$1.hasMatch(lowerNorm)) return b.$2;
    }
    return null;
  }

  static final _addressRe = RegExp(
    r'^(https?://)?(www\.)?([a-z0-9-]+\.)+[a-z]{2,}(/\S*)?$',
    caseSensitive: false,
  );

  /// A browser screenshot: keeps the address bar's URL, drops the tab titles
  /// above it, the buttons beside it and the bookmarks bar under it.
  static void _dropBrowserChrome(List<List<OcrLine>> rows) {
    if (rows.isEmpty) return;
    final pageH = rows.last.map((e) => e.b).reduce((a, b) => a > b ? a : b);
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].first.t > 0.25 * pageH) return;
      final url = rows[i].where((l) => _addressRe.hasMatch(l.text.trim()));
      if (url.isEmpty) continue;
      final keep = url.first;
      final bookmarks = i + 1 < rows.length && rows[i + 1].length >= 4;
      rows
        ..removeRange(0, bookmarks ? i + 2 : i + 1)
        ..insert(0, [keep]);
      return;
    }
  }

  /// Null for what a screenshot shows instead of a secret: masking dots
  /// ("••••"), or a neighbouring label/button ("Reset Password", "Login").
  static String? _realSecret(String value) {
    final v = value.trim();
    if (v.isEmpty) return null;
    if (RegExp(r'^[\s•●∙·◦⋅*.]+$').hasMatch(v)) return null;
    if (_classify(v) != _Kind.other) return null;
    if (RegExp(
      r'^(log ?in|sign ?in|sign ?up|show|hide|forgot.*|reset.*|remember me|submit|next|دخول|تسجيل الدخول)$',
      caseSensitive: false,
    ).hasMatch(v)) {
      return null;
    }
    return v;
  }

  static final _ellipsis = RegExp(r'\.{3,}|…');

  /// UI chrome rather than data: ellipsised text, or Title Case phrases / known
  /// button words ("All Bookmarks", "Reset Password", "Sign in").
  static bool _chromeLike(String v) {
    if (_ellipsis.hasMatch(v)) return true;
    if (RegExp(
      r'^(log ?in|sign ?in|sign ?up|log ?out|sign ?out|register|create account)\b',
      caseSensitive: false,
    ).hasMatch(v)) {
      return true;
    }
    final words = v.trim().split(RegExp(r'\s+'));
    return words.length >= 2 &&
        words.every((w) => RegExp(r'^[A-Z][A-Za-z]*$').hasMatch(w));
  }

  /// A username/email/phone/handle: one token, no spaces.
  static bool _handleLike(String v) =>
      !RegExp(r'\s').hasMatch(v) && v.length >= 2 && !_chromeLike(v);

  /// The pair's value if it can be a username, else null.
  static String? _validUser(_Pair p) {
    final v = _realSecret(p.value);
    if (v == null || _ellipsis.hasMatch(v)) return null;
    if (_handleLike(v)) return v;
    // Names with spaces only after an explicit "Name: ..." style label.
    if (p.sameLine &&
        RegExp(
          r'name|اسم|الاسم',
        ).hasMatch(_arNormalize(p.label).toLowerCase())) {
      return v;
    }
    return null;
  }

  /// The pair's value if it can be a password, else null.
  static String? _validPass(_Pair p) {
    final v = _realSecret(p.value);
    if (v == null || _ellipsis.hasMatch(v)) return null;
    if (p.sameLine) return v; // explicit "Password: ..." may contain spaces
    if (RegExp(r'\s').hasMatch(v) || _chromeLike(v)) return null;
    return v;
  }

  // ---- Label: value ------------------------------------------------------

  static final _pairRe = RegExp(r'^\s*([^:：=\n]{1,40}?)\s*[:：=]\s*(.*?)\s*$');

  static List<_Pair> _pairs(String raw) {
    final lines = raw.split('\n');
    final out = <_Pair>[];
    for (var i = 0; i < lines.length; i++) {
      final m = _pairRe.firstMatch(lines[i]);
      if (m == null) {
        // A bare label ("كلمة المرور") with its value on the next line.
        final bare = lines[i].trim();
        final k = bare.length <= 25 ? _classify(bare) : _Kind.other;
        if ((k == _Kind.pass || k == _Kind.user || k == _Kind.ssid) &&
            i + 1 < lines.length) {
          final next = lines[i + 1].trim();
          if (next.isNotEmpty &&
              _classify(next) == _Kind.other &&
              !_pairRe.hasMatch(next)) {
            out.add(_Pair(bare, next, k));
            i++;
          }
        }
        continue;
      }
      final label = m[1]!.trim();
      var value = m[2]!.trim();
      if (label.isEmpty || !RegExp(r'[A-Za-z؀-ۿ]').hasMatch(label)) {
        continue;
      }
      if (RegExp(
        r'^(https?|ftp|wifi)$',
        caseSensitive: false,
      ).hasMatch(label)) {
        continue;
      }
      if (value.startsWith('//')) continue;
      final same = value.isNotEmpty;
      if (value.isEmpty && i + 1 < lines.length) {
        final next = lines[i + 1].trim();
        if (next.isNotEmpty && !_pairRe.hasMatch(next)) {
          value = next;
          i++;
        }
      }
      out.add(_Pair(label, value, _classify(label), sameLine: same));
    }
    return out;
  }

  static final _passRe = RegExp(
    r'(^|[^a-z])(password|passcode|passwd|pwd|pass|pw)([^a-z]|$)|كلمه السر|كلمه المرور|الباسورد|باسورد|الرمز السري',
  );
  static final _ssidRe = RegExp(
    r'(^|[^a-z])(ssid|network|wi-?fi name|wifi)([^a-z]|$)|اسم الشبكه|الشبكه',
  );
  static final _userRe = RegExp(
    r'(^|[^a-z])(username|user name|user|login|user id|userid|email|e-mail|mail)([^a-z]|$)|اسم المستخدم|المستخدم|الايميل|البريد|اسم الدخول',
  );
  static final _urlRe = RegExp(
    r'(^|[^a-z])(url|link|website|web|site)([^a-z]|$)|الموقع|الرابط|رابط',
  );
  static final _loginCue = RegExp(
    r'log ?in|sign ?in|sign ?up|continue with|تسجيل الدخول|دخول|انشاء حساب',
  );
  static final _knownRe = RegExp(
    r'cvv|cvc|exp|valid|card|iban|instapay|رقم الكارت|انتهاء|الامان',
  );

  static _Kind _classify(String label) {
    final l = _arNormalize(label).toLowerCase();
    if (_passRe.hasMatch(l)) return _Kind.pass;
    if (_ssidRe.hasMatch(l)) return _Kind.ssid;
    if (_userRe.hasMatch(l)) return _Kind.user;
    if (_urlRe.hasMatch(l)) {
      return RegExp(r'site|الموقع').hasMatch(l) ? _Kind.site : _Kind.url;
    }
    if (_knownRe.hasMatch(l)) return _Kind.known;
    return _Kind.other;
  }

  // ---- Domains -----------------------------------------------------------

  static const _tlds = {
    'com',
    'net',
    'org',
    'io',
    'co',
    'eg',
    'me',
    'app',
    'dev',
    'edu',
    'gov',
    'info',
    'biz',
    'tv',
    'ai',
    'xyz',
    'online',
    'store',
    'shop',
    'tech',
    'site',
    'ly',
    'us',
    'uk',
    'de',
    'fr',
    'sa',
    'ae',
    'ws',
    'cloud',
    'to',
  };

  /// (host, text-to-show) for the first domain-like token in [s].
  static (String, String)? _domainOf(String s) {
    final m = RegExp(
      r'(?<![@\w.])((?:https?://)?(?:www\.)?((?:[a-z0-9][a-z0-9\-]*\.)+([a-z]{2,}))(?:[/:?#]\S*)?)',
      caseSensitive: false,
    ).allMatches(s).where((m) => _tlds.contains(m[3]!.toLowerCase()));
    if (m.isEmpty) return null;
    final x = m.first;
    return (x[2]!.toLowerCase(), x[1]!);
  }

  static String _titleFromHost(String host) {
    final parts = host.split('.')..removeWhere((p) => p == 'www');
    if (parts.length > 1) parts.removeLast();
    if (parts.length > 1 &&
        const {
          'com',
          'co',
          'org',
          'net',
          'gov',
          'edu',
          'ac',
        }.contains(parts.last)) {
      parts.removeLast();
    }
    final name = parts.last;
    return name[0].toUpperCase() + name.substring(1);
  }

  // ---- Backup codes ------------------------------------------------------

  static List<String>? _backupCodes(String raw, String norm) {
    final header = RegExp(
      r'backup|recovery|codes?\b|emergency|اكواد|كود الطوارئ|الطوارئ|رموز|استرداد|احتياطي',
      caseSensitive: false,
    );
    if (!header.hasMatch(norm)) return null;
    final out = <String>[];
    final single = RegExp(r'^[A-Za-z0-9]{8,10}$');
    final pair = RegExp(r'^([A-Za-z0-9]{4,5})([ \-])([A-Za-z0-9]{4,5})$');
    for (final line in raw.split('\n')) {
      for (var piece in line.trim().split(RegExp(r'\s{2,}|\t|[,;،]\s*'))) {
        piece = piece.trim().replaceFirst(
          RegExp(r'^(?:\d{1,2}[.)]\s+|[•\-*·]\s*)'),
          '',
        );
        if (piece.isEmpty) continue;
        final hasDigit = RegExp(r'\d').hasMatch(piece);
        if (single.hasMatch(piece) && hasDigit) {
          out.add(piece);
          continue;
        }
        final p = pair.firstMatch(piece);
        if (p != null) {
          final ok = hasDigit || (p[2] == '-' && p[1]!.length == p[3]!.length);
          if (ok) out.add(piece);
        }
      }
    }
    final seen = <String>{};
    final uniq = out.where(seen.add).toList();
    return uniq.length >= 4 ? uniq : null;
  }
}
