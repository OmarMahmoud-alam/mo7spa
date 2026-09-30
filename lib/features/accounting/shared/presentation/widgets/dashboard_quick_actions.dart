import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/screens/gameya_screen.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loans_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_quick_action_button.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          DashboardQuickActionButton(
            "القروض",
            Icons.account_balance_outlined,
            appColors.orange,
            TransactionType.getLoan,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoansScreen()),
              );
            },
          ),
          DashboardQuickActionButton(
            "صرف",
            Icons.arrow_upward_rounded,
            appColors.error,
            TransactionType.pay,
          ),
          DashboardQuickActionButton(
            "إيراد",
            Icons.arrow_downward_rounded,
            appColors.success,
            TransactionType.gain,
          ),
          DashboardQuickActionButton(
            "تحويل",
            Icons.swap_horiz_rounded,
            appColors.blue,
            TransactionType.accountTransfer,
          ),
          DashboardQuickActionButton(
            "الجمعيات",
            Icons.groups_rounded,
            appColors.purple,
            TransactionType.gameyaPayment,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MultiBlocProvider(
                    providers: [
                      BlocProvider(
                        create: (_) =>
                            locator<GameyaBloc>()..add(LoadGameyas()),
                      ),
                      BlocProvider.value(value: context.read<AccountsBloc>()),
                    ],
                    child: const GameyaScreen(),
                  ),
                ),
              ).then((value) {
                if (context.mounted) {
                  context.read<AccountsBloc>().add(LoadAccounts());
                  context.read<TransactionsBloc>().add(LoadTransactions());
                }
              });
            },
          ),
        ],
      ),
    );
  }
}
