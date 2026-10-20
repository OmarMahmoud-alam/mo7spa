// MoneyAnswerer on a real Hive store (temp dir): totals per period, filters,
// top categories, balances, loans and gameya — checked against the app's own
// calculators so the chat never disagrees with the screens.
import 'dart:io';

import 'package:flutter/material.dart' show IconData;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounting_injector.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/stash/data/money_answerer.dart';
import 'package:mo7spa/features/stash/data/money_query_parser.dart';

TransactionModel _tx(
  String id,
  TransactionType type,
  int amount,
  DateTime date, {
  String? from,
  String? to,
  String? cat,
  String? sub,
  String? note,
  String? person,
  String? related,
  String? gameya,
  String? title,
  int fee = 0,
  List<TransactionSplit>? fromSplits,
}) => TransactionModel(
  id: id,
  type: type,
  amount: amount,
  date: date,
  createdAt: date,
  fromAccountId: from,
  toAccountId: to,
  categoryId: cat,
  subCategoryId: sub,
  note: note,
  personId: person,
  relatedTransactionId: related,
  gameyaId: gameya,
  loanTitle: title,
  expenseAmount: fee,
  fromSplits: fromSplits,
);

void main() {
  late Directory dir;
  late MoneyAnswerer answerer;
  late AnalysisCalculator calc;
  const parser = MoneyQueryParser();
  final now = DateTime(2026, 10, 21, 14);

  String say(String question) {
    final intent = parser.parse(question, names: answerer.names(), now: now);
    expect(intent, isNotNull, reason: question);
    return answerer.answer(intent!).text;
  }

  MoneyAnswer ask(String question) {
    final intent = parser.parse(question, names: answerer.names(), now: now);
    expect(intent, isNotNull, reason: question);
    return answerer.answer(intent!);
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('home_widget'),
          (call) async => null,
        );
    dir = await Directory.systemTemp.createTemp('mo7spa_money_');
    await locator.reset();
    Hive.init(dir.path);
    await setupAccounting(locator);
    await initAccountingRepositories();

    final accounts = locator<AccountRepository>();
    final cats = locator<CategoryRepository>();
    final txs = locator<TransactionRepository>();
    final people = locator<PersonRepository>();

    await accounts.add(
      AccountModel(
        id: 'cash',
        name: 'فودافون كاش',
        initialBalance: 100000,
        currency: 'EGP',
        createdAt: DateTime(2026),
      ),
    );
    await accounts.add(
      AccountModel(
        id: 'bank',
        name: 'البنك الأهلي',
        initialBalance: 50000,
        currency: 'EGP',
        createdAt: DateTime(2026),
      ),
    );
    await cats.add(
      const CategoryModel(
        id: 'groc',
        name: 'بقالة',
        color: 0xFF00AA00,
        iconPoint: IconData(0xe000),
        subCategories: [
          SubCategoryModel(id: 'veg', categoryId: 'groc', name: 'خضار'),
        ],
      ),
    );
    await cats.add(
      const CategoryModel(
        id: 'trans',
        name: 'مواصلات',
        color: 0xFF0000AA,
        iconPoint: IconData(0xe001),
      ),
    );
    await people.add(
      PersonModel(id: 'ahmed', name: 'أحمد', createdAt: DateTime(2026)),
    );
    await people.add(
      PersonModel(id: 'mona', name: 'منى', createdAt: DateTime(2026)),
    );
    await locator<GameyaRepository>().add(
      GameyaModel(
        id: 'g1',
        name: 'جمعية العيلة',
        totalAmount: 120000,
        durationMonths: 12,
        startDate: DateTime(2026, 9),
        createdAt: DateTime(2026, 9),
      ),
    );

    DateTime oct(int d) => DateTime(2026, 10, d, 12);
    DateTime sep(int d) => DateTime(2026, 9, d, 12);
    for (final t in [
      // October
      _tx('i1', TransactionType.gain, 300000, oct(1), to: 'cash', note: 'مرتب'),
      _tx(
        'e1',
        TransactionType.pay,
        20000,
        oct(3),
        from: 'cash',
        cat: 'groc',
        note: 'سوبرماركت',
      ),
      _tx(
        'e2',
        TransactionType.pay,
        5000,
        oct(5),
        from: 'bank',
        cat: 'groc',
        sub: 'veg',
        fee: 100,
      ),
      _tx('e3', TransactionType.pay, 3000, oct(10), from: 'cash', cat: 'trans'),
      _tx(
        'e4',
        TransactionType.pay,
        5000,
        oct(7),
        cat: 'trans',
        fromSplits: const [
          TransactionSplit(accountId: 'cash', amount: 2000),
          TransactionSplit(accountId: 'bank', amount: 3000, expenseAmount: 100),
        ],
      ),
      _tx(
        'gp1',
        TransactionType.gameyaPayment,
        10000,
        oct(4),
        from: 'cash',
        gameya: 'g1',
      ),
      // Loans are not spending / income.
      _tx(
        'l1',
        TransactionType.giveLoan,
        100000,
        oct(2),
        from: 'cash',
        person: 'ahmed',
      ),
      _tx(
        'l1c',
        TransactionType.collectLoan,
        40000,
        oct(12),
        to: 'cash',
        person: 'ahmed',
        related: 'l1',
      ),
      _tx(
        'l2',
        TransactionType.getLoan,
        20000,
        oct(2),
        to: 'bank',
        person: 'mona',
      ),
      _tx(
        'l3',
        TransactionType.giveLoan,
        5000,
        oct(2),
        from: 'cash',
        title: 'مصطفى',
      ),
      // September (same period last month: 1–21).
      _tx(
        'se1',
        TransactionType.pay,
        40000,
        sep(10),
        from: 'cash',
        cat: 'groc',
      ),
      _tx(
        'se2',
        TransactionType.pay,
        10000,
        sep(5),
        from: 'cash',
        cat: 'trans',
      ),
      _tx(
        'gp0',
        TransactionType.gameyaPayment,
        10000,
        sep(4),
        from: 'cash',
        gameya: 'g1',
      ),
      _tx(
        'se3',
        TransactionType.pay,
        99900,
        sep(28),
        from: 'cash',
        cat: 'groc',
      ),
    ]) {
      await txs.add(t);
    }

    answerer = MoneyAnswerer(
      transactions: txs,
      accounts: accounts,
      categories: cats,
      people: people,
      gameyas: locator<GameyaRepository>(),
      accounting: locator<AccountingService>(),
    );
    calc = const AnalysisCalculator();
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  String m(int cents) => MoneyAnswerer.money(cents);

  group('spending', () {
    test(
      'month total equals the analysis calculator (fees, splits, gameya)',
      () {
        final all = locator<TransactionRepository>().getAll();
        final octTxs = calc.applyFilters(
          all,
          startDate: DateTime(2026, 10),
          endDate: DateTime(2026, 10, 21, 23, 59, 59, 999),
        );
        final (_, expense) = calc.totals(octTxs);
        // 20000 + 5100 + 3000 + 5100 (split fees) + 10000 gameya
        expect(expense, 43200);
        final a = ask('صرفت كام الشهر ده');
        expect(a.text, contains(m(expense)));
        expect(a.text, contains('الشهر ده'));
        expect(a.destination, MoneyDestination.analysis);
      },
    );

    test('comparison with the same stretch of last month', () {
      // Sept 1–21: 40000 + 10000 + 10000 = 60000 -> (43200-60000)/60000 = -28%
      final text = say('صرفت كام الشهر ده');
      expect(text, contains('أقل بـ 28%'));
      expect(text, contains(m(60000)));
    });

    test('top categories lines with percentages', () {
      final a = ask('صرفت كام الشهر ده');
      expect(a.lines.length, 3);
      expect(a.lines.first.label, startsWith('بقالة'));
      expect(a.lines.first.label, contains('58%'));
      expect(a.lines.first.value, m(25100));
    });

    test('last month, named month, last N days', () {
      expect(say('صرفت كام الشهر اللي فات'), contains(m(159900)));
      expect(say('مصاريف شهر 9'), contains(m(159900)));
      expect(say('صرفت كام آخر 20 يوم'), contains(m(43200)));
    });

    test('category and sub category filters', () {
      var a = ask('صرفت كام على بقالة');
      expect(a.text, contains(m(25100)));
      expect(a.text, contains('على بقالة'));
      // Biggest single expenses for a category.
      expect(a.lines.first.label, contains('سوبرماركت'));
      a = ask('صرفت كام على الخضار');
      expect(a.text, contains(m(5100)));
    });

    test('account filter honours splits and fees', () {
      final all = locator<TransactionRepository>().getAll();
      final octTxs = calc.applyFilters(
        all,
        startDate: DateTime(2026, 10),
        endDate: DateTime(2026, 10, 21, 23, 59, 59, 999),
        accountId: 'bank',
      );
      final (_, bankExpense) = calc.totals(octTxs, accountId: 'bank');
      // e2 5100 + split share 3100
      expect(bankExpense, 8200);
      expect(say('صرفت كام من البنك الاهلي'), contains(m(bankExpense)));
    });

    test('friendly empty replies', () {
      expect(say('صرفت كام في يناير'), contains('مفيش مصاريف متسجلة'));
      expect(say('صرفت كام النهارده'), 'مفيش مصاريف متسجلة النهارده');
      expect(say('صرفت كام على الفسحة'), contains('مش لاقي تصنيف'));
    });

    test('unknown category falls back to matching notes', () {
      final a = ask('صرفت كام على السوبرماركت');
      expect(a.text, contains(m(20000)));
      expect(a.text, contains('من الملاحظات'));
      expect(a.lines.single.label, contains('سوبرماركت'));
    });
  });

  group('top categories / income / net', () {
    test('top category', () {
      final a = ask('اكتر حاجة بصرف عليها');
      expect(a.text, contains('بقالة'));
      expect(a.text, contains(m(25100)));
      expect(a.lines.first.value, m(25100));
      expect(a.lines.length, 3);
    });

    test('income', () {
      expect(say('دخلي كام'), contains(m(300000)));
      expect(say('قبضت كام الشهر اللي فات'), contains('مفيش دخل'));
    });

    test('net matches totals', () {
      final a = ask('وفرت كام');
      expect(a.text, contains(m(300000 - 43200)));
      expect(a.lines.map((l) => l.value), [
        m(300000),
        m(43200),
        m(300000 - 43200),
      ]);
    });
  });

  group('balance', () {
    test('per account and total match AccountingService', () {
      final svc = locator<AccountingService>();
      final cash = svc.getAccountBalance('cash');
      final bank = svc.getAccountBalance('bank');
      expect(say('رصيد فودافون كاش'), contains(m(cash)));
      expect(say('في البنك الاهلي كام'), contains(m(bank)));
      final all = ask('معايا كام');
      expect(all.text, contains(m(svc.getTotalBalance())));
      expect(all.text, contains(m(cash + bank)));
      expect(all.lines.map((l) => l.value), containsAll([m(cash), m(bank)]));
      expect(all.destination, MoneyDestination.accounts);
    });
  });

  group('loans', () {
    List<TransactionModel> txs() => locator<TransactionRepository>().getAll();

    test('who owes me (people and untitled-person loans)', () {
      final s = personLoanSummary('ahmed', txs());
      expect(s.owedToMe, 60000);
      final a = ask('مين مديون لي');
      expect(a.text, contains(m(60000 + 5000)));
      expect(a.lines.first.label, 'أحمد');
      expect(a.lines.first.value, m(s.owedToMe));
      expect(a.lines.any((l) => l.label == 'مصطفى'), isTrue);
    });

    test('what I owe', () {
      final a = ask('ديوني');
      expect(a.text, contains(m(20000)));
      expect(a.lines.single.label, 'منى');
    });

    test('per person matches personLoanSummary', () {
      final s = personLoanSummary('ahmed', txs());
      expect(say('أحمد عليه كام'), contains(m(s.net)));
      final mona = personLoanSummary('mona', txs());
      expect(mona.net, -20000);
      expect(say('أنا عليا كام لمنى'), contains(m(20000)));
      expect(say('أنا عليا كام لمنى'), contains('عليك'));
    });
  });

  group('gameya', () {
    test('remaining and paid', () {
      // 2 payments of 100 out of 12 months -> 10 months left.
      var text = say('الجمعية فاضل فيها كام');
      expect(text, contains('فاضل 10 شهور'));
      expect(text, contains(m(100000)));
      expect(text, isNot(contains('دفعت')));
      text = say('دفعت كام في الجمعية');
      expect(text, contains(m(20000)));
      expect(text, isNot(contains('فاضل')));
    });
  });
}
