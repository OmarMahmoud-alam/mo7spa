import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/stash/data/money_query_parser.dart';
import 'package:mo7spa/features/stash/data/stash_command_parser.dart';

void main() {
  const parser = MoneyQueryParser();
  // Wednesday 21 October 2026.
  final now = DateTime(2026, 10, 21, 14, 30);

  const names = MoneyNames(
    categories: [
      NamedRef('c-food', 'أكل وشرب'),
      NamedRef('c-trans', 'مواصلات'),
      NamedRef('c-bills', 'فواتير'),
    ],
    subCategories: [SubCategoryRef('s-coffee', 'قهوة', 'c-food')],
    accounts: [
      NamedRef('a-voda', 'فودافون كاش'),
      NamedRef('a-bank', 'البنك الأهلي'),
      NamedRef('a-cash', 'كاش'),
    ],
    people: [NamedRef('p-ahmed', 'أحمد'), NamedRef('p-mona', 'منى السيد')],
    gameyas: [NamedRef('g-1', 'جمعية العيلة')],
  );

  MoneyIntent? parse(String s) => parser.parse(s, names: names, now: now);

  T parseAs<T extends MoneyIntent>(String s) {
    final r = parse(s);
    expect(r, isA<T>(), reason: s);
    return r as T;
  }

  group('spending', () {
    test('phrasings', () {
      for (final s in [
        'صرفت كام',
        'صرفت كام الشهر ده؟',
        'صرفت قد ايه',
        'مصاريفي',
        'مصروفاتي الشهر ده',
        'مصاريفي كام',
        'بصرف كام في الشهر',
        'دفعت كام الشهر ده',
        'أنا صرفت كام',
      ]) {
        final r = parseAs<SpendingIntent>(s);
        expect(r.filter.isEmpty, isTrue, reason: s);
        expect(r.period.kind, PeriodKind.month, reason: s);
      }
    });

    test('category, sub category, account, person', () {
      var r = parseAs<SpendingIntent>('صرفت كام على الأكل');
      expect(r.filter.categoryId, 'c-food');
      expect(r.filter.subCategoryId, isNull);
      expect(
        parseAs<SpendingIntent>('صرفت كام على القهوة').filter.subCategoryId,
        's-coffee',
      );
      expect(
        parseAs<SpendingIntent>('صرفت كام على القهوة').filter.categoryId,
        'c-food',
      );
      r = parseAs<SpendingIntent>('صرفت كام من فودافون كاش');
      expect(r.filter.accountId, 'a-voda');
      expect(r.filter.categoryId, isNull);
      r = parseAs<SpendingIntent>('صرفت كام على المواصلات من فودافون كاش');
      expect(r.filter.categoryId, 'c-trans');
      expect(r.filter.accountId, 'a-voda');
      r = parseAs<SpendingIntent>('صرفت كام على الاكل امبارح');
      expect(r.filter.categoryId, 'c-food');
      expect(r.period.kind, PeriodKind.yesterday);
    });

    test('fuzzy names (typos, article, voice)', () {
      expect(
        parseAs<SpendingIntent>('صرفت كام على المواصلت').filter.categoryId,
        'c-trans',
      );
      expect(
        parseAs<SpendingIntent>('مصاريفي على فواتير').filter.categoryId,
        'c-bills',
      );
      expect(
        parseAs<SpendingIntent>('صرفت كام من فودافون').filter.accountId,
        'a-voda',
      );
      expect(
        parseAs<SpendingIntent>('صرفت كام من البنك الاهلى').filter.accountId,
        'a-bank',
      );
    });

    test('unknown category is reported, not ignored', () {
      final r = parseAs<SpendingIntent>('صرفت كام على الفسحة');
      expect(r.filter.categoryId, isNull);
      expect(r.filter.unmatched, 'الفسحه');
    });

    test('biggest expense', () {
      expect(parseAs<SpendingIntent>('اكبر مصروف الشهر ده').biggest, isTrue);
    });
  });

  group('top categories', () {
    test('phrasings', () {
      for (final s in [
        'أكتر حاجة بصرف عليها',
        'اكتر حاجة بصرف عليها الشهر اللي فات',
        'صرفت على ايه',
        'صرفت كام على ايه الشهر ده',
        'فلوسي بتروح على ايه',
        'اكتر بند صرفت عليه',
        'فين فلوسي راحت',
      ]) {
        parseAs<TopCategoriesIntent>(s);
      }
      expect(
        parseAs<TopCategoriesIntent>(
          'اكتر حاجة بصرف عليها الشهر اللي فات',
        ).period.kind,
        PeriodKind.lastMonth,
      );
    });
  });

  group('income and net', () {
    test('income', () {
      for (final s in [
        'دخلي كام',
        'دخلي كام الشهر ده',
        'قبضت كام',
        'قبضت كام الشهر اللي فات',
        'جالي كام',
        'جالي كام الأسبوع ده',
        'دخلت كام الشهر ده',
        'ايرادي كام',
      ]) {
        parseAs<IncomeIntent>(s);
      }
      expect(
        parseAs<IncomeIntent>('قبضت كام في فودافون كاش').filter.accountId,
        'a-voda',
      );
    });

    test('net', () {
      for (final s in [
        'وفرت كام',
        'وفرت كام الشهر ده',
        'الفرق بين دخلي ومصاريفي',
        'الفرق الشهر ده',
        'توفيري كام',
      ]) {
        parseAs<NetIntent>(s);
      }
    });
  });

  group('balance', () {
    test('total', () {
      for (final s in [
        'معايا كام',
        'معايا كام؟',
        'رصيدي',
        'رصيدي كام',
        'فلوسي كام',
        'عندي كام',
        'كام معايا',
        'معايا كام فلوس',
      ]) {
        final r = parseAs<BalanceIntent>(s);
        expect(r.accountId, isNull, reason: s);
      }
    });

    test('account', () {
      expect(
        parseAs<BalanceIntent>('رصيد فودافون كاش كام').accountId,
        'a-voda',
      );
      expect(parseAs<BalanceIntent>('في فودافون كاش كام').accountId, 'a-voda');
      expect(
        parseAs<BalanceIntent>('في البنك الاهلي كام؟').accountId,
        'a-bank',
      );
      expect(parseAs<BalanceIntent>('رصيد البنك').accountId, 'a-bank');
      expect(
        parseAs<BalanceIntent>('معايا كام في فودافون').accountId,
        'a-voda',
      );
    });
  });

  group('loans', () {
    test('who owes me', () {
      for (final s in [
        'مين مديون لي',
        'مين مديونلي',
        'مين مديون ليا',
        'مين عليه فلوس',
        'مين مديونين لي',
      ]) {
        expect(parseAs<LoansIntent>(s).focus, LoanFocus.owedToMe, reason: s);
      }
    });

    test('what I owe', () {
      for (final s in [
        'ديوني',
        'ديوني كام',
        'مين ليه عندي فلوس',
        'انا مديون كام',
        'أنا عليا كام',
      ]) {
        expect(parseAs<LoansIntent>(s).focus, LoanFocus.iOwe, reason: s);
      }
      expect(parseAs<LoansIntent>('السلف').focus, LoanFocus.both);
    });

    test('per person', () {
      var r = parseAs<PersonLoansIntent>('أحمد عليه كام');
      expect(r.personId, 'p-ahmed');
      expect(r.focus, LoanFocus.owedToMe);
      r = parseAs<PersonLoansIntent>('أنا عليا كام لأحمد');
      expect(r.personId, 'p-ahmed');
      expect(r.focus, LoanFocus.iOwe);
      r = parseAs<PersonLoansIntent>('منى عليها كام');
      expect(r.personId, 'p-mona');
      r = parseAs<PersonLoansIntent>('ليا عند احمد كام');
      expect(r.personId, 'p-ahmed');
      expect(r.focus, LoanFocus.owedToMe);
      r = parseAs<PersonLoansIntent>('سلفت احمد كام');
      expect(r.personId, 'p-ahmed');
    });
  });

  group('gameya', () {
    test('remaining and paid', () {
      var r = parseAs<GameyaIntent>('الجمعية فاضل فيها كام');
      expect(r.asksRemaining, isTrue);
      expect(r.asksPaid, isFalse);
      r = parseAs<GameyaIntent>('دفعت كام في الجمعية');
      expect(r.asksPaid, isTrue);
      expect(r.asksRemaining, isFalse);
      r = parseAs<GameyaIntent>('الجمعية فيها كام؟');
      expect(r.asksPaid && r.asksRemaining, isTrue);
      r = parseAs<GameyaIntent>('فاضل كام في جمعية العيلة');
      expect(r.gameyaId, 'g-1');
    });
  });

  group('periods', () {
    MoneyPeriod period(String s) => parseAs<SpendingIntent>(s).period;

    test('relative', () {
      var p = period('صرفت كام النهارده');
      expect(p.kind, PeriodKind.today);
      expect(p.start, DateTime(2026, 10, 21));
      p = period('صرفت كام امبارح');
      expect(p.kind, PeriodKind.yesterday);
      expect(p.start, DateTime(2026, 10, 20));
      expect(p.end.day, 20);
      // Weeks start on Saturday (like the analysis screen): Sat 17 Oct.
      p = period('صرفت كام الأسبوع ده');
      expect(p.kind, PeriodKind.week);
      expect(p.start, DateTime(2026, 10, 17));
      p = period('صرفت كام الأسبوع اللي فات');
      expect(p.kind, PeriodKind.lastWeek);
      expect(p.start, DateTime(2026, 10, 10));
      expect(p.end.day, 16);
      p = period('صرفت كام الشهر اللي فات');
      expect(p.kind, PeriodKind.lastMonth);
      expect(p.start, DateTime(2026, 9));
      expect(p.end.day, 30);
      p = period('صرفت كام السنة دي');
      expect(p.kind, PeriodKind.year);
      expect(p.start, DateTime(2026));
      p = period('صرفت كام السنة اللي فاتت');
      expect(p.kind, PeriodKind.lastYear);
      expect(p.start, DateTime(2025));
    });

    test('month names and numbers', () {
      var p = period('صرفت كام في مارس');
      expect(p.kind, PeriodKind.namedMonth);
      expect(p.start, DateTime(2026, 3));
      expect(p.end.day, 31);
      // A month later than this one is last year's.
      p = period('صرفت كام في ديسمبر');
      expect(p.start, DateTime(2025, 12));
      p = period('مصاريف شهر 3');
      expect(p.start, DateTime(2026, 3));
      p = period('مصاريف شهر ٢');
      expect(p.start, DateTime(2026, 2));
      expect(p.end.day, 28);
      p = period('صرفت كام في فبراير 2024');
      expect(p.start, DateTime(2024, 2));
      expect(p.end.day, 29);
      // Egyptian spellings.
      expect(period('صرفت كام في يونيه').start, DateTime(2026, 6));
      expect(period('صرفت كام في أغسطس').start, DateTime(2026, 8));
      // The current month is just "this month".
      expect(period('صرفت كام في اكتوبر').kind, PeriodKind.month);
    });

    test('last N days', () {
      var p = period('صرفت كام آخر 7 أيام');
      expect(p.kind, PeriodKind.lastDays);
      expect(p.start, DateTime(2026, 10, 15));
      p = period('صرفت كام اخر ١٠ ايام');
      expect(p.start, DateTime(2026, 10, 12));
      expect(period('صرفت كام آخر يومين').start, DateTime(2026, 10, 20));
      expect(period('صرفت كام آخر تلات ايام').start, DateTime(2026, 10, 19));
      expect(period('صرفت كام آخر اسبوع').start, DateTime(2026, 10, 15));
    });

    test('previous period for comparisons', () {
      final (s, e, _) = MoneyPeriod.month(now).previous;
      expect(s, DateTime(2026, 9));
      expect(e.day, 21);
      final (ls, le, _) = MoneyPeriod.lastMonth(now).previous;
      expect(ls, DateTime(2026, 8));
      expect(le.day, 31);
    });
  });

  group('routing: stash commands are never stolen', () {
    const stash = StashCommandParser();

    test('money parser declines stash commands', () {
      for (final s in [
        'حطيت الفلوس في الدرج',
        'خزنت الفلوس في الدولاب',
        'حطيت ٥٠٠ جنيه في الدرج',
        'خزنت كام جنيه في المحفظة',
        'فين الفلوس',
        'فين فلوس الجمعية',
        'فين كارت البنك الأهلي',
        'فين رصيد الكارت',
        'ايه اللي في الدولاب',
        'ايه اللي في الدرج',
        'كل حاجاتي',
        'خدت الفلوس من الدرج',
        'خدت الكارت',
        'شلت كارت فودافون كاش في الشنطة',
        'التابلت حطيته في الدرج',
        'سبت دفتر الجمعية ف العربية',
        'الفلوس في الدرج؟',
        'بدور على دفتر المصاريف',
        'حاجاتي',
        'فين فودافون كاش',
      ]) {
        expect(parse(s), isNull, reason: s);
      }
    });

    test('and the stash parser still understands them', () {
      expect(stash.parse('حطيت الفلوس في الدرج'), isA<StoreIntent>());
      expect(stash.parse('فين الفلوس'), isA<FindIntent>());
      expect(stash.parse('ايه اللي في الدولاب'), isA<ListLocationIntent>());
      expect(stash.parse('كل حاجاتي'), isA<ListAllIntent>());
      expect(stash.parse('خدت الكارت'), isA<RemoveIntent>());
    });

    test('statements and non-money text are not money questions', () {
      for (final s in [
        '',
        'ازيك',
        'صرفت ٥٠٠ جنيه على الأكل', // a statement, not a question
        'سلفت احمد ٥٠٠',
        'التابلت في الدولاب',
        'مفاتيح العربية',
      ]) {
        expect(parse(s), isNull, reason: s);
      }
    });

    test('money questions do reach the money parser', () {
      for (final s in [
        'صرفت كام الشهر ده؟',
        'مين مديون لي؟',
        'معايا كام؟',
        'رصيد فودافون كاش كام',
        'الجمعية فاضل فيها كام',
      ]) {
        expect(parse(s), isNotNull, reason: s);
      }
    });
  });

  group('review phrasings', () {
    test(
      '"خدت" with a category and "كام" is spending, not a stash removal',
      () {
        final r = parseAs<SpendingIntent>('المواصلات خدت مني كام');
        expect(r.filter.categoryId, 'c-trans');
        expect(parse('خدت الفلوس'), isNull);
        expect(parse('خدت الشاحن'), isNull);
      },
    );
    test('salary arriving is income', () {
      parseAs<IncomeIntent>('المرتب نزل كام');
    });
    test('"<account> فيه كام" is that account\'s balance', () {
      expect(parseAs<BalanceIntent>('فودافون كاش فيه كام').accountId, 'a-voda');
    });
  });
}
