import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/data/repositories/pool_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';

// Events
abstract class PoolsEvent extends Equatable {
  const PoolsEvent();
  @override
  List<Object?> get props => [];
}

class LoadPools extends PoolsEvent {}

class AddPool extends PoolsEvent {
  final PoolModel pool;
  const AddPool(this.pool);
  @override
  List<Object> get props => [pool];
}

class UpdatePool extends PoolsEvent {
  final PoolModel pool;
  const UpdatePool(this.pool);
  @override
  List<Object> get props => [pool];
}

class DeletePool extends PoolsEvent {
  final String id;
  const DeletePool(this.id);
  @override
  List<Object> get props => [id];
}

// State
abstract class PoolsState extends Equatable {
  const PoolsState();
  @override
  List<Object?> get props => [];
}

class PoolsInitial extends PoolsState {}

class PoolsLoading extends PoolsState {}

class PoolsLoaded extends PoolsState {
  final List<PoolModel> pools;
  final Map<String, int> balances;
  const PoolsLoaded(this.pools, this.balances);
  @override
  List<Object> get props => [pools, balances];
}

class PoolsError extends PoolsState {
  final String message;
  const PoolsError(this.message);
  @override
  List<Object> get props => [message];
}

// Bloc
class PoolsBloc extends Bloc<PoolsEvent, PoolsState> {
  final PoolRepository _poolRepo;
  final AccountingService _accountingService;

  PoolsBloc({
    required PoolRepository poolRepo,
    required AccountingService accountingService,
  }) : _poolRepo = poolRepo,
       _accountingService = accountingService,
       super(PoolsInitial()) {
    on<LoadPools>(_onLoadPools);
    on<AddPool>(_onAddPool);
    on<UpdatePool>(_onUpdatePool);
    on<DeletePool>(_onDeletePool);
  }

  Future<void> _onLoadPools(LoadPools event, Emitter<PoolsState> emit) async {
    emit(PoolsLoading());
    try {
      final pools = _poolRepo.getAll();
      final balances = <String, int>{};
      for (var p in pools) {
        balances[p.id] = _accountingService.getPoolBalance(p.id);
      }
      emit(PoolsLoaded(pools, balances));
    } catch (e) {
      emit(PoolsError(e.toString()));
    }
  }

  List<PoolModel> getAll() {
    final pools = _poolRepo.getAll();
    return pools;
  }

  Future<void> _onAddPool(AddPool event, Emitter<PoolsState> emit) async {
    try {
      await _poolRepo.add(event.pool);
      add(LoadPools());
    } catch (e) {
      emit(PoolsError(e.toString()));
    }
  }

  Future<void> _onUpdatePool(UpdatePool event, Emitter<PoolsState> emit) async {
    try {
      await _poolRepo.update(event.pool.id, event.pool);
      add(LoadPools());
    } catch (e) {
      emit(PoolsError(e.toString()));
    }
  }

  Future<void> _onDeletePool(DeletePool event, Emitter<PoolsState> emit) async {
    try {
      await _poolRepo.delete(event.id);
      add(LoadPools());
    } catch (e) {
      emit(PoolsError(e.toString()));
    }
  }
}
