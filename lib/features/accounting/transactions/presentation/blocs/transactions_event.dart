part of 'transactions_bloc.dart';

sealed class TransactionsEvent extends Equatable {
  const TransactionsEvent();

  @override
  List<Object?> get props => [];
}

final class LoadTransactions extends TransactionsEvent {
  const LoadTransactions();
}

final class AddTransaction extends TransactionsEvent {
  final TransactionModel transaction;

  const AddTransaction(this.transaction);

  @override
  List<Object> get props => [transaction];
}

final class MergeLoans extends TransactionsEvent {
  final List<String> loanIds;
  final String newTitle;
  final String? newNote;

  const MergeLoans({
    required this.loanIds,
    required this.newTitle,
    this.newNote,
  });

  @override
  List<Object?> get props => [loanIds, newTitle, newNote];
}

final class AssignLoansToPerson extends TransactionsEvent {
  final List<String> loanIds;
  final String? personId;

  const AssignLoansToPerson({required this.loanIds, required this.personId});

  @override
  List<Object?> get props => [loanIds, personId];
}

/// Nets a person's selected open loans against each other (see the bloc).
final class NetLoans extends TransactionsEvent {
  final List<String> loanIds;
  final String title;
  final String? note;

  const NetLoans({required this.loanIds, required this.title, this.note});

  @override
  List<Object?> get props => [loanIds, title, note];
}

/// Replaces the stored transaction that has the same id.
final class UpdateTransaction extends TransactionsEvent {
  final TransactionModel transaction;

  const UpdateTransaction(this.transaction);

  @override
  List<Object> get props => [transaction];
}

/// Deletes a transaction plus anything linked to it (repayments, offsets).
final class DeleteTransaction extends TransactionsEvent {
  final String id;

  const DeleteTransaction(this.id);

  @override
  List<Object> get props => [id];
}
