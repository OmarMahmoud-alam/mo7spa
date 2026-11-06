import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/screens/accounts_screen.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/screens/analysis_screen.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/screens/gameya_screen.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loans_screen.dart';
import 'package:mo7spa/features/accounting/people/presentation/screens/people_screen.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:mo7spa/features/budgets/presentation/screens/budgets_screen.dart';

/// Opens the main feature screens with the blocs they expect, so the
/// dashboard, the "more" tab and other entry points share one wiring.
class AppNavigator {
  AppNavigator._();

  /// Returns the saved transaction (null when the form was closed).
  static Future<TransactionModel?> transactionForm(
    BuildContext context,
    TransactionType type, {
    TransactionModel? draft,
  }) {
    // App links (home widget) open this above the dashboard, where no
    // PoolsBloc is provided; give the form its own then.
    PoolsBloc? pools;
    try {
      pools = context.read<PoolsBloc>();
    } on ProviderNotFoundException {
      pools = null;
    }
    return Navigator.push<TransactionModel>(
      context,
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<AccountsBloc>()),
            BlocProvider.value(value: context.read<TransactionsBloc>()),
            BlocProvider.value(value: context.read<CategoriesBloc>()),
            if (pools != null)
              BlocProvider.value(value: pools)
            else
              BlocProvider(
                create: (_) => locator<PoolsBloc>()..add(const LoadPools()),
              ),
          ],
          child: TransactionFormScreen(initialType: type, draft: draft),
        ),
      ),
    );
  }

  static Future<void> accounts(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const AccountsScreen()),
  );

  static Future<void> loans(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LoansScreen()),
  );

  static Future<void> people(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const PeopleScreen()),
  );

  static Future<void> budgets(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const BudgetsScreen()),
  );

  static Future<void> analysis(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) => locator<AnalysisBloc>(),
        child: const AnalysisScreen(),
      ),
    ),
  );

  static Future<void> gameya(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => locator<GameyaBloc>()..add(LoadGameyas()),
            ),
            BlocProvider.value(value: context.read<AccountsBloc>()),
          ],
          child: const GameyaScreen(),
        ),
      ),
    );
    if (context.mounted) {
      context.read<AccountsBloc>().add(LoadAccounts());
      context.read<TransactionsBloc>().add(LoadTransactions());
    }
  }
}
