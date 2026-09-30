part of 'gameya_bloc.dart';

sealed class GameyaEvent extends Equatable {
  const GameyaEvent();

  @override
  List<Object?> get props => [];
}

final class LoadGameyas extends GameyaEvent {
  const LoadGameyas();
}

final class AddGameya extends GameyaEvent {
  final GameyaModel gameya;

  const AddGameya(this.gameya);

  @override
  List<Object> get props => [gameya];
}

final class UpdateGameya extends GameyaEvent {
  final GameyaModel gameya;

  const UpdateGameya(this.gameya);

  @override
  List<Object> get props => [gameya];
}

final class DeleteGameya extends GameyaEvent {
  final String id;

  const DeleteGameya(this.id);

  @override
  List<Object> get props => [id];
}

final class PayGameyaMonth extends GameyaEvent {
  final String gameyaId;
  final DateTime paymentDate;
  final String accountId;

  const PayGameyaMonth({
    required this.gameyaId,
    required this.paymentDate,
    required this.accountId,
  });

  @override
  List<Object> get props => [gameyaId, paymentDate, accountId];
}

final class RecordGameyaIncome extends GameyaEvent {
  final String gameyaId;

  /// Flexible amount (can be more than the gameya total).
  final int amount;
  final DateTime receivedDate;
  final String accountId;

  const RecordGameyaIncome({
    required this.gameyaId,
    required this.amount,
    required this.receivedDate,
    required this.accountId,
  });

  @override
  List<Object> get props => [gameyaId, amount, receivedDate, accountId];
}
