import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/app_theme_data.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/amount_text.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

/// Hero: total balance on a plain surface, with this month's money in vs out
/// as one proportional bar underneath.
class DashboardTotalBalanceCard extends StatelessWidget {
  const DashboardTotalBalanceCard({super.key});

  static const _income = {TransactionType.gain, TransactionType.gameyaIncome};
  static const _expense = {TransactionType.pay, TransactionType.gameyaPayment};

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountsBloc>().state;
    var total = 0;
    var accountsCount = 0;
    if (accounts is AccountsLoaded) {
      total = accounts.balances.values.fold(0, (sum, v) => sum + v);
      accountsCount = accounts.balances.length;
    }

    final txs = context.watch<TransactionsBloc>().state;
    final now = DateTime.now();
    var income = 0;
    var expense = 0;
    if (txs is TransactionsLoaded) {
      for (final t in txs.transactions) {
        if (t.date.year != now.year || t.date.month != now.month) continue;
        if (_income.contains(t.type)) income += t.amount;
        if (_expense.contains(t.type)) expense += t.amount + t.expenseAmount;
      }
    }
    final month = DateFormat('MMMM', 'ar').format(now);

    return AppCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "إجمالي الرصيد",
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => AppNavigator.accounts(context),
                style: TextButton.styleFrom(
                  foregroundColor: appColors.primary,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(LucideIcons.chevronLeft, size: 16),
                label: Text(
                  accountsCount == 0 ? "الحسابات" : "$accountsCount حسابات",
                  style: TextStyles.font12BlackBold.copyWith(
                    color: appColors.primary,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: AmountText(
              total,
              sign: total < 0 ? '-' : '',
              size: 40,
              color: total < 0 ? appColors.error : appColors.textPrimary,
              currencyColor: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: () => AppNavigator.analysis(context),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Column(
              children: [
                _FlowBar(income: income, expense: expense),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _FlowFigure(
                        label: "دخل $month",
                        amount: income,
                        color: appColors.success,
                        icon: LucideIcons.arrowDownLeft,
                      ),
                    ),
                    Expanded(
                      child: _FlowFigure(
                        label: "صرف $month",
                        amount: expense,
                        color: appColors.error,
                        icon: LucideIcons.arrowUpRight,
                        end: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Income vs spending as two segments of one track.
class _FlowBar extends StatelessWidget {
  final int income;
  final int expense;
  const _FlowBar({required this.income, required this.expense});

  @override
  Widget build(BuildContext context) {
    final empty = income == 0 && expense == 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: double.infinity,
        height: 8,
        child: empty
            ? ColoredBox(color: appColors.border)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (income > 0)
                    Expanded(
                      flex: income,
                      child: ColoredBox(color: appColors.success),
                    ),
                  if (income > 0 && expense > 0) const SizedBox(width: 3),
                  if (expense > 0)
                    Expanded(
                      flex: expense,
                      child: ColoredBox(color: appColors.error),
                    ),
                ],
              ),
      ),
    );
  }
}

class _FlowFigure extends StatelessWidget {
  final String label;
  final int amount;
  final Color color;
  final IconData icon;
  final bool end;

  const _FlowFigure({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.end = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 13, color: color),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.font12BlackLight.copyWith(
                color: appColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(fit: BoxFit.scaleDown, child: AmountText(amount, size: 17)),
      ],
    );
  }
}
