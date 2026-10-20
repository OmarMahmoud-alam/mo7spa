// Money goals in the cubit, widget queue merge, plan copy and the model.
import 'package:flutter/widgets.dart' show IconData;
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_notification_plan.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_widget_data.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/data/repositories/goal_repository.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';

class _GoalRepo extends GoalRepository {
  final Map<String, GoalModel> items = {};
  @override
  Future<void> init() async {}
  @override
  List<GoalModel> getAll() => items.values.toList();
  @override
  GoalModel? get(String id) => items[id];
  @override
  Future<void> add(GoalModel item) async => items[item.id] = item;
  @override
  Future<void> update(String id, GoalModel item) async => items[id] = item;
  @override
  Future<void> delete(String id) async => items.remove(id);
}

class _TxRepo extends TransactionRepository {
  final List<TransactionModel> items = [];
  @override
  List<TransactionModel> getAll() => List.of(items);
}

class _CatRepo extends CategoryRepository {
  final Map<String, CategoryModel> items = {};
  @override
  CategoryModel? get(String id) => items[id];
}

TransactionModel pay(int day, {String cat = 'food', String? sub}) =>
    TransactionModel(
      id: 'p$day${sub ?? cat}',
      type: TransactionType.pay,
      amount: 5000,
      date: DateTime(2026, 10, day, 13),
      createdAt: DateTime(2026, 10, day),
      categoryId: cat,
      subCategoryId: sub,
    );

String k(int d) => GoalStreak.keyOf(DateTime(2026, 10, d));

GoalModel avoid({String id = 'a', int created = 10, int lastStreak = 0}) =>
    GoalModel(
      id: id,
      title: 'ماصرفش على أكل برة',
      money: GoalMoneyKind.avoidSpending,
      categoryId: 'food',
      categoryName: 'أكل برة',
      createdAt: DateTime(2026, 10, created),
      lastStreak: lastStreak,
      reminderMinutes: 9 * 60,
    );

void main() {
  late _GoalRepo repo;
  late _TxRepo txs;
  late _CatRepo cats;
  late GoalCubit cubit;
  var clock = DateTime(2026, 10, 20, 10);

  setUp(() {
    clock = DateTime(2026, 10, 20, 10);
    repo = _GoalRepo();
    txs = _TxRepo();
    cats = _CatRepo();
    cubit = GoalCubit(
      repo: repo,
      transactionRepo: txs,
      categoryRepo: cats,
      now: () => clock,
    );
  });

  group('cubit with money goals', () {
    test('auto goals are evaluated from transactions and refreshed', () async {
      await repo.add(avoid());
      cubit.load();
      final g = cubit.state.single;
      expect(cubit.progressOf(g).current, 10);
      expect(cubit.statusOf(g)!.text, 'لحد دلوقتي تمام ✅');
      expect(cubit.dueToday, hasLength(1));

      txs.items.add(pay(20));
      // Cached until the transactions are announced.
      expect(cubit.statusOf(g)!.state, GoalAutoState.ok);
      final emitted = <List<GoalModel>>[];
      final sub = cubit.stream.listen(emitted.add);
      await cubit.refreshAuto();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(emitted, isNotEmpty);
      expect(cubit.statusOf(g)!.state, GoalAutoState.broken);
      expect(cubit.statusOf(g)!.text, 'اتكسرت النهارده');
    });

    test('sub-categories come from the category repository', () async {
      cats.items['food'] = const CategoryModel(
        id: 'food',
        name: 'أكل برة',
        color: 0,
        iconPoint: IconData(0),
        subCategories: [
          SubCategoryModel(id: 'sub-1', categoryId: 'food', name: 'مطاعم'),
        ],
      );
      await repo.add(avoid());
      txs.items.add(pay(20, cat: 'other', sub: 'sub-1'));
      cubit.load();
      expect(cubit.statusOf(cubit.state.single)!.state, GoalAutoState.broken);
    });

    test('a tomorrow rollover re-evaluates (cache is per day)', () async {
      await repo.add(avoid());
      cubit.load();
      final g = cubit.state.single;
      expect(cubit.progressOf(g).current, 10);
      clock = DateTime(2026, 10, 21, 9);
      expect(cubit.progressOf(g).current, 11);
    });

    test('auto goals cannot be toggled by hand', () async {
      await repo.add(avoid());
      cubit.load();
      final g = cubit.state.single;
      expect(await cubit.toggleToday(g), isNull);
      expect(await cubit.setDone(g, clock, true), isNull);
      expect(repo.items['a']!.completedDates, isEmpty);
    });

    test(
      'streak growth is celebrated once (7-day milestone crossed)',
      () async {
        await repo.add(avoid());
        cubit.load();
        final first = await cubit.claimAutoCelebration();
        expect(first, isNotNull);
        expect(first!.celebration.count, 7);
        expect(repo.items['a']!.lastStreak, 10);
        expect(await cubit.claimAutoCelebration(), isNull);
      },
    );

    test('a shorter streak is stored silently', () async {
      await repo.add(avoid(lastStreak: 30));
      cubit.load();
      expect(await cubit.claimAutoCelebration(), isNull);
      expect(repo.items['a']!.lastStreak, 10);
    });
  });

  group('widget queue merge', () {
    GoalModel manual(String id, {bool archived = false}) => GoalModel(
      id: id,
      title: id,
      createdAt: DateTime(2026, 10, 10),
      archived: archived,
    );

    test('marks the queued days done, idempotently', () async {
      await repo.add(manual('m'));
      cubit.load();
      final q = [PendingGoalDone('m', k(20)), PendingGoalDone('m', k(19))];
      expect(await cubit.applyPending(q), 2);
      expect(repo.items['m']!.completedDates, [k(19), k(20)]);
      // Merging the same queue again must not toggle anything off.
      expect(await cubit.applyPending(q), 0);
      expect(repo.items['m']!.completedDates, [k(19), k(20)]);
    });

    test(
      'ignores unknown, archived, auto, future and invalid entries',
      () async {
        await repo.add(manual('m'));
        await repo.add(manual('old', archived: true));
        await repo.add(avoid());
        cubit.load();
        final n = await cubit.applyPending([
          PendingGoalDone('nope', k(20)),
          PendingGoalDone('old', k(20)),
          PendingGoalDone('a', k(20)),
          PendingGoalDone('m', k(21)),
          const PendingGoalDone('m', 'garbage'),
        ]);
        expect(n, 0);
        expect(repo.items['m']!.completedDates, isEmpty);
        expect(repo.items['old']!.completedDates, isEmpty);
        expect(repo.items['a']!.completedDates, isEmpty);
      },
    );

    test('works before the cubit loaded (cold start)', () async {
      await repo.add(manual('m'));
      expect(await cubit.applyPending([PendingGoalDone('m', k(20))]), 1);
      expect(cubit.byId('m')!.isDone(DateTime(2026, 10, 20)), isTrue);
    });
  });

  group('notification plan for money goals', () {
    final now = DateTime(2026, 10, 20, 8);

    GoalAutoResult eval(
      GoalModel g,
      List<TransactionModel> t, [
      DateTime? at,
    ]) =>
        GoalMoneyEvaluator.evaluate(goal: g, transactions: t, today: at ?? now);

    test(
      'avoid: tonight celebrates a clean day, later ones are conditional',
      () {
        final g = avoid();
        final plan = GoalNotificationPlan.build(
          g,
          now,
          auto: eval(g, const []),
        );
        final tonight = plan.firstWhere((n) => n.slot == 1);
        expect(tonight.at, DateTime(2026, 10, 20, 21));
        expect(tonight.body, startsWith('النهارده عدّى من غير أكل برة 👏'));
        final tomorrow = plan.firstWhere((n) => n.slot == 3);
        expect(tomorrow.body, contains('لو كملت'));
        // Today's morning reminder also still exists (09:00 is after 08:00).
        expect(
          plan.any((n) => n.slot == 0 && n.body.contains('أكل برة')),
          isTrue,
        );
      },
    );

    test('avoid: nothing for today once the day is already broken', () {
      final g = avoid();
      final plan = GoalNotificationPlan.build(g, now, auto: eval(g, [pay(20)]));
      expect(plan.where((n) => n.slot <= 1), isEmpty);
      expect(plan.any((n) => n.slot == 2), isTrue);
    });

    test('saving: a mid-week nudge says what is left', () {
      final g = GoalModel(
        id: 's',
        title: 'حوش',
        money: GoalMoneyKind.saveAmount,
        amountCents: 100000,
        createdAt: DateTime(2026, 10, 3),
        reminderMinutes: 9 * 60,
      );
      final at = DateTime(2026, 10, 19, 8); // Monday; mid-week = Tuesday
      final deposit = TransactionModel(
        id: 'd',
        type: TransactionType.gain,
        amount: 40000,
        date: DateTime(2026, 10, 18),
        createdAt: DateTime(2026, 10, 18),
      );
      final plan = GoalNotificationPlan.build(
        g,
        at,
        auto: eval(g, [deposit], at),
      );
      final mid = plan.firstWhere((n) => n.at.day == 20);
      expect(mid.body, contains('600 ج.م'));
      final last = plan.firstWhere((n) => n.at.day == 23);
      expect(last.body, contains('آخر يوم'));
      expect(plan.length, 2);
    });

    test('saving: no nudge once the target is met', () {
      final g = GoalModel(
        id: 's',
        title: 'حوش',
        money: GoalMoneyKind.saveAmount,
        amountCents: 10000,
        createdAt: DateTime(2026, 10, 3),
        reminderMinutes: 9 * 60,
      );
      final at = DateTime(2026, 10, 19, 8);
      final gain = TransactionModel(
        id: 'd',
        type: TransactionType.gain,
        amount: 50000,
        date: DateTime(2026, 10, 18),
        createdAt: DateTime(2026, 10, 18),
      );
      final plan = GoalNotificationPlan.build(g, at, auto: eval(g, [gain], at));
      expect(plan.where((n) => n.at.day <= 23), isEmpty);
    });

    test('limit: mid-week nudge shows spent vs limit', () {
      final g = GoalModel(
        id: 'l',
        title: 'حد',
        money: GoalMoneyKind.spendLimit,
        categoryId: 'food',
        categoryName: 'أكل برة',
        amountCents: 100000,
        createdAt: DateTime(2026, 10, 3),
        reminderMinutes: 9 * 60,
      );
      final at = DateTime(2026, 10, 19, 8);
      final plan = GoalNotificationPlan.build(
        g,
        at,
        auto: eval(g, [pay(18)], at),
      );
      final mid = plan.single;
      expect(mid.at.day, 20);
      expect(mid.body, contains('أكل برة'));
      expect(mid.body, contains('50 ج.م'));
    });
  });

  group('model', () {
    test('new fields round trip through JSON', () {
      final g = GoalModel(
        id: 'x',
        title: 't',
        createdAt: DateTime(2026, 10, 1),
        money: GoalMoneyKind.saveAmount,
        categoryId: 'c',
        categoryName: 'cn',
        amountCents: 123456,
        period: GoalPeriod.month,
        poolId: 'p',
        poolName: 'pn',
        lastStreak: 4,
      );
      final back = GoalModel.fromJson(g.toJson());
      expect(back, g);
      expect(back.unit, GoalStreakUnit.month);
      expect(back.isAuto, isTrue);
      expect(back.isPeriodMoney, isTrue);
    });

    test('old goals (no money fields) load as manual goals', () {
      final g = GoalModel.fromJson({
        'id': 'old',
        'title': 'قديم',
        'createdAt': '2026-09-01T00:00:00.000',
        'completedDates': ['2026-09-01'],
      });
      expect(g.money, GoalMoneyKind.none);
      expect(g.isAuto, isFalse);
      expect(g.period, GoalPeriod.week);
      expect(g.amountCents, 0);
      expect(g.lastStreak, 0);
      expect(g.unit, GoalStreakUnit.day);
    });

    test('clearCategory / clearPool', () {
      final g = GoalModel(
        id: 'x',
        title: 't',
        createdAt: DateTime(2026, 10, 1),
        categoryId: 'c',
        categoryName: 'n',
        poolId: 'p',
        poolName: 'pn',
      );
      final c = g.copyWith(clearCategory: true, clearPool: true);
      expect(c.categoryId, isNull);
      expect(c.categoryName, isNull);
      expect(c.poolId, isNull);
      expect(c.poolName, isNull);
    });
  });
}
