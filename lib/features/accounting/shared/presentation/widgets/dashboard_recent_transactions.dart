import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_details_sheet.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_card.dart';

class DashboardRecentTransactions extends StatelessWidget {
  const DashboardRecentTransactions({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TransactionsBloc, TransactionsState>(
      builder: (context, state) {
        if (state is TransactionsLoaded) {
          if (state.transactions.isEmpty) {
            return const _EmptyTransactions();
          }

          // Show max 5 recent transactions
          final recentTransactions = state.transactions.take(5).toList();

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentTransactions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final t = recentTransactions[index];
              return TransactionCard(
                transaction: t,
                onTap: () {
                  showTransactionDetails(
                    context,
                    t,
                    accounts: context.read<AccountsBloc>().getAll(),
                    categories: context.read<CategoriesBloc>().getAll(),
                    pools: context.read<PoolsBloc>().getAll(),
                  );
                },
              );
            },
          );
        }
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: "لا توجد معاملات حتى الآن",
        message: "ابدأ بإضافة معاملتك الأولى",
      ),
    );
  }
}
