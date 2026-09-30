part of 'accounts_bloc.dart';

sealed class AccountsEvent extends Equatable {
  const AccountsEvent();
  @override
  List<Object?> get props => [];
}

final class LoadAccounts extends AccountsEvent {
  const LoadAccounts();
}

final class CreateAccount extends AccountsEvent {
  final AccountModel account;
  const CreateAccount(this.account);
  @override
  List<Object> get props => [account];
}

final class UpdateAccount extends AccountsEvent {
  final AccountModel account;
  const UpdateAccount(this.account);
  @override
  List<Object> get props => [account];
}

final class DeleteAccount extends AccountsEvent {
  final String id;
  const DeleteAccount(this.id);
  @override
  List<Object> get props => [id];
}
