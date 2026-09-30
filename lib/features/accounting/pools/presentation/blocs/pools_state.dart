part of 'pools_bloc.dart';

sealed class PoolsState extends Equatable {
  const PoolsState();
  @override
  List<Object?> get props => [];
}

final class PoolsInitial extends PoolsState {
  const PoolsInitial();
}

final class PoolsLoading extends PoolsState {
  const PoolsLoading();
}

final class PoolsLoaded extends PoolsState {
  final List<PoolModel> pools;
  final Map<String, int> balances;
  const PoolsLoaded(this.pools, this.balances);
  @override
  List<Object> get props => [pools, balances];
}

final class PoolsError extends PoolsState {
  final String message;
  const PoolsError(this.message);
  @override
  List<Object> get props => [message];
}
