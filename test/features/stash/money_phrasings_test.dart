// Real Egyptian phrasings → what the chat understands. A wrong route here
// either answers the wrong money question or runs a stash command (which can
// remove an item), so every line is pinned.
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/stash/data/money_query_parser.dart';

void main() {
  const parser = MoneyQueryParser();
  // Wednesday 21 October 2026.
  final now = DateTime(2026, 10, 21, 14, 30);
  const names = MoneyNames(
    categories: [
      NamedRef('c-food', 'أكل وشرب'),
      NamedRef('c-trans', 'مواصلات'),
      NamedRef('c-bills', 'فواتير'),
      NamedRef('c-clothes', 'لبس'),
      NamedRef('c-health', 'صحة'),
    ],
    subCategories: [
      SubCategoryRef('s-coffee', 'قهوة', 'c-food'),
      SubCategoryRef('s-uber', 'أوبر', 'c-trans'),
    ],
    accounts: [
      NamedRef('a-voda', 'فودافون كاش'),
      NamedRef('a-bank', 'البنك الأهلي'),
      NamedRef('a-cash', 'كاش'),
      NamedRef('a-insta', 'انستاباي'),
    ],
    people: [
      NamedRef('p-ahmed', 'أحمد'),
      NamedRef('p-mona', 'منى السيد'),
      NamedRef('p-mom', 'ماما'),
    ],
    gameyas: [NamedRef('g-1', 'جمعية العيلة'), NamedRef('g-2', 'جمعية الشغل')],
  );

  String describe(String s) {
    final r = parser.parse(s, names: names, now: now);
    String d = 'STASH';
    if (r != null) {
      d = r.runtimeType.toString().replaceAll('Intent', '');
      if (r is SpendingIntent) {
        d +=
            ' [${r.period.label}] cat=${r.filter.categoryName ?? r.filter.subCategoryId} acc=${r.filter.accountName} big=${r.biggest} un=${r.filter.unmatched}';
      } else if (r is IncomeIntent) {
        d += ' [${r.period.label}]';
      } else if (r is TopCategoriesIntent) {
        d += ' [${r.period.label}]';
      } else if (r is BalanceIntent) {
        d += ' acc=${r.accountName}';
      } else if (r is LoansIntent) {
        d += ' ${r.focus.name}';
      } else if (r is PersonLoansIntent) {
        d += ' ${r.personName}';
      } else if (r is BudgetIntent) {
        d += ' cat=${r.categoryName}';
      } else if (r is GameyaIntent) {
        d += ' ${r.gameyaName} rem=${r.asksRemaining} paid=${r.asksPaid}';
      }
    }
    return d;
  }

  test('phrasings route to the right question (or stay stash)', () {
    const cases = [
      ('صرفت كام', 'Spending [الشهر ده] cat=null acc=null big=false un=null'),
      ('صرفت كااام', 'Spending [الشهر ده] cat=null acc=null big=false un=null'),
      ('صرفت كم', 'Spending [الشهر ده] cat=null acc=null big=false un=null'),
      (
        'صرفت قد ايه الشهر ده',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت اد ايه',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      (
        'انا صارف كام',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      ('مصروفي كام', 'Spending [الشهر ده] cat=null acc=null big=false un=null'),
      (
        'مصاريفي الشهر دا',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      (
        'المصاريف كام',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام النهاردة',
        'Spending [النهارده] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام امبارح',
        'Spending [امبارح] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام إمبارح',
        'Spending [امبارح] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام من اول الشهر',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام الاسبوع اللي فات',
        'Spending [الأسبوع اللي فات] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام السنه دي',
        'Spending [السنة دي] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام السنة اللي فاتت',
        'Spending [السنة اللي فاتت] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام في ٣ شهور اللي فاتو',
        'Spending [آخر 90 يوم] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام في اخر ٣ ايام',
        'Spending [آخر 3 أيام] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام في يناير',
        'Spending [في يناير] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام في شهر ٩',
        'Spending [في سبتمبر] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام في سبتمبر اللي فات',
        'Spending [في سبتمبر] cat=null acc=null big=false un=null',
      ),
      (
        'صرفت كام ع الاكل',
        'Spending [الشهر ده] cat=أكل وشرب acc=null big=false un=null',
      ),
      (
        'صرفت كام علي الأكل',
        'Spending [الشهر ده] cat=أكل وشرب acc=null big=false un=null',
      ),
      (
        'صرفت كام على اكل',
        'Spending [الشهر ده] cat=أكل وشرب acc=null big=false un=null',
      ),
      (
        'صرفت كام على الاكل والشرب',
        'Spending [الشهر ده] cat=أكل وشرب acc=null big=false un=null',
      ),
      (
        'صرفت كام على القهوة',
        'Spending [الشهر ده] cat=قهوة acc=null big=false un=null',
      ),
      (
        'القهوة كلفتني كام',
        'Spending [الشهر ده] cat=قهوة acc=null big=false un=null',
      ),
      (
        'صرفت كام على اوبر',
        'Spending [الشهر ده] cat=أوبر acc=null big=false un=null',
      ),
      (
        'صرفت كام على الفواتير الشهر اللي فات',
        'Spending [الشهر اللي فات] cat=فواتير acc=null big=false un=null',
      ),
      (
        'صرفت كام على المواصلت',
        'Spending [الشهر ده] cat=مواصلات acc=null big=false un=null',
      ),
      (
        'صرفت كام على اللبس',
        'Spending [الشهر ده] cat=لبس acc=null big=false un=null',
      ),
      (
        'صرفت كام على الدكتور',
        'Spending [الشهر ده] cat=null acc=null big=false un=الدكتور',
      ),
      (
        'صرفت كام من الكاش',
        'Spending [الشهر ده] cat=null acc=كاش big=false un=null',
      ),
      (
        'صرفت كام من فودافون',
        'Spending [الشهر ده] cat=null acc=فودافون كاش big=false un=null',
      ),
      (
        'صرفت كام من البنك',
        'Spending [الشهر ده] cat=null acc=البنك الأهلي big=false un=null',
      ),
      (
        'دفعت كام الشهر ده',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      (
        'دفعت كام فواتير',
        'Spending [الشهر ده] cat=فواتير acc=null big=false un=null',
      ),
      (
        'ايه اكبر مصروف الشهر ده',
        'Spending [الشهر ده] cat=null acc=null big=true un=null',
      ),
      (
        'اكبر حاجة صرفتها',
        'Spending [الشهر ده] cat=null acc=null big=true un=null',
      ),
      ('كام صرفت', 'Spending [الشهر ده] cat=null acc=null big=false un=null'),
      (
        'كام المصاريف',
        'Spending [الشهر ده] cat=null acc=null big=false un=null',
      ),
      ('صرفت على ايه', 'TopCategories [الشهر ده]'),
      ('فلوسي بتروح فين', 'TopCategories [الشهر ده]'),
      ('الفلوس بتروح على ايه', 'TopCategories [الشهر ده]'),
      ('اكتر حاجة بصرف عليها ايه', 'TopCategories [الشهر ده]'),
      ('ايه اكتر تصنيف صرفت عليه', 'TopCategories [الشهر ده]'),
      ('دخلي كام', 'Income [الشهر ده]'),
      ('دخلي كام الشهر اللي فات', 'Income [الشهر اللي فات]'),
      ('قبضت كام', 'Income [الشهر ده]'),
      ('قبضت كام السنة دي', 'Income [السنة دي]'),
      ('جالي كام فلوس', 'Income [الشهر ده]'),
      ('كسبت كام', 'Income [الشهر ده]'),
      ('المرتب كام', 'Income [الشهر ده]'),
      ('ايراداتي كام', 'Income [الشهر ده]'),
      ('وفرت كام', 'Net'),
      ('حوشت كام', 'Net'),
      ('الفرق بين الدخل والمصاريف', 'Net'),
      ('انا كسبان ولا خسران', 'Net'),
      ('معايا كام', 'Balance acc=null'),
      ('معايا فلوس قد ايه', 'Balance acc=null'),
      ('فلوسي كام', 'Balance acc=null'),
      ('رصيدي', 'Balance acc=null'),
      ('رصيد البنك', 'Balance acc=البنك الأهلي'),
      ('رصيد فودافون كاش كام', 'Balance acc=فودافون كاش'),
      ('كام في فودافون كاش', 'Balance acc=فودافون كاش'),
      ('الكاش فيه كام', 'Balance acc=كاش'),
      ('عندي كام', 'Balance acc=null'),
      ('عندي كام في البنك', 'Balance acc=البنك الأهلي'),
      ('حساباتي فيها كام', 'Balance acc=null'),
      ('مين مديونلي', 'Loans owedToMe'),
      ('مين عليه فلوس', 'Loans owedToMe'),
      ('مين سالف مني', 'Loans owedToMe'),
      ('مين ليا عنده فلوس', 'Loans owedToMe'),
      ('ليا عند احمد كام', 'PersonLoans أحمد'),
      ('احمد عليه كام', 'PersonLoans أحمد'),
      ('أحمد مديونلي بكام', 'PersonLoans أحمد'),
      ('ماما ليها عندي كام', 'PersonLoans ماما'),
      ('انا عليا كام', 'Loans iOwe'),
      ('عليا ديون كام', 'Loans iOwe'),
      ('ديوني', 'Loans iOwe'),
      ('السلف', 'Loans both'),
      ('السلف اللي ليا', 'Loans owedToMe'),
      ('منى عليها كام', 'PersonLoans منى السيد'),
      ('الجمعية', 'Gameya null rem=true paid=true'),
      ('الجمعية فاضل كام', 'Gameya null rem=true paid=false'),
      ('دفعت كام في الجمعية', 'Gameya null rem=false paid=true'),
      ('جمعية العيلة فاضل فيها كام', 'Gameya جمعية العيلة rem=true paid=false'),
      ('الجمعيه هتخلص امتى', 'Gameya null rem=true paid=false'),
      ('جمعية الشغل', 'Gameya جمعية الشغل rem=true paid=true'),
      ('فاضلي كام في ميزانية الأكل؟', 'Budget cat=أكل وشرب'),
      ('الميزانية ماشية ازاي؟', 'Budget cat=null'),
      ('ميزانيتي', 'Budget cat=null'),
      ('الميزانيات', 'Budget cat=null'),
      ('ميزانية المواصلات فاضل فيها كام', 'Budget cat=مواصلات'),
      ('ميزانية القهوة', 'Budget cat=أكل وشرب'),
      ('وصلت لحد فين في ميزانية اللبس', 'Budget cat=لبس'),
      ('ميزانيه الشهر ده', 'Budget cat=null'),
      ('حطيت المفاتيح في الدرج', 'STASH'),
      ('خزنت الفلوس في الخزنة', 'STASH'),
      ('فين المفاتيح', 'STASH'),
      ('فين الكارت', 'STASH'),
      ('فين محفظتي', 'STASH'),
      ('ايه اللي في الدرج', 'STASH'),
      ('كل حاجاتي', 'STASH'),
      ('خدت المفاتيح', 'STASH'),
      ('شلت الفلوس من الدرج', 'STASH'),
      ('الفلوس فين', 'STASH'),
      ('حطيت الكاش في الشنطة', 'STASH'),
      ('فين البطاقة', 'STASH'),
      ('المحفظة فين', 'STASH'),
      ('صرفت 200 على الاكل', 'STASH'),
      ('دفعت الفاتورة', 'STASH'),
      ('قبضت المرتب', 'STASH'),
      ('اهلا', 'STASH'),
      ('شكرا', 'STASH'),
    ];
    for (final (input, expected) in cases) {
      expect(describe(input), expected, reason: input);
    }
  });
}
