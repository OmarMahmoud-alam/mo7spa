import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';

part 'accounts_event.dart';
part 'accounts_state.dart';

class AccountsBloc extends Bloc<AccountsEvent, AccountsState> {
  final AccountRepository _accountRepo;
  final AccountingService _accountingService;

  AccountsBloc({
    required AccountRepository accountRepo,
    required AccountingService accountingService,
  }) : _accountRepo = accountRepo,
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
      // TODO: Check for existing transactions before deleting?
      // Or handle cascade delete. For now, just delete account.
      await _accountRepo.delete(event.id);
      add(LoadAccounts());
    } catch (e) {
      emit(AccountsError("Failed to delete account: $e"));
    }
  }
}
