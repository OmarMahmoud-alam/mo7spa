import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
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

          // Latest 6, grouped by day.
          final recent = state.transactions.take(6);
          final days = <DateTime, List<TransactionModel>>{};
          for (final t in recent) {
            days
                .putIfAbsent(
                  DateTime(t.date.year, t.date.month, t.date.day),
                  () => [],
                )
                .add(t);
          }

          void open(TransactionModel t) => showTransactionDetails(
            context,
            t,
            accounts: context.read<AccountsBloc>().getAll(),
            categories: context.read<CategoriesBloc>().getAll(),
            pools: context.read<PoolsBloc>().getAll(),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final day in days.entries) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 4,
                    bottom: 6,
                    top: 2,
                  ),
                  child: Text(
                    _dayLabel(day.key),
                    style: TextStyles.font12BlackBold.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ),
                TransactionGroupCard(transactions: day.value, onTap: open),
                const SizedBox(height: 12),
              ],
            ],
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

String _dayLabel(DateTime day) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'النهارده';
  if (diff == 1) return 'امبارح';
  return DateFormat(
    day.year == now.year ? 'EEEE، d MMMM' : 'd MMMM y',
    'ar',
  ).format(day);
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
