import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

enum BudgetLevel { ok, warning, over }

/// A category's monthly budget against what was spent this month.
/// All amounts are in piasters (like the rest of the app).
class BudgetStatus {
  final String categoryId;
  final String name;
  final int budget;
  final int spent;

  const BudgetStatus({
    required this.categoryId,
    required this.name,
    required this.budget,
    required this.spent,
  });

  int get remaining => budget - spent;

  /// How much the budget was exceeded by (0 when not exceeded).
  int get overBy => spent > budget ? spent - budget : 0;

  /// Whole percent spent (rounded down), can exceed 100.
  int get percent => budget <= 0 ? 0 : spent * 100 ~/ budget;

  /// 0..1 for progress bars.
  double get fraction =>
      budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0).toDouble();

  BudgetLevel get level => spent * 100 >= budget * BudgetCalculator.overAt
      ? BudgetLevel.over
      : spent * 100 >= budget * BudgetCalculator.warnAt
      ? BudgetLevel.warning
      : BudgetLevel.ok;

  /// 100 when over, 80 when in the warning zone, else 0.
  int get threshold => switch (level) {
    BudgetLevel.over => BudgetCalculator.overAt,
    BudgetLevel.warning => BudgetCalculator.warnAt,
    BudgetLevel.ok => 0,
  };
}

class BudgetSummary {
  final int totalBudget;
  final int totalSpent;
  const BudgetSummary(this.totalBudget, this.totalSpent);

  int get remaining => totalBudget - totalSpent;
  int get overBy => totalSpent > totalBudget ? totalSpent - totalBudget : 0;
  double get fraction => totalBudget <= 0
      ? 0
      : (totalSpent / totalBudget).clamp(0.0, 1.0).toDouble();
  int get percent => totalBudget <= 0 ? 0 : totalSpent * 100 ~/ totalBudget;
  BudgetLevel get level => totalSpent >= totalBudget && totalBudget > 0
      ? BudgetLevel.over
      : totalSpent * 100 >= totalBudget * BudgetCalculator.warnAt &&
            totalBudget > 0
      ? BudgetLevel.warning
      : BudgetLevel.ok;
}

/// Pure budget computations. "Spent" comes from [AnalysisCalculator] so it
/// matches the analysis screen exactly (fees and splits included).
class BudgetCalculator {
  const BudgetCalculator([this._calc = const AnalysisCalculator()]);
  final AnalysisCalculator _calc;

  static const warnAt = 80;
  static const overAt = 100;

  static DateTime monthStart(DateTime now) => DateTime(now.year, now.month);
  static DateTime monthEnd(DateTime now) =>
      DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);

  /// Days from today to the end of the month, today included (>= 1).
  static int daysLeft(DateTime now) =>
      DateTime(now.year, now.month + 1, 0).day - now.day + 1;

  /// This month's spending per category id (expenses only).
  Map<String, int> spentByCategory(List<TransactionModel> all, DateTime now) {
    final month = _calc.applyFilters(
      all,
      startDate: monthStart(now),
      endDate: monthEnd(now),
    );
    final out = <String, int>{};
    for (final t in month) {
      final id = t.categoryId;
      if (id == null || !_calc.isExpenseType(t.type)) continue;
      out[id] = (out[id] ?? 0) + _calc.expenseOf(t);
    }
    return out;
  }

  /// One status per budget whose category still exists, most used first.
  List<BudgetStatus> statuses(
    Map<String, int> budgets,
    List<CategoryModel> categories,
    List<TransactionModel> transactions,
    DateTime now,
  ) {
    final spent = spentByCategory(transactions, now);
    final out = <BudgetStatus>[
      for (final c in categories)
        if ((budgets[c.id] ?? 0) > 0)
          BudgetStatus(
            categoryId: c.id,
            name: c.name,
            budget: budgets[c.id]!,
            spent: spent[c.id] ?? 0,
          ),
    ];
    out.sort((a, b) {
      final byUse = (b.spent * 100 ~/ b.budget).compareTo(
        a.spent * 100 ~/ a.budget,
      );
      return byUse != 0 ? byUse : a.name.compareTo(b.name);
    });
    return out;
  }

  BudgetStatus? statusOf(
    String categoryId,
    Map<String, int> budgets,
    List<CategoryModel> categories,
    List<TransactionModel> transactions,
    DateTime now,
  ) {
    for (final s in statuses(budgets, categories, transactions, now)) {
      if (s.categoryId == categoryId) return s;
    }
    return null;
  }

  BudgetSummary summary(List<BudgetStatus> statuses) => BudgetSummary(
    statuses.fold(0, (s, e) => s + e.budget),
    statuses.fold(0, (s, e) => s + e.spent),
  );

  /// Piasters per day that keep [remaining] lasting until the month ends,
  /// or null when nothing is left.
  static int? perDay(int remaining, DateTime now) =>
      remaining <= 0 ? null : remaining ~/ daysLeft(now);
}

/// A threshold that was just crossed.
class BudgetAlert {
  final BudgetStatus status;

  /// 80 or 100.
  final int threshold;
  const BudgetAlert(this.status, this.threshold);

  bool get isOver => threshold >= BudgetCalculator.overAt;

  String get message {
    final s = status;
    if (!isOver) {
      return '⚠️ وصلت ${s.percent}% من ميزانية ${s.name} — فاضل ${BudgetText.money(s.remaining)}';
    }
    return s.overBy > 0
        ? '🚨 عديت ميزانية ${s.name} بـ ${BudgetText.money(s.overBy)}'
        : '🚨 خلصت ميزانية ${s.name} بالكامل';
  }

  String get title => isOver ? 'عديت الميزانية' : 'قربت تخلص الميزانية';
}

/// Decides whether a status needs a new alert, given the highest threshold
/// already announced this month ([fired]: 0, 80 or 100).
class BudgetAlertPlanner {
  const BudgetAlertPlanner._();

  static BudgetAlert? next(BudgetStatus status, int fired) {
    final t = status.threshold;
    return t > fired ? BudgetAlert(status, t) : null;
  }
}

abstract final class BudgetText {
  /// Piasters -> "350 ج.م" (decimals only when there are some).
  static String money(int cents) {
    final abs = cents.abs();
    final text = abs % 100 == 0
        ? MoneyFormat.whole(abs / 100)
        : MoneyFormat.decimal(abs / 100);
    return '${cents < 0 ? '-' : ''}$text ج.م';
  }

  /// "فاضلك 350 ج.م" / "زودت 120 ج.م".
  static String remainingOrOver(BudgetStatus s) => s.spent > s.budget
      ? 'زودت ${money(s.overBy)}'
      : 'فاضلك ${money(s.remaining)}';

  /// "عشان تكمّل الشهر، حوالي 50 ج.م في اليوم", or null when over/no days.
  static String? paceHint(BudgetStatus s, DateTime now) {
    final p = BudgetCalculator.perDay(s.remaining, now);
    if (p == null) return null;
    return 'عشان تكمّل الشهر، حوالي ${money(p)} في اليوم';
  }

  static String daysLeftText(DateTime now) {
    final d = BudgetCalculator.daysLeft(now);
    return switch (d) {
      1 => 'آخر يوم في الشهر',
      2 => 'فاضل يومين',
      <= 10 => 'فاضل $d أيام',
      _ => 'فاضل $d يوم',
    };
  }

  /// Parses what the user typed in pounds ("1,500", "٢٥٠.5") into piasters;
  /// null when empty/invalid/not positive.
  static int? parseCents(String input) {
    final cleaned = ArabicText.westernDigits(
      input,
    ).replaceAll(RegExp(r'[,،\s]'), '').replaceAll('٫', '.');
    final v = double.tryParse(cleaned);
    if (v == null || v <= 0 || v.isNaN || v.isInfinite) return null;
    return (v * 100).round();
  }
}
