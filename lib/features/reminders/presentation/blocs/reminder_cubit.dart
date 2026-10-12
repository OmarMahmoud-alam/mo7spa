import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/reminders/data/repositories/reminder_repository.dart';

/// All reminders, active first, soonest first.
class ReminderCubit extends Cubit<List<ReminderModel>> {
  final ReminderRepository _repo;
  final PersonRepository _personRepo;
  final ReminderNotificationService? _notifications;
  final DateTime Function() _now;

  ReminderCubit({
    required ReminderRepository repo,
    required PersonRepository personRepo,
    ReminderNotificationService? notifications,
    DateTime Function()? now,
  }) : _repo = repo,
       _personRepo = personRepo,
       _notifications = notifications,
       _now = now ?? DateTime.now,
       super(const []);

  void load() => emit(ReminderSchedule.sorted(_repo.getAll()));

  String? _nameOf(String? personId) =>
      personId == null ? null : _personRepo.get(personId)?.name;

  Future<void> _save(ReminderModel r) async {
    await _repo.update(r.id, r);
    load();
    await _notifications?.schedule(r, personName: _nameOf(r.personId));
  }

  Future<ReminderModel> add({
    required String title,
    required ReminderKind kind,
    required ReminderRepeat repeat,
    required DateTime dueDate,
    int notifyMinutes = 9 * 60,
    String? personId,
    int? amount,
    String? notes,
  }) async {
    final isFirst = _repo.getAll().isEmpty;
    final r = ReminderModel(
      id: const Uuid().v4(),
      title: title.trim(),
      kind: kind,
      repeat: kind == ReminderKind.birthday ? ReminderRepeat.yearly : repeat,
      dueDate: ReminderSchedule.dateOnly(dueDate),
      anchorDay: dueDate.day,
      notifyMinutes: notifyMinutes,
      personId: personId,
      amount: amount,
      notes: (notes?.trim().isEmpty ?? true) ? null : notes!.trim(),
      createdAt: _now(),
    );
    if (isFirst) await _notifications?.requestPermission();
    await _save(r);
    return r;
  }

  Future<void> update(ReminderModel r) => _save(
    r.copyWith(
      repeat: r.kind == ReminderKind.birthday ? ReminderRepeat.yearly : null,
      anchorDay: r.dueDate.day,
    ),
  );

  Future<void> delete(String id) async {
    await _repo.delete(id);
    load();
    await _notifications?.cancel(id);
  }

  /// Marks done/paid now. Returns the previous version so the UI can undo.
  Future<ReminderModel> markDone(ReminderModel r) async {
    await _save(ReminderSchedule.markDone(r, _now()));
    return r;
  }

  Future<void> snooze(ReminderModel r, int days) =>
      _save(ReminderSchedule.snooze(r, _now(), days));

  Future<void> snoozeUntil(ReminderModel r, DateTime until) =>
      _save(ReminderSchedule.snoozeUntil(r, until));

  Future<void> clearSnooze(ReminderModel r) =>
      _save(r.copyWith(clearSnooze: true));

  /// Puts back an earlier version (undo of done/snooze).
  Future<void> restore(ReminderModel previous) => _save(previous);

  Future<void> rescheduleAll() async {
    await _notifications?.rescheduleAll(_repo.getAll(), _nameOf);
  }

  List<ReminderModel> forPerson(String? personId) =>
      state.where((r) => r.personId == personId).toList();
}
