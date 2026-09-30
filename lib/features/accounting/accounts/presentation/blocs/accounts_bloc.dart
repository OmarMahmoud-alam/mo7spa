import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';

part 'accounts_event.dart';
part 'accounts_state.dart';

class AccountsBloc extends Bloc<AccountsEvent, AccountsState> {
  final AccountRepository _accountRepo;
  final AccountingService _accountingService;
  final TransactionRepository _transactionRepo;
  final GameyaRepository _gameyaRepo;

  AccountsBloc({
    required AccountRepository accountRepo,
    required AccountingService accountingService,
    required TransactionRepository transactionRepo,
    required GameyaRepository gameyaRepo,
  }) : _accountRepo = accountRepo,
       _gameyaRepo = gameyaRepo,
       _transactionRepo = transactionRepo,
       _accountingService = accountingService,
       super(AccountsInitial()) {
    on<LoadAccounts>(_onLoadAccounts);
    on<CreateAccount>(_onCreateAccount);
    on<UpdateAccount>(_onUpdateAccount);
    on<DeleteAccount>(_onDeleteAccount);
  }

  Future<void> _onLoadAccounts(
    LoadAccounts event,
    Emitter<AccountsState> emit,
  ) async {
    emit(AccountsLoading());
    try {
      final accounts = _accountRepo.getAll();
      final balances = <String, int>{};
      for (var acc in accounts) {
        balances[acc.id] = _accountingService.getAccountBalance(acc.id);
      }
      emit(AccountsLoaded(accounts, balances));
    } catch (e) {
      emit(AccountsError(e.toString()));
    }
  }

  /// Returns all accounts straight from the repository (no state change).
  List<AccountModel> getAll() {
    final accounts = _accountRepo.getAll();
    return accounts;
  }

  Future<void> _onCreateAccount(
    CreateAccount event,
    Emitter<AccountsState> emit,
  ) async {
    try {
      await _accountRepo.add(event.account);
      add(LoadAccounts());
    } catch (e) {
      emit(AccountsError("Failed to create account: $e"));
    }
  }

  Future<void> _onUpdateAccount(
    UpdateAccount event,
    Emitter<AccountsState> emit,
  ) async {
    try {
      await _accountRepo.update(event.account.id, event.account);
      add(LoadAccounts());
    } catch (e) {
      emit(AccountsError("Failed to update account: $e"));
    }
  }

  Future<void> _onDeleteAccount(
    DeleteAccount event,
    Emitter<AccountsState> emit,
  ) async {
    try {
      // Cascade: remove every transaction touching the account (directly or
      // via splits) plus repayments linked to any removed loan.
      final all = _transactionRepo.getAll();
      final removed = all
          .where((t) => t.involvesAccount(event.id))
          .map((t) => t.id)
          .toSet();
      for (final t in all) {
        if (t.relatedTransactionId != null &&
            removed.contains(t.relatedTransactionId)) {
          removed.add(t.id);
        }
      }
      // Keep gameyas consistent: give back deleted income from the received
      // total, and drop the deleted account as their default account.
      final receivedRemoved = <String, int>{};
      for (final t in all) {
        if (removed.contains(t.id) &&
            t.type == TransactionType.gameyaIncome &&
            t.gameyaId != null) {
          receivedRemoved[t.gameyaId!] =
              (receivedRemoved[t.gameyaId!] ?? 0) + t.amount;
        }
      }
      for (final g in _gameyaRepo.getAll()) {
        final back = receivedRemoved[g.id] ?? 0;
        if (back == 0 && g.accountId != event.id) continue;
        final remaining = (g.receivedAmount ?? 0) - back;
        await _gameyaRepo.update(
          g.id,
          g.copyWith(
            clearAccountId: g.accountId == event.id,
            receivedAmount: remaining > 0 ? remaining : null,
            clearReceivedAmount: back > 0 && remaining <= 0,
          ),
        );
      }
      for (final id in removed) {
        await _transactionRepo.delete(id);
      }
      await _accountRepo.delete(event.id);
      add(LoadAccounts());
    } catch (e) {
      emit(AccountsError("Failed to delete account: $e"));
    }
  }
}
