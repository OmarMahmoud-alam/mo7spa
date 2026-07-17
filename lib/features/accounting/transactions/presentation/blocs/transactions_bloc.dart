import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';

import 'package:flutter/foundation.dart';
import 'package:mo7spa/core/utils/locator.dart' as mo7spa_locator;
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/core/services/home_widget_service.dart';

// Events
abstract class TransactionsEvent extends Equatable {
  const TransactionsEvent();
  @override
  List<Object?> get props => [];
}

class LoadTransactions extends TransactionsEvent {}

class AddTransaction extends TransactionsEvent {
  final TransactionModel transaction;
  const AddTransaction(this.transaction);
  @override
  List<Object> get props => [transaction];
}
// Delete/Update omitted for brevity but should exist

// State
abstract class TransactionsState extends Equatable {
  const TransactionsState();
  @override
  List<Object?> get props => [];
}

class TransactionsInitial extends TransactionsState {}

class TransactionsLoading extends TransactionsState {}

class TransactionsLoaded extends TransactionsState {
  final List<TransactionModel> transactions;
  const TransactionsLoaded(this.transactions);
  @override
  List<Object> get props => [transactions];
}

class TransactionsError extends TransactionsState {
  final String message;
  const TransactionsError(this.message);
  @override
  List<Object> get props => [message];
}

// Bloc
class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  final TransactionRepository _transactionRepo;

  TransactionsBloc({required TransactionRepository transactionRepo})
    : _transactionRepo = transactionRepo,
      super(TransactionsInitial()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<AddTransaction>(_onAddTransaction);
  }

  Future<void> _onLoadTransactions(
    LoadTransactions event,
    Emitter<TransactionsState> emit,
  ) async {
    emit(TransactionsLoading());
    try {
      final transactions = _transactionRepo.getAll();
      // Sort by date desc
      transactions.sort((a, b) => b.date.compareTo(a.date));
      emit(TransactionsLoaded(transactions));

      // Update the home widget with the new total balance
      try {
        final accountingService = mo7spa_locator.locator<AccountingService>();
        final totalBalance = accountingService.getTotalBalance();
        await HomeWidgetService.updateBalanceWidget(totalBalance);
      } catch (e) {
        debugPrint('Error updating home widget: $e');
      }
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  Future<void> _onAddTransaction(
    AddTransaction event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      await _transactionRepo.add(event.transaction);
      add(LoadTransactions());
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }
}
