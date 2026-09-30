import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/services/home_widget_service.dart';
import 'package:mo7spa/core/utils/locator.dart' as mo7spa_locator;
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:uuid/uuid.dart';

part 'transactions_event.dart';
part 'transactions_state.dart';

class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  final TransactionRepository _transactionRepo;

  TransactionsBloc({required TransactionRepository transactionRepo})
    : _transactionRepo = transactionRepo,
      super(const TransactionsInitial()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<AddTransaction>(_onAddTransaction);
    on<MergeLoans>(_onMergeLoans);
    on<AssignLoansToPerson>(_onAssignLoansToPerson);
  }

  Future<void> _onLoadTransactions(
    LoadTransactions event,
    Emitter<TransactionsState> emit,
  ) async {
    emit(const TransactionsLoading());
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
      add(const LoadTransactions());
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  Future<void> _onMergeLoans(
    MergeLoans event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      final allTransactions = _transactionRepo.getAll();
      final loansToMerge = allTransactions
          .where((t) => event.loanIds.contains(t.id))
          .toList();

      if (loansToMerge.isEmpty) return;

      int totalAmount = 0;
      int totalExpense = 0;
      List<TransactionSplit> combinedFromSplits = [];
      List<TransactionSplit> combinedToSplits = [];

      for (var loan in loansToMerge) {
        totalAmount += loan.amount;
        totalExpense += loan.expenseAmount;

        if (loan.type == TransactionType.giveLoan) {
          if (loan.fromSplits != null && loan.fromSplits!.isNotEmpty) {
            combinedFromSplits.addAll(loan.fromSplits!);
          } else if (loan.fromAccountId != null) {
            combinedFromSplits.add(
              TransactionSplit(
                accountId: loan.fromAccountId!,
                amount: loan.amount,
                expenseAmount: loan.expenseAmount,
              ),
            );
          }
        } else if (loan.type == TransactionType.getLoan) {
          if (loan.toSplits != null && loan.toSplits!.isNotEmpty) {
            combinedToSplits.addAll(loan.toSplits!);
          } else if (loan.toAccountId != null) {
            combinedToSplits.add(
              TransactionSplit(
                accountId: loan.toAccountId!,
                amount: loan.amount,
                expenseAmount: loan.expenseAmount,
              ),
            );
          }
        }
      }

      final newLoanId = const Uuid().v4();

      // We take the type of the first loan (assuming they are all the same type)
      final mergedLoan = TransactionModel(
        id: newLoanId,
        type: loansToMerge.first.type,
        amount: totalAmount,
        expenseAmount: totalExpense,
        date: DateTime.now(), // Create a new loan with today's date
        createdAt: DateTime.now(),
        loanTitle: event.newTitle,
        note: event.newNote,
        // We set fromSplits and toSplits to perfectly preserve the account distributions
        fromSplits: combinedFromSplits.isEmpty ? null : combinedFromSplits,
        toSplits: combinedToSplits.isEmpty ? null : combinedToSplits,
        // Keep the root fields for the first one as a fallback, though splits will override for balance
        fromAccountId: loansToMerge.first.fromAccountId,
        toAccountId: loansToMerge.first.toAccountId,
        poolId: loansToMerge.first.poolId,
        categoryId: loansToMerge.first.categoryId,
        subCategoryId: loansToMerge.first.subCategoryId,
        // Keep the person only when every merged loan is with the same one.
        personId: loansToMerge.map((l) => l.personId).toSet().length == 1
            ? loansToMerge.first.personId
            : null,
      );

      // Save the new merged loan
      await _transactionRepo.add(mergedLoan);

      // Find any repayments tied to the old loans and update them
      final repayments = allTransactions.where(
        (t) =>
            t.relatedTransactionId != null &&
            event.loanIds.contains(t.relatedTransactionId),
      );

      for (var repayment in repayments) {
        final updatedRepayment = repayment.copyWith(
          relatedTransactionId: newLoanId,
        );
        await _transactionRepo.update(updatedRepayment.id, updatedRepayment);
      }

      // Delete the old loans
      for (var loanId in event.loanIds) {
        await _transactionRepo.delete(loanId);
      }

      add(const LoadTransactions());
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  /// Links [AssignLoansToPerson.loanIds] (and their repayments) to a person,
  /// or unlinks them when personId is null.
  Future<void> _onAssignLoansToPerson(
    AssignLoansToPerson event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      final ids = event.loanIds.toSet();
      for (final t in _transactionRepo.getAll()) {
        if (ids.contains(t.id) || ids.contains(t.relatedTransactionId)) {
          await _transactionRepo.update(
            t.id,
            t.copyWith(
              personId: event.personId,
              clearPersonId: event.personId == null,
            ),
          );
        }
      }
      add(const LoadTransactions());
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }
}
