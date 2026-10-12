import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/style/app_theme_data.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/amount_text.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

/// Hero card: total balance plus this month's income and spending.
class DashboardTotalBalanceCard extends StatelessWidget {
  const DashboardTotalBalanceCard({super.key});

  static const _income = {TransactionType.gain, TransactionType.gameyaIncome};
  static const _expense = {TransactionType.pay, TransactionType.gameyaPayment};

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountsBloc>().state;
    final txState = context.watch<TransactionsBloc>().state;

    var total = 0;
    var accountsCount = 0;
    if (accounts is AccountsLoaded) {
      total = accounts.balances.values.fold(0, (sum, v) => sum + v);
      accountsCount = accounts.balances.length;
    }

    final now = DateTime.now();
    var income = 0;
    var expense = 0;
    if (txState is TransactionsLoaded) {
      for (final t in txState.transactions) {
        if (t.date.year != now.year || t.date.month != now.month) continue;
        if (_income.contains(t.type)) income += t.amount;
        if (_expense.contains(t.type)) expense += t.amount + t.expenseAmount;
      }
    }
    final month = DateFormat('MMMM', 'ar').format(now);
    final soft = Colors.white.withValues(alpha: 0.72);

    return Material(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: brandGradient,
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
        ),
        child: InkWell(
          onTap: () => AppNavigator.accounts(context),
          child: Stack(
            children: [
              const PositionedDirectional(
                end: -50,
                top: -60,
                child: _Ring(size: 180),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "إجمالي الرصيد",
                          style: TextStyles.font14BlackMedium.copyWith(
                            color: soft,
                          ),
                        ),
                        const Spacer(),
                        _Pill(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                accountsCount == 0
                                    ? "الحسابات"
                                    : "$accountsCount حسابات",
                                style: TextStyles.font12BlackBold.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_left_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: AmountText(
                        total,
                        sign: total < 0 ? '-' : '',
                        size: 38,
                        color: Colors.white,
                        currencyColor: soft,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _MonthStat(
                            icon: Icons.south_west_rounded,
                            label: "دخل $month",
                            amount: income,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MonthStat(
                            icon: Icons.north_east_rounded,
                            label: "صرف $month",
                            amount: expense,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final int amount;

  const _MonthStat({
    required this.icon,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: AmountText(
                    amount,
                    size: 15,
                    color: Colors.white,
                    currencyColor: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final Widget child;
  const _Pill({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 5, 6, 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

class _Ring extends StatelessWidget {
  final double size;
  const _Ring({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 26,
        ),
      ),
    );
  }
}
