// Calendar actions on reminders: moving a day, paying a bill as an expense,
// and silent tasks.
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';

class _MemoryRepo extends ReminderRepository {
  final Map<String, ReminderModel> items = {};
  @override
  Future<void> init() async {}
  @override
  List<ReminderModel> getAll() => items.values.toList();
  @override
  ReminderModel? get(String id) => items[id];
  @override
  Future<void> add(ReminderModel item) async => items[item.id] = item;
  @override
  Future<void> update(String id, ReminderModel item) async => items[id] = item;
  @override
  Future<void> delete(String id) async => items.remove(id);
}

void main() {
  final now = DateTime(2026, 10, 25, 10);
  late ReminderCubit cubit;

  setUp(() {
    cubit = ReminderCubit(
      repo: _MemoryRepo(),
      personRepo: PersonRepository(),
      now: () => now,
    );
  });

  test('moving a one-off changes its date', () async {
    final r = await cubit.add(
      title: 'كشف',
      kind: ReminderKind.general,
      repeat: ReminderRepeat.once,
      dueDate: DateTime(2026, 10, 26),
    );
    await cubit.moveTo(r, DateTime(2026, 10, 30, 15));
    final moved = cubit.state.single;
    expect(moved.dueDate, DateTime(2026, 10, 30));
    expect(moved.anchorDay, 30);
    expect(moved.snoozedUntil, isNull);
  });

  test('moving a repeating reminder postpones this time only', () async {
    final r = await cubit.add(
      title: 'الإيجار',
      kind: ReminderKind.bill,
      repeat: ReminderRepeat.monthly,
      dueDate: DateTime(2026, 11, 1),
    );
    await cubit.moveTo(r, DateTime(2026, 11, 4));
    final moved = cubit.state.single;
    expect(moved.dueDate, DateTime(2026, 11, 1));
    expect(moved.effectiveDate, DateTime(2026, 11, 4));
  });

  test('paying a bill links the expense and remembers its account', () async {
    final r = await cubit.add(
      title: 'الكهربا',
      kind: ReminderKind.bill,
      repeat: ReminderRepeat.monthly,
      dueDate: DateTime(2026, 10, 25),
      amount: 35000,
    );
    final t = TransactionModel(
      id: 't1',
      type: TransactionType.pay,
      amount: 35000,
      date: now,
      createdAt: now,
      fromAccountId: 'cash',
      categoryId: 'bills',
      subCategoryId: 'power',
    );
    await cubit.markPaid(r, t);
    final paid = cubit.state.single;
    expect(paid.paymentIds, ['t1']);
    expect(paid.accountId, 'cash');
    expect(paid.categoryId, 'bills');
    expect(paid.subCategoryId, 'power');
    expect(paid.doneHistory, [now]);
    expect(paid.dueDate, DateTime(2026, 11, 25));
  });

  test('a silent task never schedules a notification', () async {
    final r = await cubit.add(
      title: 'الغسيل',
      kind: ReminderKind.general,
      repeat: ReminderRepeat.once,
      dueDate: DateTime(2026, 10, 27),
      notify: false,
    );
    expect(r.notify, isFalse);
    expect(ReminderSchedule.notifyAt(r), isNull);
    expect(ReminderSchedule.notifyAt(r.copyWith(notify: true)), isNotNull);
  });

  test('new fields survive JSON and default for old data', () {
    final r = ReminderModel(
      id: 'x',
      title: 't',
      kind: ReminderKind.bill,
      repeat: ReminderRepeat.once,
      dueDate: DateTime(2026, 10, 1),
      anchorDay: 1,
      createdAt: now,
      notify: false,
      paymentIds: const ['a'],
      accountId: 'acc',
    );
    expect(ReminderModel.fromJson(r.toJson()), r);
    final old = r.toJson()
      ..remove('notify')
      ..remove('paymentIds')
      ..remove('accountId');
    final back = ReminderModel.fromJson(old);
    expect(back.notify, isTrue);
    expect(back.paymentIds, isEmpty);
    expect(back.accountId, isNull);
  });
}
