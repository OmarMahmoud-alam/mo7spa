part of 'pools_bloc.dart';

sealed class PoolsEvent extends Equatable {
  const PoolsEvent();
  @override
  List<Object?> get props => [];
}

final class LoadPools extends PoolsEvent {
  const LoadPools();
}

final class AddPool extends PoolsEvent {
  final PoolModel pool;
  const AddPool(this.pool);
  @override
  List<Object> get props => [pool];
}

final class UpdatePool extends PoolsEvent {
  final PoolModel pool;
  const UpdatePool(this.pool);
  @override
  List<Object> get props => [pool];
}

final class DeletePool extends PoolsEvent {
  final String id;
  const DeletePool(this.id);
  @override
  List<Object> get props => [id];
}
