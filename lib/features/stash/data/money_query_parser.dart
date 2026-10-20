import 'package:mo7spa/core/utils/arabic_text.dart';

/// Names the user already has, so the parser can resolve "على الأكل" or
/// "رصيد فودافون كاش" to real records. Matching is fuzzy (see [ArabicText]).
class MoneyNames {
  final List<NamedRef> categories;
  final List<SubCategoryRef> subCategories;
  final List<NamedRef> accounts;
  final List<NamedRef> people;
  final List<NamedRef> gameyas;

  const MoneyNames({
    this.categories = const [],
    this.subCategories = const [],
    this.accounts = const [],
    this.people = const [],
    this.gameyas = const [],
  });
}

class NamedRef {
  final String id;
  final String name;
  const NamedRef(this.id, this.name);
}

class SubCategoryRef extends NamedRef {
  final String categoryId;
  const SubCategoryRef(super.id, super.name, this.categoryId);
}

enum PeriodKind {
  today,
  yesterday,
  week,
  lastWeek,
  month,
  lastMonth,
  year,
  lastYear,
  namedMonth,
  lastDays,
}

/// An inclusive date range plus the wording to use in replies.
class MoneyPeriod {
  final PeriodKind kind;
  final DateTime start;
  final DateTime end;

  /// Reads after a verb: "صرفت 500 [الشهر ده]".
  final String label;

  const MoneyPeriod(this.kind, this.start, this.end, this.label);

  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);
  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Weeks start on Saturday, like the analysis screen.
  static DateTime weekStart(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday + 1) % 7);

  static const monthNames = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static MoneyPeriod today(DateTime now) =>
      MoneyPeriod(PeriodKind.today, startOfDay(now), endOfDay(now), 'النهارده');

  static MoneyPeriod yesterday(DateTime now) {
    final y = DateTime(now.year, now.month, now.day - 1);
    return MoneyPeriod(PeriodKind.yesterday, y, endOfDay(y), 'امبارح');
  }

  static MoneyPeriod week(DateTime now) =>
      MoneyPeriod(PeriodKind.week, weekStart(now), endOfDay(now), 'الأسبوع ده');

  static MoneyPeriod lastWeek(DateTime now) {
    final s = weekStart(now);
    final start = DateTime(s.year, s.month, s.day - 7);
    final end = DateTime(s.year, s.month, s.day - 1);
    return MoneyPeriod(
      PeriodKind.lastWeek,
      start,
      endOfDay(end),
      'الأسبوع اللي فات',
    );
  }

  static MoneyPeriod month(DateTime now) => MoneyPeriod(
    PeriodKind.month,
    DateTime(now.year, now.month),
    endOfDay(now),
    'الشهر ده',
  );

  static MoneyPeriod lastMonth(DateTime now) {
    final start = DateTime(now.year, now.month - 1);
    return MoneyPeriod(
      PeriodKind.lastMonth,
      start,
      endOfDay(DateTime(now.year, now.month, 0)),
      'الشهر اللي فات',
    );
  }

  static MoneyPeriod year(DateTime now) => MoneyPeriod(
    PeriodKind.year,
    DateTime(now.year),
    endOfDay(now),
    'السنة دي',
  );

  static MoneyPeriod lastYear(DateTime now) => MoneyPeriod(
    PeriodKind.lastYear,
    DateTime(now.year - 1),
    endOfDay(DateTime(now.year - 1, 12, 31)),
    'السنة اللي فاتت',
  );

  /// A month by number. The current month (without an explicit year) is the
  /// running "الشهر ده".
  static MoneyPeriod named(int month, int year, DateTime now) {
    if (month == now.month && year == now.year) return MoneyPeriod.month(now);
    final suffix = year == now.year ? '' : ' $year';
    return MoneyPeriod(
      PeriodKind.namedMonth,
      DateTime(year, month),
      endOfDay(DateTime(year, month + 1, 0)),
      'في ${monthNames[month - 1]}$suffix',
    );
  }

  static MoneyPeriod lastDays(int days, DateTime now) {
    final start = DateTime(now.year, now.month, now.day - (days - 1));
    final label = days == 1
        ? 'آخر يوم'
        : days == 2
        ? 'آخر يومين'
        : days <= 10
        ? 'آخر $days أيام'
        : 'آخر $days يوم';
    return MoneyPeriod(PeriodKind.lastDays, start, endOfDay(now), label);
  }

  int get _lengthInDays =>
      DateTime.utc(
        end.year,
        end.month,
        end.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;

  /// The period to compare against, with how to call it.
  (DateTime start, DateTime end, String label) get previous {
    switch (kind) {
      case PeriodKind.month:
        final daysInPrev = DateTime(start.year, start.month, 0).day;
        final day = end.day < daysInPrev ? end.day : daysInPrev;
        return (
          DateTime(start.year, start.month - 1),
          endOfDay(DateTime(start.year, start.month - 1, day)),
          'نفس الفترة من الشهر اللي فات',
        );
      case PeriodKind.lastMonth:
      case PeriodKind.namedMonth:
        return (
          DateTime(start.year, start.month - 1),
          endOfDay(DateTime(start.year, start.month, 0)),
          'الشهر اللي قبله',
        );
      case PeriodKind.year:
        return (
          DateTime(start.year - 1),
          endOfDay(DateTime(start.year - 1, end.month, end.day)),
          'نفس الفترة من السنة اللي فاتت',
        );
      case PeriodKind.lastYear:
        return (
          DateTime(start.year - 1),
          endOfDay(DateTime(start.year - 1, 12, 31)),
          'السنة اللي قبلها',
        );
      case PeriodKind.today:
      case PeriodKind.yesterday:
      case PeriodKind.week:
      case PeriodKind.lastWeek:
      case PeriodKind.lastDays:
        final n = _lengthInDays;
        final label = switch (kind) {
          PeriodKind.today => 'امبارح',
          PeriodKind.yesterday => 'اليوم اللي قبله',
          PeriodKind.week => 'نفس الفترة من الأسبوع اللي فات',
          PeriodKind.lastWeek => 'الأسبوع اللي قبله',
          _ => 'الفترة اللي قبلها',
        };
        return (
          DateTime(start.year, start.month, start.day - n),
          endOfDay(DateTime(end.year, end.month, end.day - n)),
          label,
        );
    }
  }
}

/// Filters a spending/income question can carry.
class MoneyFilter {
  final String? categoryId;
  final String? subCategoryId;
  final String? categoryName;
  final String? accountId;
  final String? accountName;
  final String? personId;
  final String? personName;

  /// "على X" where X matched nothing — the answer says so instead of
  /// silently returning the unfiltered total.
  final String? unmatched;

  const MoneyFilter({
    this.categoryId,
    this.subCategoryId,
    this.categoryName,
    this.accountId,
    this.accountName,
    this.personId,
    this.personName,
    this.unmatched,
  });

  bool get isEmpty =>
      categoryId == null &&
      accountId == null &&
      personId == null &&
      unmatched == null;
}

sealed class MoneyIntent {
  const MoneyIntent();
}

/// "صرفت كام الشهر ده" / "صرفت كام على الأكل".
class SpendingIntent extends MoneyIntent {
  final MoneyPeriod period;
  final MoneyFilter filter;

  /// "أكبر مصروف" — list the biggest single expenses.
  final bool biggest;
  const SpendingIntent(
    this.period, {
    this.filter = const MoneyFilter(),
    this.biggest = false,
  });
}

/// "أكتر حاجة بصرف عليها".
class TopCategoriesIntent extends MoneyIntent {
  final MoneyPeriod period;
  const TopCategoriesIntent(this.period);
}

/// "دخلي كام" / "قبضت كام".
class IncomeIntent extends MoneyIntent {
  final MoneyPeriod period;
  final MoneyFilter filter;
  const IncomeIntent(this.period, {this.filter = const MoneyFilter()});
}

/// "وفرت كام" / "الفرق".
class NetIntent extends MoneyIntent {
  final MoneyPeriod period;
  const NetIntent(this.period);
}

/// "معايا كام" (all accounts) / "رصيد فودافون كاش".
class BalanceIntent extends MoneyIntent {
  final String? accountId;
  final String? accountName;
  const BalanceIntent({this.accountId, this.accountName});
}

enum LoanFocus { owedToMe, iOwe, both }

/// "مين مديون لي" / "ديوني".
class LoansIntent extends MoneyIntent {
  final LoanFocus focus;
  const LoansIntent(this.focus);
}

/// "أحمد عليه كام" / "أنا عليا كام لأحمد".
class PersonLoansIntent extends MoneyIntent {
  final String personId;
  final String personName;
  final LoanFocus focus;
  const PersonLoansIntent(this.personId, this.personName, this.focus);
}

/// "الجمعية فاضل فيها كام" / "دفعت كام في الجمعية".
class GameyaIntent extends MoneyIntent {
  final String? gameyaId;
  final String? gameyaName;
  final bool asksPaid;
  final bool asksRemaining;
  const GameyaIntent({
    this.gameyaId,
    this.gameyaName,
    this.asksPaid = true,
    this.asksRemaining = true,
  });
}

/// "فاضلي كام في ميزانية الأكل" / "الميزانية ماشية ازاي" / "ميزانيتي".
/// [categoryId] null means all budgets.
class BudgetIntent extends MoneyIntent {
  final String? categoryId;
  final String? categoryName;
  const BudgetIntent({this.categoryId, this.categoryName});
}

enum _Kind { category, subCategory, account, person, gameya }

class _Match {
  final _Kind kind;
  final NamedRef ref;
  final int score;
  final int from;
  final int to; // inclusive

  const _Match(this.kind, this.ref, this.score, this.from, this.to);

  bool get isCategoryFamily =>
      kind == _Kind.category || kind == _Kind.subCategory;
  int get length => to - from + 1;
}

/// Rule-based, offline parser for questions about the user's money.
///
/// Returns null when the text is not a money question, so the caller can fall
/// back to [StashCommandParser]. Routing rule: stash commands (store/remove
/// verbs, "فين …", "كل حاجاتي") are never claimed; otherwise a message is a
/// money question only when it contains a money keyword *and* is shaped like a
/// question (كام / قد ايه / ايه / ؟) or uses a noun form (مصاريفي, رصيدي,
/// ديوني…).
class MoneyQueryParser {
  const MoneyQueryParser();

  // ---- stash guard (normalized, exact words) -------------------------------

  static const _stashVerbs = {
    'خزنت', 'خزنته', 'خزنتها', 'مخزن', 'مخزنه', 'مخزنها', 'مخزنين', //
    'حطيت', 'حطيته', 'حطيتها', 'حاطط', 'حاططه', 'حاططها', 'حط', //
    'شلت', 'شلته', 'شلتها', 'شايل', 'شايله', 'شايلها', 'شيلت', //
    'ركنت', 'ركنته', 'ركنتها', 'مركن', 'مركنه', //
    'وديت', 'وديته', 'وديتها', 'سبت', 'سبته', 'سبتها', 'سايب', 'سايبه', //
    'خبيت', 'خبيته', 'خبيتها', 'مخبي', 'مخبيه', 'رصيت', 'علقت', //
    'خزن', 'افتكر', 'فكرني', //
    'خدت', 'اخدت', 'خدته', 'خدتها', 'اخدته', 'اخدتها', 'استخدمت', //
    'امسح', 'احذف', 'شيل', 'مسحت', 'ضاع', 'ضاعت', 'رميت', 'اديت',
  };

  static const _findWords = {
    'فين', 'مكان', 'لاقي', 'الاقي', 'القي', //
    'بدور', 'دور', 'ادور', 'بادور', 'دورلي',
  };

  /// "فلوسي راحت فين" is a money question even though it has "فين".
  static const _goesWords = {
    'راحت',
    'بتروح',
    'تروح',
    'راح',
    'اتصرفت',
    'بتتصرف',
    'بتخلص',
  };

  // ---- keywords -----------------------------------------------------------

  static final _spendStem = RegExp(
    r'^(?:(?:[بهايتنو]|ات)?(?:صرف|انفق|دفع)|صارف|(?:ال)?مصروف|(?:ال)?مصاريف)',
  );
  static final _spendNoun = RegExp(r'^(?:ال)?(?:مصروف|مصاريف)');
  static final _incomeStem = RegExp(r'^[به]?(?:قبض|كسب|ربح|استلم)');
  static const _incomeWords = {
    'جالي', 'جاني', 'جاتلي', 'جالنا', 'جاتنا', 'دخلي', 'دخلك', 'دخل', //
    'دخلنا', 'ايرادي', 'ايرادات', 'ايراد', 'مرتبي', 'مرتب', 'مقبوض', //
    'دخلت', 'ايراداتي', 'المرتب', 'مرتبات', 'المرتبات', 'مرتبك',
  };
  static const _takeVerbs = {'خدت', 'اخدت', 'خدتلي', 'كلفت', 'كلفتني'};
  static const _incomeNouns = {
    'دخلي',
    'دخلك',
    'دخل',
    'ايرادي',
    'ايرادات',
    'ايراد',
    'مرتبي',
    'مرتب',
  };
  static final _netStem = RegExp(
    r'^[به]?وفر|^[به]?حوش|^محوش|فرق$|^فارق|^(?:ال)?صافي|^كسبان|^خسران',
  );
  static const _netNouns = {
    'الفرق',
    'فرق',
    'الفارق',
    'فارق',
    'الصافي',
    'صافي',
    'توفير',
    'التوفير',
    'توفيري',
    'كسبان',
    'خسران',
  };
  static const _balanceStrong = {
    'رصيد',
    'رصيدي',
    'رصيدك',
    'الرصيد',
    'ارصدتي',
    'رصيدنا',
    'ارصده',
  };
  static const _balanceWeak = {
    'معايا', 'معاي', 'معانا', 'معاك', 'فلوسي', 'فلوسنا', 'حسابي', //
    'حساباتي', 'محفظتي',
  };
  static const _loanWords = {
    'مديون', 'مديونين', 'مديونه', 'مديونلي', 'سلف', 'سلفه', 'سلفت', //
    'سلفتي', 'سلفي', 'استلفت', 'اسلف', 'ديون', 'ديوني', 'دين', 'قرض', //
    'قروض', 'مدين', 'استلفوا', 'سلفوا', 'سالف', 'سالفه', 'مستلف', //
    'السلف',
  };
  static const _moreWords = {'اكتر', 'اكبر', 'اعلي', 'اغلي'};
  static const _thingWords = {
    'حاجه', 'حاجات', 'بند', 'بنود', 'فئه', 'فئات', 'تصنيف', 'تصنيفات', //
    'مجال', 'نوع', 'انواع', 'كاتيجوري',
  };
  static const _categoryWords = {
    'بند', 'بنود', 'فئه', 'فئات', 'تصنيف', 'تصنيفات', 'مجال', 'نوع', //
    'انواع', 'كاتيجوري',
  };
  static const _remainingWords = {
    'امتي',
    'هتخلص',
    'تخلص',
    'خلصت',
    'فاضل',
    'فاضله',
    'فضل',
    'باقي',
    'متبقي',
    'متبقيه',
    'لسه',
    'فاضلي',
  };
  static const _paidWords = {
    'مدفوع',
    'سددت',
    'دفعنا',
    'دفعت',
    'دفعتهم',
    'ادفع',
  };

  static final _budgetStem = RegExp(r'^(?:ال)?(?:ميزاني|بودجت|بدجت)');

  /// Words that are never a name to look up.
  static const _stop = {
    'انا', 'انت', 'انتي', 'يا', 'ده', 'دي', 'دا', 'دول', 'دلوقتي', 'بقي', //
    'كده', 'يعني', 'لو', 'سمحت', 'ممكن', 'قولي', 'وريني', 'عايز', 'عاوز', //
    'عايزه', 'عاوزه', 'اعرف', 'عرفني', 'قد', 'اد', 'ايه', 'اي', 'ايش', //
    'كام', 'كم', 'بكام', 'كل', 'كله', 'كلها', 'مجموع', 'اجمالي', 'حوالي', //
    'تقريبا', 'فين', 'في', 'ف', 'من', 'علي', 'ع', 'عن', 'الي', 'اللي', 'لي', //
    'ليا', 'لينا', 'لك', 'لها', 'له', 'ليه', 'ليهم', 'مع', 'ب', 'و', 'مين', //
    'فات', 'فاتت', 'الماضي', 'ماضي', 'هو', 'هي', 'هم', 'حاجه', 'حاجات', //
    'اكتر', 'اكبر', 'اعلي', 'اقل', 'عندي', 'معايا', 'معاي', 'معانا', 'عند', //
    'عنده', 'عندها', 'عندهم', 'بتاعي', 'بتاعتي', 'حسابي', 'حساب', //
    'حساباتي', 'فلوس', 'فلوسي', 'فلوسنا', 'الفلوس', 'جنيه', 'جنيهات', 'ج', //
    'مبلغ', 'المبلغ', 'بالظبط', 'بالضبط', 'فعلا', 'هل', 'طيب', 'لسه', //
    'فاضل', 'باقي', 'عليه', 'عليها', 'عليهم', 'عليا', 'عليك', 'عليكي', //
    'حالا', 'كان', 'كانت', 'ايام', 'يوم', 'اخر', 'شهر', 'الشهر', 'اسبوع', //
    'الاسبوع', 'سنه', 'السنه', 'العام', 'عام', 'الحالي', 'ال',
  };

  static const _lastMarkers = {
    'فات', 'فاتت', 'فايت', 'الفايت', 'الماضي', 'ماضي', 'الماضيه', 'عدي', //
    'عدت', 'السابق', 'الفائت', 'فاتو', 'فاتوا', 'اللي فاتو',
  };

  static const _months = {
    'يناير': 1, 'ينابر': 1, 'فبراير': 2, 'فبرابر': 2, 'مارس': 3, //
    'ابريل': 4, 'مايو': 5, 'ماي': 5, 'يونيو': 6, 'يونيه': 6, //
    'يوليو': 7, 'يوليه': 7, 'اغسطس': 8, 'سبتمبر': 9, 'اكتوبر': 10, //
    'نوفمبر': 11, 'ديسمبر': 12,
  };

  static const _numberWords = {
    'واحد': 1, 'اتنين': 2, 'اثنين': 2, 'تلات': 3, 'ثلاث': 3, 'تلاته': 3, //
    'ثلاثه': 3, 'اربع': 4, 'اربعه': 4, 'خمس': 5, 'خمسه': 5, 'ست': 6, //
    'سته': 6, 'سبع': 7, 'سبعه': 7, 'تمان': 8, 'تمانيه': 8, 'ثمان': 8, //
    'ثمانيه': 8, 'تسع': 9, 'تسعه': 9, 'عشر': 10, 'عشره': 10,
  };

  // ---- entry point --------------------------------------------------------

  MoneyIntent? parse(
    String input, {
    MoneyNames names = const MoneyNames(),
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final raw = ArabicText.westernDigits(input)
        // "كااام" → "كام": stretched letters are common when typing.
        .replaceAllMapped(RegExp(r'(.)\1{2,}'), (m) => m[1]!)
        .replaceAll(RegExp(r'[،؟?!.,:;"«»()\[\]]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (raw.isEmpty) return null;
    final n = raw.map(ArabicText.normalize).toList();

    // Stash commands always win, except "المواصلات خدت مني كام": a known
    // category plus "how much" is a money question, and as a stash command
    // it would remove an item.
    final (period, consumed) = _period(n, today);
    final takesMoney =
        n.any(_takeVerbs.contains) &&
        _hasHowMuch(n) &&
        _filterFor(n, consumed, names, forSpending: true).categoryId != null;
    if (n.contains('حاجاتي')) return null;
    if (n.any(_stashVerbs.contains) && !takesMoney) return null;
    // "وصلت لحد فين في ميزانية اللبس" is a budget question, not a search.
    if (n.any(_findWords.contains) &&
        !n.any(_goesWords.contains) &&
        !n.any(_budgetStem.hasMatch)) {
      return null;
    }

    final hasHow = _hasHowMuch(n);
    final what = _hasWhat(n);
    final qmark = input.contains('؟') || input.contains('?');
    final isAsk = hasHow || what || qmark || n.contains('مين');

    bool has(Set<String> s) => n.any(s.contains);
    final spend = n.any(_spendStem.hasMatch) || takesMoney;
    final spendNoun = n.any(_spendNoun.hasMatch);
    final income = n.any(_incomeStem.hasMatch) || has(_incomeWords);
    final incomeNoun = has(_incomeNouns);
    final netWord = n.any(_netStem.hasMatch) || has(_netNouns);
    final netNoun = has(_netNouns);
    final loanWord = n.any(
      (t) => _loanWords.contains(ArabicText.stripArticle(t)),
    );

    MoneyPeriod orMonth() => period ?? MoneyPeriod.month(today);

    // 0. Budgets: "ميزانية الأكل" is never read as a spending question.
    if (n.any(_budgetStem.hasMatch)) {
      final m = _best(
        _matches(n, consumed, names, {_Kind.category, _Kind.subCategory}),
        {_Kind.category, _Kind.subCategory},
      );
      final id = m == null
          ? null
          : m.kind == _Kind.subCategory
          ? (m.ref as SubCategoryRef).categoryId
          : m.ref.id;
      final name = id == null
          ? null
          : names.categories.where((c) => c.id == id).firstOrNull?.name ??
                m!.ref.name;
      return BudgetIntent(categoryId: id, categoryName: name);
    }

    // 1. Gameya.
    if (n.any((t) => ArabicText.stripArticle(t).startsWith('جمعي')) &&
        (isAsk || has(_remainingWords) || spend || n.length <= 3)) {
      final m = _best(_matches(n, consumed, names, {_Kind.gameya}), {
        _Kind.gameya,
      });
      final remaining = has(_remainingWords);
      final paid = has(_paidWords) || spend;
      return GameyaIntent(
        gameyaId: m?.ref.id,
        gameyaName: m?.ref.name,
        asksRemaining: remaining || !paid,
        asksPaid: paid || !remaining,
      );
    }

    // 2. Loans.
    final loans = _loans(n, names, consumed, isAsk, loanWord, spend);
    if (loans != null) return loans;

    // 3. Top categories.
    final more = has(_moreWords);
    final thing = has(_thingWords);
    final goes =
        n.any(_goesWords.contains) &&
        n.any((t) {
          final w = ArabicText.stripArticle(t);
          return w.startsWith('فلوس') || w == 'مرتبي';
        });
    // "اكبر مصروف" / "اغلى حاجة" = the single biggest expense, while
    // "اكتر حاجة" / "اكبر تصنيف" = the top categories.
    final biggestOne =
        (n.contains('اكبر') || n.contains('اغلي')) && !has(_categoryWords);
    if (goes ||
        (spend && more && (thing || what) && !biggestOne) ||
        (spend &&
            what &&
            !biggestOne &&
            _filterFor(n, consumed, names).isEmpty)) {
      return TopCategoriesIntent(orMonth());
    }

    // 4. Balance.
    final strongBalance = has(_balanceStrong);
    final weakBalance = has(_balanceWeak);
    final prepAccount =
        hasHow &&
        (n.contains('في') ||
            n.contains('فيه') ||
            n.contains('فيها') ||
            n.contains('عندي'));
    if (strongBalance ||
        (!spend &&
            !income &&
            !netWord &&
            (weakBalance || prepAccount) &&
            hasHow)) {
      final acc = _best(_matches(n, consumed, names, {_Kind.account}), {
        _Kind.account,
      });
      if (acc != null || strongBalance || weakBalance || n.contains('عندي')) {
        return BalanceIntent(
          accountId: acc?.ref.id,
          accountName: acc?.ref.name,
        );
      }
    }

    // 5. Net.
    if (netWord && (isAsk || netNoun)) return NetIntent(orMonth());

    // 6. Income.
    if (income && (isAsk || incomeNoun)) {
      if (!(n.contains('دخلت') && !hasHow && !incomeNoun)) {
        return IncomeIntent(orMonth(), filter: _filterFor(n, consumed, names));
      }
    }

    // 7. Spending.
    if (spend && (isAsk || spendNoun || biggestOne)) {
      final biggest = biggestOne || (more && !thing);
      return SpendingIntent(
        orMonth(),
        filter: _filterFor(n, consumed, names, forSpending: true),
        biggest: biggest,
      );
    }

    return null;
  }

  // ---- loans --------------------------------------------------------------

  MoneyIntent? _loans(
    List<String> n,
    MoneyNames names,
    Set<int> consumed,
    bool isAsk,
    bool loanWord,
    bool spend,
  ) {
    final iOweWords =
        n.contains('عليا') ||
        n.contains('ديوني') ||
        n.contains('استلفت') ||
        (n.contains('انا') && (n.contains('مديون') || n.contains('مدين'))) ||
        n.contains('لمين') ||
        n.contains('لحد');
    bool followedBy(Set<String> a, Set<String> b, {int within = 2}) {
      for (var i = 0; i < n.length; i++) {
        if (!a.contains(n[i])) continue;
        for (var j = i + 1; j < n.length && j <= i + within; j++) {
          if (b.contains(n[j])) return true;
        }
      }
      return false;
    }

    // "مين ليه عندي فلوس" = who is owed by me.
    final owedByMe =
        n.contains('مين') && followedBy({'ليه', 'له', 'ليهم', 'لها'}, {'عندي'});
    // "ليا عند أحمد" / "مين عليه فلوس".
    final owedToMeWords =
        followedBy({'ليا', 'لي'}, {'عند', 'عنده', 'عندهم'}) ||
        (n.contains('مين') &&
            (n.contains('عليه') || n.contains('عليهم') || n.contains('عليها')));
    // "ماما ليها عندي كام" = I owe that person.
    final owedByPerson = followedBy(
      {'ليه', 'له', 'ليها', 'لها', 'ليهم'},
      {'عندي'},
    );
    final pronounOnPerson = n.any(
      {'عليه', 'عليها', 'عليهم', 'عنده', 'عندها', 'عندهم'}.contains,
    );

    final person = _best(_matches(n, consumed, names, {_Kind.person}), {
      _Kind.person,
    });
    final trigger =
        (loanWord &&
            !spend &&
            (isAsk ||
                n.any(
                  (t) => const {
                    'ديوني',
                    'ديون',
                    'سلفي',
                    'سلف',
                    'قروض',
                  }.contains(ArabicText.stripArticle(t)),
                ))) ||
        owedByMe ||
        owedToMeWords ||
        (owedByPerson && isAsk) ||
        (n.contains('عليا') && isAsk);
    if (person != null && (trigger || (pronounOnPerson && isAsk))) {
      final focus = iOweWords || owedByMe || owedByPerson
          ? LoanFocus.iOwe
          : (pronounOnPerson || owedToMeWords || n.contains('مديون'))
          ? LoanFocus.owedToMe
          : LoanFocus.both;
      return PersonLoansIntent(person.ref.id, person.ref.name, focus);
    }
    if (!trigger) return null;
    if (owedByMe) return const LoansIntent(LoanFocus.iOwe);
    if (iOweWords) return const LoansIntent(LoanFocus.iOwe);
    // "مين سالف مني" / "السلف اللي ليا".
    final mine = n.contains('مني') || n.contains('ليا') || n.contains('بتاعتي');
    if (owedToMeWords ||
        (loanWord && mine) ||
        n.contains('مديونلي') ||
        n.contains('مديونين') ||
        n.contains('مديون') && n.contains('مين')) {
      return const LoansIntent(LoanFocus.owedToMe);
    }
    if (n.contains('مديون') || n.contains('مديونه')) {
      return const LoansIntent(LoanFocus.owedToMe);
    }
    return const LoansIntent(LoanFocus.both);
  }

  // ---- filters ------------------------------------------------------------

  MoneyFilter _filterFor(
    List<String> n,
    Set<int> consumed,
    MoneyNames names, {
    bool forSpending = false,
  }) {
    final kinds = {
      _Kind.category,
      _Kind.subCategory,
      _Kind.account,
      _Kind.person,
    };
    final all = _matches(n, consumed, names, kinds);
    final first = _best(all, kinds);
    _Match? second;
    if (first != null) {
      second = _best(
        all
            .where(
              (m) =>
                  (m.isCategoryFamily != first.isCategoryFamily ||
                      (!m.isCategoryFamily && m.kind != first.kind)) &&
                  (m.to < first.from || m.from > first.to),
            )
            .toList(),
        kinds,
      );
    }

    String? catId, subId, catName, accId, accName, perId, perName;
    final used = <int>{};
    for (final m in [first, second]) {
      if (m == null) continue;
      for (var i = m.from; i <= m.to; i++) {
        used.add(i);
      }
      switch (m.kind) {
        case _Kind.category:
          catId = m.ref.id;
          catName = m.ref.name;
        case _Kind.subCategory:
          subId = m.ref.id;
          catId = (m.ref as SubCategoryRef).categoryId;
          catName = m.ref.name;
        case _Kind.account:
          accId = m.ref.id;
          accName = m.ref.name;
        case _Kind.person:
          perId = m.ref.id;
          perName = m.ref.name;
        case _Kind.gameya:
          break;
      }
    }

    // "على X" with X unknown.
    String? unmatched;
    for (var i = 0; i < n.length - 1; i++) {
      if ((n[i] == 'علي' || n[i] == 'ع') &&
          _isFree(n, i + 1, consumed) &&
          !used.contains(i + 1)) {
        final words = <String>[];
        for (
          var j = i + 1;
          j < n.length && _isFree(n, j, consumed) && !used.contains(j);
          j++
        ) {
          words.add(n[j]);
        }
        if (words.isNotEmpty) unmatched = words.join(' ');
        break;
      }
    }

    return MoneyFilter(
      categoryId: catId,
      subCategoryId: subId,
      categoryName: catName,
      accountId: accId,
      accountName: accName,
      personId: perId,
      personName: perName,
      unmatched: unmatched,
    );
  }

  // ---- fuzzy name matching ------------------------------------------------

  bool _isNoise(String t) =>
      _stop.contains(t) ||
      RegExp(r'^\d+$').hasMatch(t) ||
      _spendStem.hasMatch(t) ||
      _incomeStem.hasMatch(t) ||
      _incomeWords.contains(t) ||
      _netStem.hasMatch(t) ||
      _balanceStrong.contains(t) ||
      _loanWords.contains(t) ||
      _budgetStem.hasMatch(t) ||
      _months.containsKey(t) ||
      ArabicText.stripArticle(t).startsWith('جمعي');

  bool _isFree(List<String> n, int i, Set<int> consumed) =>
      !consumed.contains(i) && !_isNoise(n[i]) && !_isFromMe(n, i);

  /// "سالف مني" / "خد مني": "مني" means "from me", not a person named منى.
  static bool _isFromMe(List<String> n, int i) {
    if (n[i] != 'مني' || i == 0) return false;
    final prev = ArabicText.stripArticle(n[i - 1]);
    return _loanWords.contains(prev) ||
        prev.startsWith('خد') ||
        prev.startsWith('اخد') ||
        prev.startsWith('استلف') ||
        prev.startsWith('سحب');
  }

  List<_Match> _matches(
    List<String> n,
    Set<int> consumed,
    MoneyNames names,
    Set<_Kind> kinds,
  ) {
    final refs = <(_Kind, NamedRef, String)>[
      if (kinds.contains(_Kind.category))
        for (final r in names.categories)
          (_Kind.category, r, ArabicText.key(r.name)),
      if (kinds.contains(_Kind.subCategory))
        for (final r in names.subCategories)
          (_Kind.subCategory, r, ArabicText.key(r.name)),
      if (kinds.contains(_Kind.account))
        for (final r in names.accounts)
          (_Kind.account, r, ArabicText.key(r.name)),
      if (kinds.contains(_Kind.person))
        for (final r in names.people) (_Kind.person, r, ArabicText.key(r.name)),
      if (kinds.contains(_Kind.gameya))
        for (final r in names.gameyas)
          (_Kind.gameya, r, ArabicText.key(r.name)),
    ];
    if (refs.isEmpty) return const [];

    final out = <_Match>[];
    for (var i = 0; i < n.length; i++) {
      if (!_isFree(n, i, consumed)) continue;
      for (var j = i; j < n.length && j < i + 4; j++) {
        if (!_isFree(n, j, consumed)) break;
        final words = n.sublist(i, j + 1);
        final variants = <String>{ArabicText.key(words.join(' '))};
        final first = words.first;
        if (first.length > 3 && 'لبوفك'.contains(first[0])) {
          variants.add(
            ArabicText.key([first.substring(1), ...words.skip(1)].join(' ')),
          );
        }
        final prefixed = variants.length > 1;
        final cue = i > 0 ? n[i - 1] : '';
        for (final (kind, ref, key) in refs) {
          var best = 0;
          for (final v in variants) {
            final s = _score(v, key);
            if (s > best) best = s;
          }
          if (best < 55) continue;
          var bonus = 0;
          if (cue == 'من' && kind == _Kind.account) bonus = 6;
          if ((cue == 'علي' || cue == 'ع') &&
              (kind == _Kind.category || kind == _Kind.subCategory)) {
            bonus = 6;
          }
          if ((cue == 'مع' || (prefixed && first.startsWith('ل'))) &&
              kind == _Kind.person) {
            bonus = 6;
          }
          if (kind == _Kind.subCategory) bonus += 1;
          out.add(_Match(kind, ref, best + bonus, i, j));
        }
      }
    }
    return out;
  }

  _Match? _best(List<_Match> all, Set<_Kind> kinds) {
    _Match? best;
    for (final m in all) {
      if (!kinds.contains(m.kind)) continue;
      if (best == null ||
          m.score > best.score ||
          (m.score == best.score && m.length > best.length)) {
        best = m;
      }
    }
    return best;
  }

  static int _score(String q, String name) {
    if (q.isEmpty || name.isEmpty) return 0;
    if (q == name) return 100;
    if (q.length < 3 || name.length < 3) return 0;
    if (name.startsWith(q) || q.startsWith(name)) return 85;
    if (name.contains(q) || q.contains(name)) return 75;
    final qw = q.split(' ').toSet();
    final nw = name.split(' ').toSet();
    if (qw.intersection(nw).any((w) => w.length >= 3)) return 65;
    for (final a in qw) {
      for (final b in nw) {
        if (a.length < 4 || b.length < 4) continue;
        final d = ArabicText.distance(a, b);
        if (d <= (a.length / 4).ceil()) return 60 - d;
      }
    }
    return 0;
  }

  // ---- small helpers ------------------------------------------------------

  bool _hasHowMuch(List<String> n) {
    if (n.any({'كام', 'كم', 'بكام', 'قدايه'}.contains)) return true;
    for (var i = 0; i < n.length - 1; i++) {
      if ((n[i] == 'قد' || n[i] == 'اد') &&
          (n[i + 1] == 'ايه' || n[i + 1] == 'اي')) {
        return true;
      }
    }
    return false;
  }

  bool _hasWhat(List<String> n) {
    for (var i = 0; i < n.length; i++) {
      if (n[i] == 'ايه' || n[i] == 'اي' || n[i] == 'ايش') {
        if (i > 0 && (n[i - 1] == 'قد' || n[i - 1] == 'اد')) continue;
        return true;
      }
    }
    return false;
  }

  int? _number(String t) {
    final v = int.tryParse(t);
    return v ?? _numberWords[t];
  }

  // ---- periods ------------------------------------------------------------

  (MoneyPeriod?, Set<int>) _period(List<String> n, DateTime now) {
    bool lastAfter(int i) {
      for (var j = i + 1; j < n.length && j <= i + 3; j++) {
        if (_lastMarkers.contains(n[j])) return true;
      }
      return false;
    }

    // "آخر 7 أيام" / "آخر يومين" / "آخر شهر".
    for (var i = 0; i < n.length - 1; i++) {
      if (n[i] != 'اخر' && n[i] != 'اخره') continue;
      final t = n[i + 1];
      const single = {
        'يوم': 1, 'يومين': 2, 'اسبوع': 7, 'اسبوعين': 14, 'شهر': 30, //
        'شهرين': 60, 'سنه': 365,
      };
      if (single.containsKey(t)) {
        return (MoneyPeriod.lastDays(single[t]!, now), {i, i + 1});
      }
      final count = _number(t);
      if (count != null && count > 0 && i + 2 < n.length) {
        final unit = n[i + 2];
        final mult = switch (unit) {
          'ايام' || 'يوم' => 1,
          'اسابيع' || 'اسبوع' => 7,
          'شهور' || 'اشهر' || 'شهر' => 30,
          _ => 0,
        };
        if (mult > 0) {
          return (MoneyPeriod.lastDays(count * mult, now), {i, i + 1, i + 2});
        }
      }
    }

    // "3 شهور اللي فاتو" / "اسبوعين اللي فاتوا".
    for (var i = 0; i < n.length; i++) {
      final count = _number(n[i]);
      final unitAt = count != null ? i + 1 : i;
      if (unitAt >= n.length || !lastAfter(unitAt)) continue;
      final days = switch (n[unitAt]) {
        'ايام' || 'يوم' when count != null => count,
        'اسابيع' || 'اسبوع' when count != null => count * 7,
        'شهور' || 'اشهر' when count != null => count * 30,
        'يومين' => 2,
        'اسبوعين' => 14,
        'شهرين' => 60,
        _ => 0,
      };
      if (days > 0) {
        return (MoneyPeriod.lastDays(days, now), {i, unitAt});
      }
    }

    for (var i = 0; i < n.length; i++) {
      final t = n[i];
      if (t == 'امبارح' || t == 'امس' || t == 'البارح') {
        return (MoneyPeriod.yesterday(now), {i});
      }
      if (t == 'النهارده' ||
          t == 'انهارده' ||
          t == 'اليوم' ||
          t == 'النهاردا') {
        return (MoneyPeriod.today(now), {i});
      }
      if (t == 'الاسبوع' || t == 'اسبوع') {
        return (
          lastAfter(i) ? MoneyPeriod.lastWeek(now) : MoneyPeriod.week(now),
          {i},
        );
      }
      if (t == 'السنه' || t == 'العام') {
        return (
          lastAfter(i) ? MoneyPeriod.lastYear(now) : MoneyPeriod.year(now),
          {i},
        );
      }
      // "شهر 3" / "شهر مارس".
      if (t == 'شهر' && i + 1 < n.length) {
        final m = _months[n[i + 1]] ?? int.tryParse(n[i + 1]);
        if (m != null && m >= 1 && m <= 12) {
          return _named(m, n, i + 1, {i, i + 1}, now);
        }
      }
      if (_months.containsKey(t)) {
        return _named(_months[t]!, n, i, {i}, now);
      }
      if (t == 'الشهر') {
        return (
          lastAfter(i) ? MoneyPeriod.lastMonth(now) : MoneyPeriod.month(now),
          // "من اول الشهر" is this month too; don't read "اول" as a name.
          {i, if (i > 0 && n[i - 1] == 'اول') i - 1},
        );
      }
    }
    return (null, <int>{});
  }

  (MoneyPeriod, Set<int>) _named(
    int month,
    List<String> n,
    int at,
    Set<int> used,
    DateTime now,
  ) {
    var year = month > now.month ? now.year - 1 : now.year;
    final next = at + 1;
    if (next < n.length) {
      final y = int.tryParse(n[next]);
      if (y != null && y >= 2000 && y <= 2100) {
        year = y;
        used = {...used, next};
      }
    }
    return (MoneyPeriod.named(month, year, now), used);
  }
}
