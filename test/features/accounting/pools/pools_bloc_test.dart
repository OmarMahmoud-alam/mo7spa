import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/data/repositories/pool_repository.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';

class MockPoolRepository extends Mock implements PoolRepository {}

class MockAccountingService extends Mock implements AccountingService {}

void main() {
  late MockPoolRepository repo;
  late MockAccountingService service;
  final pool = PoolModel(
    id: 'p1',
    name: 'Trip',
    amount: 1000,
    startDate: DateTime(2024, 1, 1),
  );

  setUp(() {
    repo = MockPoolRepository();
    service = MockAccountingService();
    when(() => repo.getAll()).thenReturn([pool]);
    when(() => service.getPoolBalance('p1')).thenReturn(400);
    when(() => repo.add(pool)).thenAnswer((_) async {});
    when(() => repo.update('p1', pool)).thenAnswer((_) async {});
    when(() => repo.delete('p1')).thenAnswer((_) async {});
  });

  PoolsBloc build() => PoolsBloc(poolRepo: repo, accountingService: service);

  blocTest<PoolsBloc, PoolsState>(
    'LoadPools emits Loading then Loaded with balances',
    build: build,
    act: (b) => b.add(LoadPools()),
    expect: () => [
      PoolsLoading(),
      PoolsLoaded([pool], const {'p1': 400}),
    ],
  );

  blocTest<PoolsBloc, PoolsState>(
    'LoadPools failure emits Error',
    setUp: () => when(() => repo.getAll()).thenThrow(Exception('x')),
    build: build,
    act: (b) => b.add(LoadPools()),
    expect: () => [PoolsLoading(), isA<PoolsError>()],
  );

  blocTest<PoolsBloc, PoolsState>(
    'AddPool adds then reloads',
    build: build,
    act: (b) => b.add(AddPool(pool)),
    expect: () => [PoolsLoading(), isA<PoolsLoaded>()],
    verify: (_) => verify(() => repo.add(pool)).called(1),
  );

  blocTest<PoolsBloc, PoolsState>(
    'UpdatePool updates then reloads',
    build: build,
    act: (b) => b.add(UpdatePool(pool)),
    expect: () => [PoolsLoading(), isA<PoolsLoaded>()],
    verify: (_) => verify(() => repo.update('p1', pool)).called(1),
  );

  blocTest<PoolsBloc, PoolsState>(
    'DeletePool deletes then reloads',
    build: build,
    act: (b) => b.add(const DeletePool('p1')),
    expect: () => [PoolsLoading(), isA<PoolsLoaded>()],
    verify: (_) => verify(() => repo.delete('p1')).called(1),
  );

  test('getAll returns repository pools', () {
    expect(build().getAll(), [pool]);
  });
}
