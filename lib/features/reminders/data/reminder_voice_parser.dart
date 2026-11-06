import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';

/// What was understood from a spoken reminder. Null fields were not said.
class ReminderVoiceResult {
  final String? title;
  final DateTime? date;
  final int? minutes;
  final ReminderRepeat? repeat;
  final ReminderKind? kind;
  final int? amount; // piasters

  const ReminderVoiceResult({
    this.title,
    this.date,
    this.minutes,
    this.repeat,
    this.kind,
    this.amount,
  });
}

/// Turns Egyptian-Arabic speech like
/// "فكرني بكشف الدكتور يوم الخميس الساعة 5" or
/// "فاتورة الكهربا 350 جنيه كل شهر يوم 10" into reminder fields.
/// Pure Dart, no I/O.
class ReminderVoiceParser {
  ReminderVoiceParser._();

  static const _lead = {
    'فكرني',
    'ذكرني',
    'افكرك',
    'نبهني',
    'عايز',
    'عاوز',
    'محتاج',
    'لازم',
    'ضيف',
    'سجل',
    'تذكير',
  };

  static const _filler = {'ان', 'اني', 'يوم', 'في', 'فى', 'ب', 'على', 'الساعه'};

  /// DateTime.weekday per (normalized) spoken name.
  static const _weekdays = {
    'السبت': DateTime.saturday,
    'سبت': DateTime.saturday,
    'الحد': DateTime.sunday,
    'الاحد': DateTime.sunday,
    'حد': DateTime.sunday,
    'احد': DateTime.sunday,
    'الاتنين': DateTime.monday,
    'الاثنين': DateTime.monday,
    'اتنين': DateTime.monday,
    'التلات': DateTime.tuesday,
    'الثلاثاء': DateTime.tuesday,
    'التلاتاء': DateTime.tuesday,
    'الاربع': DateTime.wednesday,
    'الاربعاء': DateTime.wednesday,
    'الخميس': DateTime.thursday,
    'خميس': DateTime.thursday,
    'الجمعه': DateTime.friday,
    'جمعه': DateTime.friday,
  };

  static const _months = {
    'يناير': 1,
    'فبراير': 2,
    'مارس': 3,
    'ابريل': 4,
    'مايو': 5,
    'يونيو': 6,
    'يونيه': 6,
    'يوليو': 7,
    'يوليه': 7,
    'اغسطس': 8,
    'سبتمبر': 9,
    'اكتوبر': 10,
    'نوفمبر': 11,
    'ديسمبر': 12,
  };

  static const _numberWords = {
    'واحد': 1,
    'وحده': 1,
    'اتنين': 2,
    'تلاته': 3,
    'تلات': 3,
    'اربعه': 4,
    'اربع': 4,
    'خمسه': 5,
    'خمس': 5,
    'سته': 6,
    'ست': 6,
    'سبعه': 7,
    'سبع': 7,
    'تمانيه': 8,
    'تمان': 8,
    'تسعه': 9,
    'تسع': 9,
    'عشره': 10,
    'عشر': 10,
    'حداشر': 11,
    'اتناشر': 12,
  };

  static const _billWords = {
    'فاتوره',
    'فاتورة',
    'ادفع',
    'دفع',
    'قسط',
    'ايجار',
    'اشتراك',
    'الفاتوره',
    'القسط',
    'الايجار',
    'الاشتراك',
  };

  static const _currency = {'جنيه', 'جنيها', 'ج', 'جم', 'ج.م'};

  /// Parts of the day, with the time used when no hour is said.
  static const _parts = {
    'الصبح': 9 * 60,
    'صباحا': 9 * 60,
    'الفجر': 5 * 60,
    'الضهر': 13 * 60,
    'الظهر': 13 * 60,
    'العصر': 16 * 60,
    'المغرب': 18 * 60,
    'بالليل': 21 * 60,
    'الليل': 21 * 60,
    'بليل': 21 * 60,
    'مساء': 20 * 60,
    'مساءا': 20 * 60,
  };

  static const _monthNames = [
    'يناير',
    'فبراير',
    'مارس',
    'ابريل',
    'مايو',
    'يونيو',
    'يوليو',
    'اغسطس',
    'سبتمبر',
    'اكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// [hour]:[minute] said with an optional part of day → minutes after
  /// midnight. Without a part, 1-6 means afternoon/evening.
  static int _clock(int hour, int minute, String? part) {
    var h = hour;
    if (part == null) {
      if (h >= 1 && h <= 6) h += 12;
    } else if (part == 'الصبح' || part == 'صباحا' || part == 'الفجر') {
      if (h == 12) h = 0;
    } else if (part == 'الضهر' || part == 'الظهر') {
      if (h < 11) h += 12;
    } else if (h < 12) {
      h += 12;
    }
    var total = h * 60 + minute;
    if (total < 0) total += 24 * 60;
    return total % (24 * 60);
  }

  static ReminderVoiceResult parse(String text, DateTime now) {
    final original = ArabicText.westernDigits(text)
        // "5:30" → "الساعه 5 @30"
        .replaceAllMapped(
          RegExp(r'(\d{1,2}):(\d{2})'),
          (m) => ' الساعه ${m[1]} @${m[2]} ',
        )
        // "10/11" → "10 نوفمبر"
        .replaceAllMapped(RegExp(r'\b(\d{1,2})/(\d{1,2})\b'), (m) {
          final mo = int.parse(m[2]!);
          return mo >= 1 && mo <= 12
              ? ' ${m[1]} ${_monthNames[mo - 1]} '
              : m[0]!;
        })
        .replaceAll(RegExp(r'[،؟?!,:;"«»()]'), ' ')
        .trim();
    final words = original
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final norm = [for (final w in words) ArabicText.normalize(w)];
    final used = List<bool>.filled(words.length, false);
    final today = ReminderSchedule.dateOnly(now);

    int? numAt(int i) {
      if (i < 0 || i >= norm.length) return null;
      return int.tryParse(norm[i]) ?? _numberWords[norm[i]];
    }

    bool isWord(int i, Set<String> set) =>
        i >= 0 && i < norm.length && set.contains(norm[i]);

    void use(int i, [int count = 1]) {
      for (var k = i; k < i + count && k < used.length; k++) {
        used[k] = true;
      }
    }

    DateTime? date;
    int? minutes;
    ReminderRepeat? repeat;
    ReminderKind? kind;
    int? amount;

    DateTime nextWeekday(int wd, {bool allowToday = false}) {
      var d = today;
      if (!allowToday || d.weekday != wd) {
        d = DateTime(d.year, d.month, d.day + 1);
      }
      while (d.weekday != wd) {
        d = DateTime(d.year, d.month, d.day + 1);
      }
      return d;
    }

    // "اتنين وخميس": a reminder repeats on one day only, so the extra
    // "و<day>" is dropped instead of ending up in the title.
    void useAndDay(int k) {
      if (k < norm.length &&
          norm[k].startsWith('و') &&
          _weekdays.containsKey(norm[k].substring(1))) {
        use(k);
      }
    }

    for (var i = 0; i < norm.length; i++) {
      if (used[i]) continue;
      final w = norm[i];

      // Repeats: "كل يوم / اسبوع / شهر / سنه / <weekday>".
      if (w == 'كل' && i + 1 < norm.length) {
        final n = norm[i + 1];
        if (n == 'يوم') {
          // "كل يوم سبت" is weekly, "كل يوم" daily.
          final wdAfter = i + 2 < norm.length ? _weekdays[norm[i + 2]] : null;
          if (wdAfter != null) {
            repeat = ReminderRepeat.weekly;
            date = nextWeekday(wdAfter, allowToday: true);
            use(i, 3);
          } else {
            repeat = ReminderRepeat.daily;
            use(i, 2);
          }
          continue;
        }
        if (n == 'اسبوع') {
          repeat = ReminderRepeat.weekly;
          use(i, 2);
          continue;
        }
        if (n == 'شهر') {
          repeat = ReminderRepeat.monthly;
          use(i, 2);
          continue;
        }
        if (n == 'سنه') {
          repeat = ReminderRepeat.yearly;
          use(i, 2);
          continue;
        }
        final wd = _weekdays[n];
        if (wd != null) {
          repeat = ReminderRepeat.weekly;
          date = nextWeekday(wd, allowToday: true);
          use(i, 2);
          useAndDay(i + 2);
          continue;
        }
      }

      // Relative days.
      if (w == 'النهارده' || w == 'انهارده' || w == 'النهاردا') {
        date = today;
        use(i);
        continue;
      }
      final next = i + 1 < norm.length ? norm[i + 1] : '';
      final upcoming = next == 'الجاي' || next == 'الجايه';
      if (w == 'الاسبوع' && upcoming) {
        date = DateTime(today.year, today.month, today.day + 7);
        use(i, 2);
        continue;
      }
      if (w == 'الشهر' && upcoming) {
        date = DateTime(today.year, today.month + 1);
        use(i, 2);
        continue;
      }
      if ((w == 'اول' || w == 'اخر') && next == 'الشهر') {
        date = w == 'اول'
            ? (today.day == 1 ? today : DateTime(today.year, today.month + 1))
            : DateTime(today.year, today.month + 1, 0);
        use(i, 2);
        continue;
      }

      // "كمان ساعه" / "بعد ساعتين" / "بعد نص ساعه" / "بعد 10 دقايق".
      if ((w == 'كمان' || w == 'بعد') && i + 1 < norm.length) {
        Duration? delta;
        var len = 0;
        final c = numAt(i + 1);
        final u1 = norm[i + 1];
        final u2 = i + 2 < norm.length ? norm[i + 2] : '';
        const minuteWords = {'دقيقه', 'دقايق', 'دقائق', 'دقيقتين'};
        const hourWords = {'ساعه', 'ساعات'};
        if (u1 == 'ساعه') {
          delta = const Duration(hours: 1);
          len = 2;
        } else if (u1 == 'ساعتين') {
          delta = const Duration(hours: 2);
          len = 2;
        } else if (u1 == 'دقيقتين') {
          delta = const Duration(minutes: 2);
          len = 2;
        } else if ((u1 == 'نص' || u1 == 'ربع') && u2 == 'ساعه') {
          delta = Duration(minutes: u1 == 'نص' ? 30 : 15);
          len = 3;
        } else if (c != null && hourWords.contains(u2)) {
          delta = Duration(hours: c);
          len = 3;
        } else if (c != null && minuteWords.contains(u2)) {
          delta = Duration(minutes: c);
          len = 3;
        }
        if (delta != null) {
          final at = now.add(delta);
          date = ReminderSchedule.dateOnly(at);
          minutes = at.hour * 60 + at.minute;
          use(i, len);
          continue;
        }
      }

      if (w == 'بعد' && i + 1 < norm.length) {
        final n = norm[i + 1];
        if (n == 'بكره' || n == 'بكرا') {
          date = DateTime(today.year, today.month, today.day + 2);
          use(i, 2);
          continue;
        }
        // "بعد 3 ايام / اسبوع / شهر"
        final count = numAt(i + 1);
        final unitAt = count == null ? i + 1 : i + 2;
        final unit = unitAt < norm.length ? norm[unitAt] : '';
        final c = count ?? 1;
        DateTime? d;
        if (unit == 'يوم' || unit == 'ايام' || unit == 'يومين') {
          d = DateTime(
            today.year,
            today.month,
            today.day + (unit == 'يومين' ? 2 : c),
          );
        } else if (unit == 'اسبوع' || unit == 'اسابيع' || unit == 'اسبوعين') {
          d = DateTime(
            today.year,
            today.month,
            today.day + 7 * (unit == 'اسبوعين' ? 2 : c),
          );
        } else if (unit == 'شهر' || unit == 'شهور' || unit == 'شهرين') {
          d = DateTime(
            today.year,
            today.month + (unit == 'شهرين' ? 2 : c),
            today.day,
          );
        }
        if (d != null) {
          date = d;
          use(i, unitAt - i + 1);
          continue;
        }
      }
      if (w == 'بكره' || w == 'بكرا') {
        date = DateTime(today.year, today.month, today.day + 1);
        use(i);
        continue;
      }

      // Weekday names ("يوم الخميس", "الخميس الجاي").
      // "اتنين" is also the number two: a day only right after "يوم".
      final wd = _weekdays[w];
      final afterYom = i > 0 && norm[i - 1] == 'يوم';
      if (wd != null && (w != 'اتنين' || afterYom)) {
        date = nextWeekday(wd);
        use(i);
        if (afterYom) use(i - 1);
        if (upcoming) use(i + 1);
        useAndDay(upcoming ? i + 2 : i + 1);
        continue;
      }

      // Time: "الساعه 5 ونص / وربع / الا ربع" + part of day.
      if (w == 'الساعه' || w == 'ساعه') {
        final h = numAt(i + 1);
        if (h != null && h >= 0 && h <= 24) {
          var m = 0;
          var j = i + 2;
          if (j < norm.length) {
            if (norm[j] == 'ونص') {
              m = 30;
              j++;
            } else if (norm[j] == 'وربع') {
              m = 15;
              j++;
            } else if (norm[j] == 'وتلت') {
              m = 20;
              j++;
            } else if (norm[j] == 'الا' &&
                j + 1 < norm.length &&
                norm[j + 1] == 'ربع') {
              m = -15;
              j += 2;
            }
          }
          if (j < norm.length && norm[j].startsWith('@')) {
            m = int.tryParse(norm[j].substring(1)) ?? 0;
            j++;
          }
          String? part;
          if (j < norm.length && _parts.containsKey(norm[j])) {
            part = norm[j];
            j++;
          }
          minutes = _clock(h, m, part);
          use(i, j - i);
          continue;
        }
      }

      // "11 الصبح" / "تسعه بالليل" (an hour without "الساعه").
      final n = numAt(i);
      if (n != null && n >= 1 && n <= 12 && _parts.containsKey(next)) {
        minutes = _clock(n, 0, next);
        use(i, 2);
        continue;
      }

      // "يوم 10" / "10 نوفمبر" / "يوم 10 نوفمبر".
      if (n != null && int.tryParse(norm[i]) != null) {
        final monthNext = i + 1 < norm.length ? _months[norm[i + 1]] : null;
        if (monthNext != null && n >= 1 && n <= 31) {
          var d = DateTime(today.year, monthNext, n);
          if (d.isBefore(today)) d = DateTime(today.year + 1, monthNext, n);
          date = d;
          use(i, 2);
          if (i > 0 && norm[i - 1] == 'يوم') use(i - 1);
          continue;
        }
        if (i > 0 && norm[i - 1] == 'يوم' && n >= 1 && n <= 31) {
          var d = DateTime(today.year, today.month, n);
          if (d.isBefore(today)) d = DateTime(today.year, today.month + 1, n);
          date = d;
          use(i - 1, 2);
          continue;
        }
        // Money: "350 جنيه" or a bare number in a bill.
        if (i + 1 < norm.length && isWord(i + 1, _currency)) {
          amount = n * 100;
          use(i, 2);
          continue;
        }
      }
    }

    // "بكره الصبح": a part of day alone sets its usual time.
    if (minutes == null) {
      for (var i = 0; i < norm.length; i++) {
        final t = _parts[norm[i]];
        if (!used[i] && t != null) {
          minutes = t;
          use(i);
          break;
        }
      }
    }

    // A birthday comes back every year.
    final joined = norm.join(' ');
    if (repeat == null &&
        (joined.contains('عيد ميلاد') || joined.contains('عيد جواز'))) {
      repeat = ReminderRepeat.yearly;
    }

    // Bill words: kind, and a leftover bare number is the amount.
    for (var i = 0; i < norm.length; i++) {
      final w = ArabicText.stripArticle(norm[i]);
      if (_billWords.contains(norm[i]) || _billWords.contains(w)) {
        kind = ReminderKind.bill;
        break;
      }
    }
    if (amount != null) kind ??= ReminderKind.bill;
    if (kind == ReminderKind.bill && amount == null) {
      for (var i = 0; i < norm.length; i++) {
        final v = int.tryParse(norm[i]);
        if (!used[i] && v != null && v > 0) {
          amount = v * 100;
          use(i);
          break;
        }
      }
    }

    // Title: what's left, without the lead verb and filler words.
    var start = 0;
    var hadLead = false;
    while (start < norm.length &&
        (used[start] || _lead.contains(norm[start]))) {
      if (_lead.contains(norm[start])) hadLead = true;
      used[start] = true;
      start++;
    }
    final rest = <String>[];
    for (var i = 0; i < words.length; i++) {
      if (used[i]) continue;
      var w = words[i];
      if (rest.isEmpty) {
        if (_filler.contains(norm[i])) continue;
        // "فكرني بكشف" → "كشف"
        if (w.startsWith('ب') &&
            w.length > 3 &&
            ((i > 0 && _lead.contains(norm[i - 1])) ||
                (hadLead && norm[i].startsWith('بال')))) {
          w = w.substring(1);
        }
      }
      rest.add(w);
    }
    while (rest.isNotEmpty &&
        _filler.contains(ArabicText.normalize(rest.last))) {
      rest.removeLast();
    }
    final title = rest.join(' ').trim();

    return ReminderVoiceResult(
      title: title.isEmpty ? null : title,
      date: date,
      minutes: minutes,
      repeat: repeat ?? (date != null ? ReminderRepeat.once : null),
      kind: kind,
      amount: amount,
    );
  }
}
