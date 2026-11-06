// Spoken Egyptian-Arabic reminders → form fields.
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_voice_parser.dart';

// Sunday 25 October 2026, 10:00.
final now = DateTime(2026, 10, 25, 10);

ReminderVoiceResult p(String text) => ReminderVoiceParser.parse(text, now);

void main() {
  test('title, weekday and afternoon time', () {
    final r = p('فكرني بكشف الدكتور يوم الخميس الساعة 5');
    expect(r.title, 'كشف الدكتور');
    expect(r.date, DateTime(2026, 10, 29));
    expect(r.minutes, 17 * 60);
    expect(r.repeat, ReminderRepeat.once);
    expect(r.kind, isNull);
  });

  test('tomorrow morning with half an hour', () {
    final r = p('ذكرني اتصل بماما بكرة الساعة 9 ونص الصبح');
    expect(r.title, 'اتصل بماما');
    expect(r.date, DateTime(2026, 10, 26));
    expect(r.minutes, 9 * 60 + 30);
  });

  test('after tomorrow and evening', () {
    final r = p('عايز اروح الجيم بعد بكرة الساعة 8 بالليل');
    expect(r.title, 'اروح الجيم');
    expect(r.date, DateTime(2026, 10, 27));
    expect(r.minutes, 20 * 60);
  });

  test('a bill with an amount repeating monthly on a day', () {
    final r = p('فاتورة الكهربا 350 جنيه كل شهر يوم 10');
    expect(r.kind, ReminderKind.bill);
    expect(r.amount, 35000);
    expect(r.repeat, ReminderRepeat.monthly);
    expect(r.date, DateTime(2026, 11, 10));
    expect(r.title, 'فاتورة الكهربا');
  });

  test('a date with a month name, Arabic digits', () {
    final r = p('تجديد البطاقة ٣ نوفمبر');
    expect(r.date, DateTime(2026, 11, 3));
    expect(r.title, 'تجديد البطاقة');
  });

  test('a past month day rolls to next year', () {
    expect(p('عيد جواز 5 مارس').date, DateTime(2027, 3, 5));
  });

  test('after N days / a week', () {
    expect(p('ارجع الكتاب بعد 3 ايام').date, DateTime(2026, 10, 28));
    expect(p('ارجع الكتاب بعد اسبوع').date, DateTime(2026, 11, 1));
  });

  test('every weekday is weekly from the next one', () {
    final r = p('درس العربي كل اتنين الساعة 6');
    expect(r.repeat, ReminderRepeat.weekly);
    expect(r.date, DateTime(2026, 10, 26));
    expect(r.minutes, 18 * 60);
    expect(r.title, 'درس العربي');
  });

  test('"اتنين" alone is a number, not Monday', () {
    final r = p('اشتري اتنين لبن');
    expect(r.date, isNull);
    expect(r.title, 'اشتري اتنين لبن');
  });

  test('quarter to', () {
    expect(p('الاجتماع الساعة 4 الا ربع').minutes, 15 * 60 + 45);
  });

  test('nothing understood keeps the whole text as the title', () {
    final r = p('الغسيل');
    expect(r.title, 'الغسيل');
    expect(r.date, isNull);
    expect(r.minutes, isNull);
    expect(r.repeat, isNull);
  });

  // How people actually say it. Each row: phrase, title, date (month, day),
  // time (h, m), repeat, kind, amount in pounds. null = not understood.
  final cases =
      <
        (
          String,
          String?,
          (int, int)?,
          (int, int)?,
          ReminderRepeat?,
          ReminderKind?,
          int?,
        )
      >[
        (
          'رايح للدكتور يوم الاتنين الجاي',
          'رايح للدكتور',
          (10, 26),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'رايح للدكتور الاتنين الجاي الساعة 7 بالليل',
          'رايح للدكتور',
          (10, 26),
          (19, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'رايح للدكتور يوم التلات الساعة 8 ونص بالليل',
          'رايح للدكتور',
          (10, 27),
          (20, 30),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'عندي ميعاد مع الدكتور يوم الخميس الساعه ٤ العصر',
          'عندي ميعاد مع الدكتور',
          (10, 29),
          (16, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        ('فكرني اشتري عيش', 'اشتري عيش', null, null, null, null, null),
        (
          'فكرني اكلم احمد بكره',
          'اكلم احمد',
          (10, 26),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني اكلم احمد بكرة الصبح',
          'اكلم احمد',
          (10, 26),
          (9, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني بالدوا كل يوم الساعة 10 بالليل',
          'الدوا',
          null,
          (22, 0),
          ReminderRepeat.daily,
          null,
          null,
        ),
        (
          'ادفع الايجار يوم 1 كل شهر',
          'ادفع الايجار',
          (11, 1),
          null,
          ReminderRepeat.monthly,
          ReminderKind.bill,
          null,
        ),
        (
          'ادفع النت 250 جنيه يوم 5',
          'ادفع النت',
          (11, 5),
          null,
          ReminderRepeat.once,
          ReminderKind.bill,
          250,
        ),
        (
          'اشتراك نتفليكس 150 جنيه كل شهر يوم 20',
          'اشتراك نتفليكس',
          (11, 20),
          null,
          ReminderRepeat.monthly,
          ReminderKind.bill,
          150,
        ),
        (
          'ادفع قسط العربية 3000 يوم 15',
          'ادفع قسط العربية',
          (11, 15),
          null,
          ReminderRepeat.once,
          ReminderKind.bill,
          3000,
        ),
        (
          'اخر الشهر ادفع الكريدت 2000 جنيه',
          'ادفع الكريدت',
          (10, 31),
          null,
          ReminderRepeat.once,
          ReminderKind.bill,
          2000,
        ),
        (
          'ادفع المية يوم 3/11',
          'ادفع المية',
          (11, 3),
          null,
          ReminderRepeat.once,
          ReminderKind.bill,
          null,
        ),
        (
          'عيد ميلاد ماما 12 ديسمبر',
          'عيد ميلاد ماما',
          (12, 12),
          null,
          ReminderRepeat.yearly,
          null,
          null,
        ),
        (
          'ميعاد الجيم السبت الساعة 6 الصبح',
          'ميعاد الجيم',
          (10, 31),
          (6, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'السفر الخميس الجاي الساعة 6 الصبح',
          'السفر',
          (10, 29),
          (6, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'اروح البنك بعد يومين',
          'اروح البنك',
          (10, 27),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'اجدد الرخصة الشهر الجاي',
          'اجدد الرخصة',
          (11, 1),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'اجدد الرخصة بعد شهر',
          'اجدد الرخصة',
          (11, 25),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'اغير زيت العربية اول الشهر',
          'اغير زيت العربية',
          (11, 1),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني الاسبوع الجاي ابعت الورق',
          'ابعت الورق',
          (11, 1),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'مقابلة شغل الأربع الجاية الساعة 11',
          'مقابلة شغل',
          (10, 28),
          (11, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'مقابلة شغل يوم الاربعاء 11 الصبح',
          'مقابلة شغل',
          (10, 28),
          (11, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فرح محمد يوم الجمعه الجايه الساعه ٨ بليل',
          'فرح محمد',
          (10, 30),
          (20, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'اتغدى مع العيلة الجمعة الضهر',
          'اتغدى مع العيلة',
          (10, 30),
          (13, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني الساعة 3 اخد الدوا',
          'اخد الدوا',
          null,
          (15, 0),
          null,
          null,
          null,
        ),
        ('فكرني الساعه تسعه الصبح', null, null, (9, 0), null, null, null),
        (
          'فكرني الساعة 2 الضهر بالاجتماع',
          'الاجتماع',
          null,
          (14, 0),
          null,
          null,
          null,
        ),
        (
          'ميعاد الدكتور 5:30',
          'ميعاد الدكتور',
          null,
          (17, 30),
          null,
          null,
          null,
        ),
        (
          'النهارده الساعة 9 بالليل اتفرج على الماتش',
          'اتفرج على الماتش',
          (10, 25),
          (21, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني كمان ساعة اطفي الفرن',
          'اطفي الفرن',
          (10, 25),
          (11, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني بعد ساعتين اتصل بخالد',
          'اتصل بخالد',
          (10, 25),
          (12, 0),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني بعد نص ساعة اقفل الغاز',
          'اقفل الغاز',
          (10, 25),
          (10, 30),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فكرني بعد 10 دقايق',
          null,
          (10, 25),
          (10, 10),
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'كل جمعة اروح لجدتي',
          'اروح لجدتي',
          (10, 30),
          null,
          ReminderRepeat.weekly,
          null,
          null,
        ),
        (
          'كل يوم سبت درس انجليزي الساعة 5',
          'درس انجليزي',
          (10, 31),
          (17, 0),
          ReminderRepeat.weekly,
          null,
          null,
        ),
        (
          'كل اتنين وخميس صيام',
          'صيام',
          (10, 26),
          null,
          ReminderRepeat.weekly,
          null,
          null,
        ),
        (
          'يوم 30 اكتوبر خطوبة صاحبي',
          'خطوبة صاحبي',
          (10, 30),
          null,
          ReminderRepeat.once,
          null,
          null,
        ),
        (
          'فاتورة الكهربا',
          'فاتورة الكهربا',
          null,
          null,
          null,
          ReminderKind.bill,
          null,
        ),
      ];

  for (final (text, title, date, time, repeat, kind, amount) in cases) {
    test(text, () {
      final r = p(text);
      expect(r.title, title, reason: 'title');
      expect(
        r.date,
        date == null ? isNull : DateTime(2026, date.$1, date.$2),
        reason: 'date',
      );
      expect(
        r.minutes,
        time == null ? isNull : time.$1 * 60 + time.$2,
        reason: 'time',
      );
      expect(r.repeat, repeat, reason: 'repeat');
      expect(r.kind, kind, reason: 'kind');
      expect(
        r.amount,
        amount == null ? isNull : amount * 100,
        reason: 'amount',
      );
    });
  }
}
