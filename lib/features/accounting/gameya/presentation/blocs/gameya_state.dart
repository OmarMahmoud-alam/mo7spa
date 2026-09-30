part of 'gameya_bloc.dart';

sealed class GameyaState extends Equatable {
  const GameyaState();

  @override
  List<Object?> get props => [];
}

final class GameyaInitial extends GameyaState {
  const GameyaInitial();
}

final class GameyaLoading extends GameyaState {
  const GameyaLoading();
}

final class GameyaLoaded extends GameyaState {
  final List<GameyaModel> gameyas;

  /// gameyaId -> payments
  final Map<String, List<TransactionModel>> payments;

  /// gameyaId -> count of paid months
  final Map<String, int> paidMonthsCount;

  const GameyaLoaded({
    required this.gameyas,
    required this.payments,
    required this.paidMonthsCount,
  });

  @override
  List<Object> get props => [gameyas, payments, paidMonthsCount];
}

final class GameyaError extends GameyaState {
  final String message;

  const GameyaError(this.message);

  @override
  List<Object> get props => [message];
}
