import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/data/repositories/goal_repository.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/widgets/dashboard_today_goals.dart';

class _FakeRepo extends GoalRepository {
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

String k(int day) => GoalStreak.keyOf(DateTime(2026, 10, day));

Widget host(GoalCubit cubit) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      child: BlocProvider.value(
        value: cubit,
        child: const DashboardTodayGoals(),
      ),
    ),
  ),
);

void main() {
  late _FakeRepo repo;
  late GoalCubit cubit;

  setUp(() {
    repo = _FakeRepo();
    cubit = GoalCubit(repo: repo, now: () => DateTime(2026, 10, 20, 10));
  });

  testWidgets('empty state offers to add the first goal', (tester) async {
    await tester.pumpWidget(host(cubit));
    expect(find.text('ضيف أول هدف'), findsOneWidget);
    expect(find.text('أهداف النهارده'), findsOneWidget);
  });

  testWidgets('shows only goals due today and toggles with the check', (
    tester,
  ) async {
    await repo.add(
      GoalModel(
        id: 'a',
        title: 'مشي',
        emoji: '🏃',
        createdAt: DateTime(2026, 10, 10),
        completedDates: [k(18)],
      ),
    );
    // Wednesday only: not due on Tuesday.
    await repo.add(
      GoalModel(
        id: 'b',
        title: 'اتصال بستي',
        kind: GoalScheduleKind.weekdays,
        weekdays: const [3],
        createdAt: DateTime(2026, 10, 10),
      ),
    );
    cubit.load();
    await tester.pumpWidget(host(cubit));

    expect(find.text('مشي'), findsOneWidget);
    expect(find.text('اتصال بستي'), findsNothing);
    expect(find.textContaining('🔥'), findsNothing); // 18 done, 19 grace-miss
    expect(find.text('عملتها؟'), findsOneWidget);

    await tester.tap(find.text('عملتها؟'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('عملتها ✅'), findsOneWidget);
    expect(repo.items['a']!.completedDates, contains(k(20)));

    await tester.tap(find.text('عملتها ✅'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('عملتها؟'), findsOneWidget);
    expect(repo.items['a']!.completedDates, isNot(contains(k(20))));
  });

  testWidgets('reaching a 3 day streak shows the celebration', (tester) async {
    await repo.add(
      GoalModel(
        id: 'a',
        title: 'قراءة',
        createdAt: DateTime(2026, 10, 10),
        completedDates: [k(18), k(19)],
      ),
    );
    cubit.load();
    await tester.pumpWidget(host(cubit));
    await tester.tap(find.text('عملتها؟'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('3 أيام ورا بعض!'), findsOneWidget);
    await tester.tap(find.text('يلا نكمل 💪'));
    await tester.pumpAndSettle();
    expect(find.text('3 أيام ورا بعض!'), findsNothing);
  });

  testWidgets('weekly goal shows as done for the week once met', (
    tester,
  ) async {
    await repo.add(
      GoalModel(
        id: 'w',
        title: 'جيم',
        kind: GoalScheduleKind.timesPerWeek,
        timesPerWeek: 2,
        createdAt: DateTime(2026, 10, 10),
        completedDates: [k(17), k(19)],
      ),
    );
    cubit.load();
    await tester.pumpWidget(host(cubit));
    expect(find.text('خلصت الأسبوع ✅'), findsOneWidget);
    expect(find.textContaining('الأسبوع ده: 2 من 2'), findsOneWidget);
  });

  testWidgets('money goal shows a status chip instead of the check', (
    tester,
  ) async {
    final txs = _TxRepo();
    final c = GoalCubit(
      repo: repo,
      transactionRepo: txs,
      now: () => DateTime(2026, 10, 20, 10),
    );
    await repo.add(
      GoalModel(
        id: 'm',
        title: 'ماصرفش على أكل برة',
        money: GoalMoneyKind.avoidSpending,
        categoryId: 'food',
        categoryName: 'أكل برة',
        createdAt: DateTime(2026, 10, 10),
      ),
    );
    c.load();
    await tester.pumpWidget(host(c));
    expect(find.text('لحد دلوقتي تمام ✅'), findsOneWidget);
    expect(find.text('عملتها؟'), findsNothing);

    txs.items.add(
      TransactionModel(
        id: 't',
        type: TransactionType.pay,
        amount: 5000,
        date: DateTime(2026, 10, 20, 9),
        createdAt: DateTime(2026, 10, 20),
        categoryId: 'food',
      ),
    );
    await c.refreshAuto();
    await tester.pump();
    expect(find.text('اتكسرت النهارده'), findsOneWidget);
  });
}
