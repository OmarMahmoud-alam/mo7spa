import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';

/// People list, sorted by name.
class PeopleCubit extends Cubit<List<PersonModel>> {
  final PersonRepository _personRepo;
  final TransactionRepository _transactionRepo;

  PeopleCubit({
    required PersonRepository personRepo,
    required TransactionRepository transactionRepo,
  }) : _personRepo = personRepo,
       _transactionRepo = transactionRepo,
       super(const []);

  void load() {
    final people = _personRepo.getAll()
      ..sort((a, b) => a.name.compareTo(b.name));
    emit(people);
  }

  PersonModel? byId(String? id) =>
      id == null ? null : state.where((p) => p.id == id).firstOrNull;

  Future<PersonModel> add(String name, {String? phone}) async {
    final person = PersonModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      phone: (phone?.trim().isEmpty ?? true) ? null : phone!.trim(),
      createdAt: DateTime.now(),
    );
    await _personRepo.add(person);
    load();
    return person;
  }

  Future<void> update(PersonModel person) async {
    await _personRepo.update(person.id, person);
    load();
  }

  /// Deletes the person; their loans stay but are unlinked.
  Future<void> delete(String id) async {
    for (final t in _transactionRepo.getAll()) {
      if (t.personId == id) {
        await _transactionRepo.update(t.id, t.copyWith(clearPersonId: true));
      }
    }
    await _personRepo.delete(id);
    load();
  }
}
