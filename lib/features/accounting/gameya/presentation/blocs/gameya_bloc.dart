import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:uuid/uuid.dart';

part 'gameya_event.dart';
part 'gameya_state.dart';

class GameyaBloc extends Bloc<GameyaEvent, GameyaState> {
  final GameyaRepository _gameyaRepo;
  final TransactionRepository _transactionRepo;

  GameyaBloc({
    required GameyaRepository gameyaRepo,
    required TransactionRepository transactionRepo,
  }) : _gameyaRepo = gameyaRepo,
       _transactionRepo = transactionRepo,
       super(const GameyaInitial()) {
    on<LoadGameyas>(_onLoadGameyas);
    on<AddGameya>(_onAddGameya);
    on<UpdateGameya>(_onUpdateGameya);
    on<DeleteGameya>(_onDeleteGameya);
    on<PayGameyaMonth>(_onPayGameyaMonth);
    on<RecordGameyaIncome>(_onRecordGameyaIncome);
  }

  Future<void> _onLoadGameyas(
    LoadGameyas event,
    Emitter<GameyaState> emit,
  ) async {
    emit(const GameyaLoading());
    try {
      final gameyas = _gameyaRepo.getAll();
      final allTransactions = _transactionRepo.getAll();

      // Group payments by gameyaId
      final payments = <String, List<TransactionModel>>{};
      final paidMonthsCount = <String, int>{};

      for (var gameya in gameyas) {
        final gameyaPayments =
            allTransactions
                .where(
                  (t) =>
                      t.gameyaId == gameya.id &&
                      t.type == TransactionType.gameyaPayment,
                )
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date));

        payments[gameya.id] = gameyaPayments;
        paidMonthsCount[gameya.id] = gameyaPayments.length;
      }

      emit(
        GameyaLoaded(
          gameyas: gameyas,
          payments: payments,
          paidMonthsCount: paidMonthsCount,
        ),
      );
    } catch (e) {
      emit(GameyaError(e.toString()));
    }
  }

  /// Returns all gameyas straight from the repository (no state emitted).
  List<GameyaModel> getAll() {
    return _gameyaRepo.getAll();
  }

  Future<void> _onAddGameya(AddGameya event, Emitter<GameyaState> emit) async {
    try {
      await _gameyaRepo.add(event.gameya);
      add(const LoadGameyas());
    } catch (e) {
      emit(GameyaError(e.toString()));
    }
  }

  Future<void> _onUpdateGameya(
    UpdateGameya event,
    Emitter<GameyaState> emit,
  ) async {
    try {
      await _gameyaRepo.update(event.gameya.id, event.gameya);
      add(const LoadGameyas());
    } catch (e) {
      emit(GameyaError(e.toString()));
    }
  }

  Future<void> _onDeleteGameya(
    DeleteGameya event,
    Emitter<GameyaState> emit,
  ) async {
    try {
      // Also delete all related transactions
      final allTransactions = _transactionRepo.getAll();
      final relatedTransactions = allTransactions
          .where((t) => t.gameyaId == event.id)
          .toList();

      for (var t in relatedTransactions) {
        await _transactionRepo.delete(t.id);
      }

      await _gameyaRepo.delete(event.id);
      add(const LoadGameyas());
    } catch (e) {
      emit(GameyaError(e.toString()));
    }
  }

  Future<void> _onPayGameyaMonth(
    PayGameyaMonth event,
    Emitter<GameyaState> emit,
  ) async {
    try {
      final gameya = _gameyaRepo.get(event.gameyaId);
      if (gameya == null) {
        emit(const GameyaError('Gam\'eya not found'));
        return;
      }

      // Create a payment transaction
      final transaction = TransactionModel(
        id: const Uuid().v4(),
        type: TransactionType.gameyaPayment,
        amount: gameya.monthlyPayment,
        date: event.paymentDate,
        createdAt: DateTime.now(),
        fromAccountId: event.accountId,
        gameyaId: event.gameyaId,
        note: 'دفعة ${gameya.name}',
      );

      await _transactionRepo.add(transaction);
      add(const LoadGameyas());
    } catch (e) {
      emit(GameyaError(e.toString()));
    }
  }

  Future<void> _onRecordGameyaIncome(
    RecordGameyaIncome event,
    Emitter<GameyaState> emit,
  ) async {
    try {
      final gameya = _gameyaRepo.get(event.gameyaId);
      if (gameya == null) {
        emit(const GameyaError('Gam\'eya not found'));
        return;
      }

      // Create income transaction
      final transaction = TransactionModel(
        id: const Uuid().v4(),
        type: TransactionType.gameyaIncome,
        amount: event.amount,
        date: event.receivedDate,
        createdAt: DateTime.now(),
        toAccountId: event.accountId,
        gameyaId: event.gameyaId,
        note: 'استلام ${gameya.name}',
      );

      await _transactionRepo.add(transaction);

      // Update gameya with accumulated received amount
      final currentReceived = gameya.receivedAmount ?? 0;
      final newTotalReceived = currentReceived + event.amount;

      final updatedGameya = gameya.copyWith(receivedAmount: newTotalReceived);
      await _gameyaRepo.update(gameya.id, updatedGameya);

      add(const LoadGameyas());
    } catch (e) {
      emit(GameyaError(e.toString()));
    }
  }
}
