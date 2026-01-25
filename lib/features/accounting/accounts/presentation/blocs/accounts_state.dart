import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';

abstract class AccountsState extends Equatable {
  const AccountsState();
  @override
  List<Object?> get props => [];
}

class AccountsInitial extends AccountsState {}

class AccountsLoading extends AccountsState {}

class AccountsLoaded extends AccountsState {
  final List<AccountModel> accounts;
  final Map<String, int> balances;

  const AccountsLoaded(this.accounts, this.balances);

  @override
  List<Object?> get props => [accounts, balances];
}

class AccountsError extends AccountsState {
  final String message;
  const AccountsError(this.message);
  @override
  List<Object> get props => [message];
}

abstract class AccountsEvent extends Equatable {
  const AccountsEvent();
  @override
  List<Object?> get props => [];
}

class LoadAccounts extends AccountsEvent {}

class CreateAccount extends AccountsEvent {
  final AccountModel account;
  const CreateAccount(this.account);
  @override
  List<Object> get props => [account];
}

class UpdateAccount extends AccountsEvent {
  final AccountModel account;
  const UpdateAccount(this.account);
  @override
  List<Object> get props => [account];
}

class DeleteAccount extends AccountsEvent {
  final String id;
  const DeleteAccount(this.id);
  @override
  List<Object> get props => [id];
}
