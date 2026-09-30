import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';

class MockAccountRepository extends Mock implements AccountRepository {}

class MockAccountingService extends Mock implements AccountingService {}

void main() {
  late MockAccountRepository repo;
  late MockAccountingService service;
  final acc = AccountModel(
    id: 'a1',
    name: 'Cash',
    initialBalance: 100,
    currency: 'EGP',
    createdAt: DateTime(2024, 1, 1),
  );

  setUp(() {
    repo = MockAccountRepository();
    service = MockAccountingService();
    when(() => repo.getAll()).thenReturn([acc]);
    when(() => service.getAccountBalance('a1')).thenReturn(250);
    when(() => repo.add(acc)).thenAnswer((_) async {});
    when(() => repo.update('a1', acc)).thenAnswer((_) async {});
    when(() => repo.delete('a1')).thenAnswer((_) async {});
  });

  AccountsBloc build() =>
      AccountsBloc(accountRepo: repo, accountingService: service);

  blocTest<AccountsBloc, AccountsState>(
    'LoadAccounts emits Loading then Loaded with balances',
    build: build,
    act: (b) => b.add(LoadAccounts()),
    expect: () => [
      AccountsLoading(),
      AccountsLoaded([acc], const {'a1': 250}),
    ],
  );

  blocTest<AccountsBloc, AccountsState>(
    'LoadAccounts failure emits Error',
    setUp: () => when(() => repo.getAll()).thenThrow(Exception('x')),
    build: build,
    act: (b) => b.add(LoadAccounts()),
    expect: () => [AccountsLoading(), isA<AccountsError>()],
  );

  blocTest<AccountsBloc, AccountsState>(
    'CreateAccount adds to repo then reloads',
    build: build,
    act: (b) => b.add(CreateAccount(acc)),
    expect: () => [AccountsLoading(), isA<AccountsLoaded>()],
    verify: (_) => verify(() => repo.add(acc)).called(1),
  );

  blocTest<AccountsBloc, AccountsState>(
    'UpdateAccount updates repo then reloads',
    build: build,
    act: (b) => b.add(UpdateAccount(acc)),
    expect: () => [AccountsLoading(), isA<AccountsLoaded>()],
    verify: (_) => verify(() => repo.update('a1', acc)).called(1),
  );

  blocTest<AccountsBloc, AccountsState>(
    'DeleteAccount deletes from repo then reloads',
    build: build,
    act: (b) => b.add(const DeleteAccount('a1')),
    expect: () => [AccountsLoading(), isA<AccountsLoaded>()],
    verify: (_) => verify(() => repo.delete('a1')).called(1),
  );

  blocTest<AccountsBloc, AccountsState>(
    'CreateAccount failure emits Error with prefix',
    setUp: () => when(() => repo.add(acc)).thenThrow(Exception('x')),
    build: build,
    act: (b) => b.add(CreateAccount(acc)),
    expect: () => [isA<AccountsError>()],
    verify: (b) => expect(
      (b.state as AccountsError).message,
      startsWith('Failed to create account:'),
    ),
  );

  test('getAll returns repository accounts', () {
    expect(build().getAll(), [acc]);
  });
}
