import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';
import 'package:mo7spa/features/stash/data/money_query_parser.dart';

/// Where "افتح التفاصيل" should lead.
enum MoneyDestination { analysis, accounts, loans, people, gameya, budgets }

class MoneyLine {
  final String label;
  final String value;
  const MoneyLine(this.label, this.value);

  @override
  String toString() => '$label — $value';
}

class MoneyAnswer {
  final String text;
  final List<MoneyLine> lines;
  final MoneyDestination? destination;
  const MoneyAnswer(this.text, {this.lines = const [], this.destination});
}

/// Answers [MoneyIntent]s from the app's own data, reusing
/// [AnalysisCalculator], [AccountingService] and `loan_math` so the numbers
/// match the dashboard, analysis and loans screens.
class MoneyAnswerer {
  final TransactionRepository _transactions;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final PersonRepository _people;
  final GameyaRepository _gameyas;
  final AccountingService _accounting;
  final AnalysisCalculator _calc;
  final BudgetRepository? _budgets;
  final DateTime Function() _clock;

  MoneyAnswerer({
    required TransactionRepository transactions,
    required AccountRepository accounts,
    required CategoryRepository categories,
    required PersonRepository people,
    required GameyaRepository gameyas,
    required AccountingService accounting,
    AnalysisCalculator calculator = const AnalysisCalculator(),
    BudgetRepository? budgets,
    DateTime Function()? clock,
  }) : _budgets = budgets,
       _clock = clock ?? DateTime.now,
       _transactions = transactions,
       _accounts = accounts,
       _categories = categories,
       _people = people,
       _gameyas = gameyas,
       _accounting = accounting,
       _calc = calculator;

  /// The user's real names, for [MoneyQueryParser].
  MoneyNames names() {
    final cats = _categories.getAll();
    return MoneyNames(
      categories: [for (final c in cats) NamedRef(c.id, c.name)],
      subCategories: [
        for (final c in cats)
          for (final s in c.subCategories) SubCategoryRef(s.id, s.name, c.id),
      ],
      accounts: [for (final a in _accounts.getAll()) NamedRef(a.id, a.name)],
      people: [for (final p in _people.getAll()) NamedRef(p.id, p.name)],
      gameyas: [for (final g in _gameyas.getAll()) NamedRef(g.id, g.name)],
    );
  }

  /// Cents → "1,200 ج.م" (decimals only when there are some).
  static String money(int cents) {
    final abs = cents.abs();
    final v = abs / 100;
    final text = abs % 100 == 0 ? MoneyFormat.whole(v) : MoneyFormat.decimal(v);
    return '${cents < 0 ? '-' : ''}$text ج.م';
  }

  MoneyAnswer answer(MoneyIntent intent) {
    switch (intent) {
      case SpendingIntent():
        return _spending(intent);
      case TopCategoriesIntent():
        return _topCategories(intent);
      case IncomeIntent():
        return _income(intent);
      case NetIntent():
        return _net(intent);
      case BalanceIntent():
        return _balance(intent);
      case LoansIntent():
        return _loans(intent);
      case PersonLoansIntent():
        return _personLoans(intent);
      case GameyaIntent():
        return _gameya(intent);
      case BudgetIntent():
        return _budget(intent);
    }
  }

  // ---- spending / income --------------------------------------------------

  List<TransactionModel> _inRange(DateTime start, DateTime end, MoneyFilter f) {
    var list = _calc.applyFilters(
      _transactions.getAll(),
      startDate: start,
      endDate: end,
      categoryId: f.categoryId,
      accountId: f.accountId,
    );
    if (f.subCategoryId != null) {
      list = list.where((t) => t.subCategoryId == f.subCategoryId).toList();
    }
    if (f.personId != null) {
      list = list.where((t) => t.personId == f.personId).toList();
    }
    return list;
  }

  int _expenseTotal(List<TransactionModel> txs, String? accountId) => txs
      .where((t) => _calc.isExpenseType(t.type))
      .fold(0, (s, t) => s + _calc.expenseOf(t, accountId: accountId));

  int _incomeTotal(List<TransactionModel> txs, String? accountId) => txs
      .where((t) => _calc.isIncomeType(t.type))
      .fold(0, (s, t) => s + _calc.incomeOf(t, accountId: accountId));

  String _targetPhrase(MoneyFilter f) {
    final parts = <String>[
      if (f.categoryName != null) 'على ${f.categoryName}',
      if (f.accountName != null) 'من ${f.accountName}',
      if (f.personName != null) 'مع ${f.personName}',
    ];
    return parts.isEmpty ? '' : ' ${parts.join(' ')}';
  }

  String _compare(int current, int previous, String prevLabel, String what) {
    if (previous == 0) {
      return current == 0 ? '' : '\nمفيش $what في $prevLabel للمقارنة.';
    }
    final pct = ((current - previous) / previous * 100).round();
    if (pct == 0) return '\nنفس $prevLabel تقريبًا (${money(previous)}).';
    final dir = pct > 0 ? 'أكتر' : 'أقل';
    return '\n$dir بـ ${pct.abs()}% من $prevLabel (${money(previous)}).';
  }

  String _expenseLabel(TransactionModel t, Map<String, String> catNames) {
    final note = t.note?.trim();
    final base = (note != null && note.isNotEmpty)
        ? note
        : (catNames[t.categoryId] ?? 'بدون تصنيف');
    return '$base (${t.date.day}/${t.date.month})';
  }

  MoneyAnswer _spending(SpendingIntent q) {
    final f = q.filter;
    final p = q.period;
    if (f.unmatched != null) return _spendingByNote(f.unmatched!, p);
    final txs = _inRange(p.start, p.end, f);
    final expenses = txs.where((t) => _calc.isExpenseType(t.type)).toList();
    final target = _targetPhrase(f);
    if (expenses.isEmpty) {
      return MoneyAnswer(
        'مفيش مصاريف متسجلة$target ${p.label}',
        destination: MoneyDestination.analysis,
      );
    }
    final total = _expenseTotal(expenses, f.accountId);
    final prev = p.previous;
    final prevTotal = _expenseTotal(_inRange(prev.$1, prev.$2, f), f.accountId);

    final cats = _categories.getAll();
    final catNames = {for (final c in cats) c.id: c.name};
    final lines = <MoneyLine>[];
    if (q.biggest || f.categoryId != null || f.personId != null) {
      final sorted = [...expenses]
        ..sort(
          (a, b) => _calc
              .expenseOf(b, accountId: f.accountId)
              .compareTo(_calc.expenseOf(a, accountId: f.accountId)),
        );
      for (final t in sorted.take(3)) {
        lines.add(
          MoneyLine(
            _expenseLabel(t, catNames),
            money(_calc.expenseOf(t, accountId: f.accountId)),
          ),
        );
      }
    } else {
      for (final c
          in _calc
              .categoryBreakdown(expenses, cats, accountId: f.accountId)
              .take(3)) {
        lines.add(
          MoneyLine(
            '${c.name} — ${c.percentage.round()}%',
            money(c.totalAmount),
          ),
        );
      }
    }

    final count = expenses.length;
    final head = q.biggest ? 'مصاريفك' : 'صرفت';
    final text = q.biggest
        ? 'إجمالي مصاريفك$target ${p.label}: ${money(total)} ($count ${count == 1 ? 'عملية' : 'عمليات'})'
        : '$head ${money(total)}$target ${p.label} ($count ${count == 1 ? 'عملية' : 'عمليات'})';
    return MoneyAnswer(
      text + _compare(total, prevTotal, prev.$3, 'مصاريف'),
      lines: lines,
      destination: MoneyDestination.analysis,
    );
  }

  /// "صرفت كام على الدكتور" with no such category: look in the notes.
  MoneyAnswer _spendingByNote(String word, MoneyPeriod p) {
    final key = ArabicText.stripArticle(ArabicText.key(word));
    final hits = _inRange(p.start, p.end, const MoneyFilter())
        .where((t) => _calc.isExpenseType(t.type))
        .where((t) {
          final note = ArabicText.key(t.note ?? '');
          return key.isNotEmpty && note.contains(key);
        })
        .toList();
    if (hits.isEmpty) {
      return MoneyAnswer(
        'مش لاقي تصنيف ولا مصروف اسمه "$word" ${p.label} 🤔\n'
        'جرّب اسم تصنيف من اللي عندك.',
      );
    }
    hits.sort((a, b) => _calc.expenseOf(b).compareTo(_calc.expenseOf(a)));
    final total = hits.fold<int>(0, (s, t) => s + _calc.expenseOf(t));
    final catNames = {for (final c in _categories.getAll()) c.id: c.name};
    return MoneyAnswer(
      'صرفت ${money(total)} على "$word" ${p.label} '
      '(${hits.length} ${hits.length == 1 ? 'عملية' : 'عمليات'} من الملاحظات)',
      lines: [
        for (final t in hits.take(3))
          MoneyLine(_expenseLabel(t, catNames), money(_calc.expenseOf(t))),
      ],
      destination: MoneyDestination.analysis,
    );
  }

  MoneyAnswer _topCategories(TopCategoriesIntent q) {
    final p = q.period;
    final txs = _calc.applyFilters(
      _transactions.getAll(),
      startDate: p.start,
      endDate: p.end,
    );
    final breakdown = _calc.categoryBreakdown(txs, _categories.getAll());
    if (breakdown.isEmpty) {
      return MoneyAnswer(
        'مفيش مصاريف متسجلة ${p.label}',
        destination: MoneyDestination.analysis,
      );
    }
    final top = breakdown.first;
    return MoneyAnswer(
      'أكتر حاجة صرفت عليها ${p.label}: ${top.name} — ${money(top.totalAmount)} (${top.percentage.round()}% من مصاريفك)',
      lines: [
        for (final c in breakdown.take(5))
          MoneyLine(
            '${c.name} — ${c.percentage.round()}%',
            money(c.totalAmount),
          ),
      ],
      destination: MoneyDestination.analysis,
    );
  }

  MoneyAnswer _income(IncomeIntent q) {
    final f = q.filter;
    if (f.unmatched != null) {
      return MoneyAnswer('مش لاقي تصنيف اسمه "${f.unmatched}" 🤔');
    }
    final p = q.period;
    final incomes = _inRange(
      p.start,
      p.end,
      f,
    ).where((t) => _calc.isIncomeType(t.type)).toList();
    final target = f.accountName != null ? ' في ${f.accountName}' : '';
    if (incomes.isEmpty) {
      return MoneyAnswer(
        'مفيش دخل متسجل$target ${p.label}',
        destination: MoneyDestination.analysis,
      );
    }
    final total = _incomeTotal(incomes, f.accountId);
    final prev = p.previous;
    final prevTotal = _incomeTotal(_inRange(prev.$1, prev.$2, f), f.accountId);
    final catNames = {for (final c in _categories.getAll()) c.id: c.name};
    final sorted = [...incomes]
      ..sort(
        (a, b) => _calc
            .incomeOf(b, accountId: f.accountId)
            .compareTo(_calc.incomeOf(a, accountId: f.accountId)),
      );
    return MoneyAnswer(
      'دخلك$target ${p.label}: ${money(total)} (${incomes.length} ${incomes.length == 1 ? 'عملية' : 'عمليات'})'
      '${_compare(total, prevTotal, prev.$3, 'دخل')}',
      lines: [
        for (final t in sorted.take(3))
          MoneyLine(
            _expenseLabel(t, catNames),
            money(_calc.incomeOf(t, accountId: f.accountId)),
          ),
      ],
      destination: MoneyDestination.analysis,
    );
  }

  MoneyAnswer _net(NetIntent q) {
    final p = q.period;
    final txs = _calc.applyFilters(
      _transactions.getAll(),
      startDate: p.start,
      endDate: p.end,
    );
    final (income, expense) = _calc.totals(txs);
    if (income == 0 && expense == 0) {
      return MoneyAnswer(
        'مفيش حركة متسجلة ${p.label}',
        destination: MoneyDestination.analysis,
      );
    }
    final net = income - expense;
    final text = net >= 0
        ? 'وفرت ${money(net)} ${p.label} 👍'
        : 'صرفت أكتر من دخلك بـ ${money(-net)} ${p.label}';
    return MoneyAnswer(
      text,
      lines: [
        MoneyLine('الدخل', money(income)),
        MoneyLine('المصاريف', money(expense)),
        MoneyLine('الفرق', money(net)),
      ],
      destination: MoneyDestination.analysis,
    );
  }

  // ---- balance ------------------------------------------------------------

  MoneyAnswer _balance(BalanceIntent q) {
    final accounts = _accounts.getAll();
    if (accounts.isEmpty) {
      return const MoneyAnswer('لسه مضفتش أي حساب.');
    }
    if (q.accountId != null) {
      final a = accounts.where((a) => a.id == q.accountId).firstOrNull;
      if (a != null) {
        return MoneyAnswer(
          'رصيد ${a.name}: ${money(_accounting.getAccountBalance(a.id))}',
          destination: MoneyDestination.accounts,
        );
      }
    }
    final rows = _calc.accountBalances(accounts, _accounting.getAccountBalance);
    final total = rows.fold<int>(0, (s, r) => s + r.balance);
    return MoneyAnswer(
      'معاك ${money(total)} في ${accounts.length == 1 ? 'حساب واحد' : 'كل حساباتك'}',
      lines: [
        if (rows.length > 1)
          for (final r in rows.take(8)) MoneyLine(r.name, money(r.balance)),
      ],
      destination: MoneyDestination.accounts,
    );
  }

  // ---- loans --------------------------------------------------------------

  /// Open loan totals per person (or per loan title when unlinked).
  Map<String, ({String name, int owedToMe, int iOwe})> _openLoans() {
    final all = _transactions.getAll();
    final names = {for (final p in _people.getAll()) p.id: p.name};
    final out = <String, ({String name, int owedToMe, int iOwe})>{};
    for (final t in all) {
      if (!isLoanType(t.type)) continue;
      final remaining = calculateRemaining(t, all);
      if (remaining <= 0) continue;
      final String key;
      final String name;
      if (t.personId != null && names.containsKey(t.personId)) {
        key = t.personId!;
        name = names[t.personId]!;
      } else {
        final title = t.loanTitle?.trim();
        name = (title != null && title.isNotEmpty) ? title : 'بدون اسم';
        key = 'title:$name';
      }
      final cur = out[key] ?? (name: name, owedToMe: 0, iOwe: 0);
      out[key] = t.type == TransactionType.giveLoan
          ? (name: name, owedToMe: cur.owedToMe + remaining, iOwe: cur.iOwe)
          : (name: name, owedToMe: cur.owedToMe, iOwe: cur.iOwe + remaining);
    }
    return out;
  }

  MoneyAnswer _loans(LoansIntent q) {
    final rows = _openLoans().values.toList();
    final owed = rows.where((r) => r.owedToMe > 0).toList()
      ..sort((a, b) => b.owedToMe.compareTo(a.owedToMe));
    final owe = rows.where((r) => r.iOwe > 0).toList()
      ..sort((a, b) => b.iOwe.compareTo(a.iOwe));
    final totalOwed = owed.fold<int>(0, (s, r) => s + r.owedToMe);
    final totalOwe = owe.fold<int>(0, (s, r) => s + r.iOwe);
    const dest = MoneyDestination.loans;

    switch (q.focus) {
      case LoanFocus.owedToMe:
        if (owed.isEmpty) {
          return const MoneyAnswer(
            'مفيش حد مديونلك دلوقتي 👌',
            destination: dest,
          );
        }
        return MoneyAnswer(
          '${owed.length == 1 ? 'واحد' : '${owed.length}'} مديونلك بإجمالي ${money(totalOwed)}:',
          lines: [
            for (final r in owed.take(8)) MoneyLine(r.name, money(r.owedToMe)),
          ],
          destination: dest,
        );
      case LoanFocus.iOwe:
        if (owe.isEmpty) {
          return const MoneyAnswer(
            'مفيش عليك ديون دلوقتي 👌',
            destination: dest,
          );
        }
        return MoneyAnswer(
          'عليك ديون بإجمالي ${money(totalOwe)} لـ ${owe.length == 1 ? 'واحد' : '${owe.length}'}:',
          lines: [
            for (final r in owe.take(8)) MoneyLine(r.name, money(r.iOwe)),
          ],
          destination: dest,
        );
      case LoanFocus.both:
        if (owed.isEmpty && owe.isEmpty) {
          return const MoneyAnswer(
            'مفيش سلف أو ديون مفتوحة دلوقتي 👌',
            destination: dest,
          );
        }
        return MoneyAnswer(
          'ليك عند الناس ${money(totalOwed)}، وعليك ${money(totalOwe)}',
          lines: [
            for (final r in owed.take(5))
              MoneyLine('${r.name} — ليك', money(r.owedToMe)),
            for (final r in owe.take(5))
              MoneyLine('${r.name} — عليك', money(r.iOwe)),
          ],
          destination: dest,
        );
    }
  }

  MoneyAnswer _personLoans(PersonLoansIntent q) {
    final s = personLoanSummary(q.personId, _transactions.getAll());
    const dest = MoneyDestination.people;
    if (s.owedToMe == 0 && s.iOwe == 0) {
      return MoneyAnswer(
        'مفيش سلف مفتوحة بينك وبين ${q.personName} 👌',
        destination: dest,
      );
    }
    final net = s.net;
    final text = net > 0
        ? '${q.personName} عليه ليك ${money(net)}'
        : net < 0
        ? 'إنت عليك لـ${q.personName} ${money(-net)}'
        : 'حسابك مع ${q.personName} متصفّي (بيلغي بعضه)';
    return MoneyAnswer(
      text,
      lines: [
        if (s.owedToMe > 0 && s.iOwe > 0) ...[
          MoneyLine('ليك عنده', money(s.owedToMe)),
          MoneyLine('عليك له', money(s.iOwe)),
          MoneyLine('الصافي', money(net)),
        ],
      ],
      destination: dest,
    );
  }

  // ---- gameya -------------------------------------------------------------

  MoneyAnswer _gameya(GameyaIntent q) {
    var list = _gameyas.getActive();
    if (q.gameyaId != null) {
      list = _gameyas.getAll().where((g) => g.id == q.gameyaId).toList();
    }
    const dest = MoneyDestination.gameya;
    if (list.isEmpty) {
      return MoneyAnswer(
        _gameyas.getAll().isEmpty
            ? 'لسه مسجلتش أي جمعية.'
            : 'مفيش جمعيات شغالة دلوقتي.',
        destination: dest,
      );
    }
    final all = _transactions.getAll();
    final rows = <MoneyLine>[];
    var paidTotal = 0;
    var remainingTotal = 0;
    String describe(int remainingMonths, int paid, int left) {
      final parts = <String>[
        if (q.asksRemaining)
          remainingMonths == 0
              ? 'خلصت 🎉'
              : 'فاضل $remainingMonths ${remainingMonths <= 10 && remainingMonths > 2 ? 'شهور' : 'شهر'} (${money(left)})',
        if (q.asksPaid) 'دفعت ${money(paid)}',
      ];
      return parts.join(' • ');
    }

    for (final g in list) {
      final payments = all.where(
        (t) => t.gameyaId == g.id && t.type == TransactionType.gameyaPayment,
      );
      final paidMonths = payments.length;
      final paid = payments.fold<int>(0, (s, t) => s + t.amount);
      final remainingMonths = (g.durationMonths - paidMonths).clamp(
        0,
        g.durationMonths,
      );
      final left = remainingMonths * g.monthlyPayment;
      paidTotal += paid;
      remainingTotal += left;
      rows.add(MoneyLine(g.name, describe(remainingMonths, paid, left)));
    }

    if (list.length == 1) {
      final g = list.first;
      return MoneyAnswer(
        'جمعية "${g.name}": ${rows.first.value}',
        destination: dest,
      );
    }
    return MoneyAnswer(
      [
        if (q.asksRemaining) 'فاضل عليك ${money(remainingTotal)}',
        if (q.asksPaid) 'دفعت ${money(paidTotal)}',
      ].join('، '),
      lines: rows,
      destination: dest,
    );
  }

  // ---- budgets ------------------------------------------------------------

  MoneyAnswer _budget(BudgetIntent q) {
    const dest = MoneyDestination.budgets;
    final repo = _budgets;
    final now = _clock();
    final budgets = repo?.getAll() ?? const <String, int>{};
    const calc = BudgetCalculator();
    final statuses = calc.statuses(
      budgets,
      _categories.getAll(),
      _transactions.getAll(),
      now,
    );
    if (statuses.isEmpty) {
      return const MoneyAnswer(
        'لسه محطتش ميزانية لأي تصنيف. تقدر تحط واحدة من شاشة الميزانيات.',
        destination: dest,
      );
    }

    if (q.categoryId != null) {
      final s = statuses.where((e) => e.categoryId == q.categoryId).firstOrNull;
      final name = q.categoryName ?? '';
      if (s == null) {
        return MoneyAnswer(
          'مفيش ميزانية متحطة لـ $name. تقدر تحط واحدة من شاشة الميزانيات.',
          destination: dest,
        );
      }
      final head = s.spent > s.budget
          ? 'زودت ${BudgetText.money(s.overBy)} عن ميزانية ${s.name}'
          : 'فاضلك ${BudgetText.money(s.remaining)} في ميزانية ${s.name}';
      final pace = BudgetText.paceHint(s, now);
      return MoneyAnswer(
        '$head (صرفت ${BudgetText.money(s.spent)} من ${BudgetText.money(s.budget)}، ${s.percent}%)'
        '${pace == null ? '' : '. $pace'}',
        destination: dest,
      );
    }

    final total = calc.summary(statuses);
    final head = total.totalSpent > total.totalBudget
        ? 'زودت ${BudgetText.money(total.overBy)} عن إجمالي الميزانيات'
        : 'فاضلك ${BudgetText.money(total.remaining)} من إجمالي الميزانيات';
    final pace = BudgetCalculator.perDay(total.remaining, now);
    return MoneyAnswer(
      '$head (صرفت ${BudgetText.money(total.totalSpent)} من ${BudgetText.money(total.totalBudget)})'
      '${pace == null ? '' : '. عشان تكمّل الشهر، حوالي ${BudgetText.money(pace)} في اليوم'}',
      lines: [
        for (final s in statuses)
          MoneyLine(
            s.name,
            '${s.percent}% • ${BudgetText.remainingOrOver(s)}',
          ),
      ],
      destination: dest,
    );
  }
}
