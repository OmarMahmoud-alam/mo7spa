import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/services/home_widget_service.dart';
import 'package:mo7spa/core/utils/locator.dart' as mo7spa_locator;
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/budgets/data/budget_alert_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:uuid/uuid.dart';

part 'transactions_event.dart';
part 'transactions_state.dart';

class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  final TransactionRepository _transactionRepo;
  final GameyaRepository? _gameyaRepo;
  final BudgetAlertService? _budgetAlerts;

  TransactionsBloc({
    required TransactionRepository transactionRepo,
    GameyaRepository? gameyaRepo,
    BudgetAlertService? budgetAlerts,
  }) : _transactionRepo = transactionRepo,
       _gameyaRepo = gameyaRepo,
       _budgetAlerts = budgetAlerts,
       super(const TransactionsInitial()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<AddTransaction>(_onAddTransaction);
    on<MergeLoans>(_onMergeLoans);
    on<AssignLoansToPerson>(_onAssignLoansToPerson);
    on<NetLoans>(_onNetLoans);
    on<UpdateTransaction>(_onUpdateTransaction);
    on<DeleteTransaction>(_onDeleteTransaction);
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
      // Warn (never block) once the expense is saved.
      await _budgetAlerts?.check(event.transaction);
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  Future<void> _onMergeLoans(
    MergeLoans event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      await _mergeLoans(event.loanIds, event.newTitle, event.newNote);
      add(const LoadTransactions());
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  /// Replaces [loanIds] with one loan (sum of amounts), re-linking repayments.
  /// Returns the new loan id, or null when nothing was merged.
  Future<String?> _mergeLoans(
    List<String> loanIds,
    String newTitle,
    String? newNote,
  ) async {
    {
      final allTransactions = _transactionRepo.getAll();
      final loansToMerge = allTransactions
          .where((t) => loanIds.contains(t.id))
          .toList();

      if (loansToMerge.isEmpty) return null;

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
        loanTitle: newTitle,
        note: newNote,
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
            loanIds.contains(t.relatedTransactionId),
      );

      for (var repayment in repayments) {
        final updatedRepayment = repayment.copyWith(
          relatedTransactionId: newLoanId,
        );
        await _transactionRepo.update(updatedRepayment.id, updatedRepayment);
      }

      // Delete the old loans
      for (var loanId in loanIds) {
        await _transactionRepo.delete(loanId);
      }

      return newLoanId;
    }
  }

  /// Settles what a person owes you against what you owe them (no cash moves),
  /// then merges whatever is left on the bigger side into one loan.
  Future<void> _onNetLoans(
    NetLoans event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      final all = _transactionRepo.getAll();
      int remaining(TransactionModel l) =>
          l.amount -
          all
              .where((t) => t.relatedTransactionId == l.id)
              .fold(0, (s, t) => s + t.amount);

      final selected =
          all
              .where(
                (t) =>
                    event.loanIds.contains(t.id) &&
                    (t.type == TransactionType.giveLoan ||
                        t.type == TransactionType.getLoan) &&
                    remaining(t) > 0,
              )
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
      final given = selected
          .where((t) => t.type == TransactionType.giveLoan)
          .toList();
      final taken = selected
          .where((t) => t.type == TransactionType.getLoan)
          .toList();
      final owedToMe = given.fold(0, (s, l) => s + remaining(l));
      final iOwe = taken.fold(0, (s, l) => s + remaining(l));
      final offset = owedToMe < iOwe ? owedToMe : iOwe;

      Future<void> apply(List<TransactionModel> loans) async {
        var left = offset;
        for (final loan in loans) {
          if (left <= 0) break;
          final take = remaining(loan) < left ? remaining(loan) : left;
          if (take <= 0) continue;
          await _transactionRepo.add(
            TransactionModel(
              id: const Uuid().v4(),
              type: TransactionType.loanOffset,
              amount: take,
              date: DateTime.now(),
              createdAt: DateTime.now(),
              relatedTransactionId: loan.id,
              personId: loan.personId,
              note: 'مقاصة',
            ),
          );
          left -= take;
        }
      }

      if (offset > 0) {
        await apply(given);
        await apply(taken);
      }

      // Whatever is still open on one side becomes a single loan.
      final leftover = (owedToMe >= iOwe ? given : taken)
          .where((l) => l.amount > 0)
          .map((l) => l.id)
          .toList();
      final stillOpen = _transactionRepo
          .getAll()
          .where((t) => leftover.contains(t.id))
          .length;
      if (stillOpen > 1) {
        // Fully offset loans stay listed as settled; only merge open ones.
        final fresh = _transactionRepo.getAll();
        final openIds = fresh
            .where(
              (t) =>
                  leftover.contains(t.id) &&
                  t.amount -
                          fresh
                              .where((r) => r.relatedTransactionId == t.id)
                              .fold(0, (s, r) => s + r.amount) >
                      0,
            )
            .map((t) => t.id)
            .toList();
        if (openIds.length > 1) {
          await _mergeLoans(openIds, event.title, event.note);
        }
      }

      add(const LoadTransactions());
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  Future<void> _onUpdateTransaction(
    UpdateTransaction event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      final old = _transactionRepo.get(event.transaction.id);
      await _transactionRepo.update(event.transaction.id, event.transaction);
      // A loan's person also applies to its repayments.
      if (old != null && old.personId != event.transaction.personId) {
        for (final t in _transactionRepo.getAll()) {
          if (t.relatedTransactionId == old.id) {
            await _transactionRepo.update(
              t.id,
              t.copyWith(
                personId: event.transaction.personId,
                clearPersonId: event.transaction.personId == null,
              ),
            );
          }
        }
      }
      // Keep a gameya's received total in step with its income transactions.
      if (old != null &&
          old.type == TransactionType.gameyaIncome &&
          old.gameyaId != null) {
        await _adjustGameyaReceived(
          old.gameyaId!,
          event.transaction.amount - old.amount,
        );
      }
      add(const LoadTransactions());
      await _budgetAlerts?.check(event.transaction);
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  Future<void> _onDeleteTransaction(
    DeleteTransaction event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      final all = _transactionRepo.getAll();
      final doomed = all
          .where((t) => t.id == event.id || t.relatedTransactionId == event.id)
          .toList();
      for (final t in doomed) {
        if (t.type == TransactionType.gameyaIncome && t.gameyaId != null) {
          await _adjustGameyaReceived(t.gameyaId!, -t.amount);
        }
        await _transactionRepo.delete(t.id);
      }
      add(const LoadTransactions());
    } catch (e) {
      emit(TransactionsError(e.toString()));
    }
  }

  Future<void> _adjustGameyaReceived(String gameyaId, int delta) async {
    final repo = _gameyaRepo;
    if (repo == null || delta == 0) return;
    final g = repo.get(gameyaId);
    if (g == null) return;
    final next = (g.receivedAmount ?? 0) + delta;
    await repo.update(
      g.id,
      g.copyWith(
        receivedAmount: next > 0 ? next : null,
        clearReceivedAmount: next <= 0,
      ),
    );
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
