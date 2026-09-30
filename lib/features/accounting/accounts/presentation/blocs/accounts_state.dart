part of 'accounts_bloc.dart';

sealed class AccountsState extends Equatable {
  const AccountsState();
  @override
  List<Object?> get props => [];
}

final class AccountsInitial extends AccountsState {
  const AccountsInitial();
}

final class AccountsLoading extends AccountsState {
  const AccountsLoading();
}

final class AccountsLoaded extends AccountsState {
  final List<AccountModel> accounts;
  final Map<String, int> balances;

  const AccountsLoaded(this.accounts, this.balances);

  @override
  List<Object?> get props => [accounts, balances];
}

final class AccountsError extends AccountsState {
  final String message;
  const AccountsError(this.message);
  @override
  List<Object> get props => [message];
}
