import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/models/pool_card_actions.dart';

class PoolCard extends StatelessWidget {
  final PoolModel pool;
  final PoolCardActions actions;

  const PoolCard({super.key, required this.pool, required this.actions});

  VoidCallback get onTap => actions.onTap;
  VoidCallback get onDeposit => actions.onDeposit;
  VoidCallback get onWithdraw => actions.onWithdraw;
  VoidCallback get onEdit => actions.onEdit;
  VoidCallback get onDelete => actions.onDelete;

  int _currentAmount(BuildContext context) {
    final transactionsState = context.read<TransactionsBloc>().state;
    int currentAmount = 0;
    if (transactionsState is TransactionsLoaded) {
      for (var t in transactionsState.transactions) {
        if (t.poolId == pool.id) {
          if (t.type == TransactionType.accountToPoolTransfer) {
            currentAmount += t.amount;
          } else if (t.type == TransactionType.poolToAccountTransfer) {
            currentAmount -= t.amount;
          }
        }
      }
    }
    return currentAmount;
  }

  @override
  Widget build(BuildContext context) {
    final currentAmount = _currentAmount(context);
    final progress = pool.amount > 0
        ? (currentAmount / pool.amount).clamp(0.0, 1.0)
        : 0.0;
    final progressColor = pool.isFinished
        ? appColors.success
        : appColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: appColors.shadow.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(progressColor),
            if (pool.notes != null && pool.notes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                pool.notes!,
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 16),
            _progressBar(progress.toDouble(), progressColor),
            const SizedBox(height: 12),
            _amounts(currentAmount, progressColor),
            const SizedBox(height: 16),
            _actions(),
          ],
        ),
      ),
    );
  }

  Widget _header(Color progressColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                progressColor.withOpacity(0.15),
                progressColor.withOpacity(0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            pool.isFinished
                ? Icons.check_circle_outline
                : Icons.savings_outlined,
            color: progressColor,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pool.name,
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.textPrimary,
                  decoration: pool.isFinished
                      ? TextDecoration.lineThrough
                      : null,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('dd MMM yyyy', 'ar').format(pool.startDate),
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (pool.isFinished)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: appColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "مكتمل",
              style: TextStyles.font12BlackBold.copyWith(
                color: appColors.success,
              ),
            ),
          ),
      ],
    );
  }

  Widget _progressBar(double progress, Color progressColor) {
    return Container(
      height: 8,
      width: double.infinity,
      decoration: BoxDecoration(
        color: progressColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [progressColor, progressColor.withOpacity(0.7)],
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  Widget _amounts(int currentAmount, Color progressColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _amountColumn(
          CrossAxisAlignment.start,
          "الحالي",
          currentAmount,
          progressColor,
        ),
        _amountColumn(
          CrossAxisAlignment.end,
          "الهدف",
          pool.amount,
          appColors.textPrimary,
        ),
      ],
    );
  }

  Widget _amountColumn(
    CrossAxisAlignment alignment,
    String label,
    int amount,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        Text(
          "${MoneyFormat.decimal(amount / 100)} ج.م",
          style: TextStyles.font14BlackBold.copyWith(color: color),
        ),
      ],
    );
  }

  Widget _actions() {
    return Row(
      children: [
        Expanded(
          child: _PoolActionButton(
            icon: Icons.arrow_downward_rounded,
            label: "إيداع",
            color: appColors.success,
            onTap: onDeposit,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PoolActionButton(
            icon: Icons.arrow_upward_rounded,
            label: "سحب",
            color: appColors.orange,
            onTap: onWithdraw,
          ),
        ),
        const SizedBox(width: 8),
        _PoolIconButton(
          icon: Icons.edit_outlined,
          color: appColors.blue,
          onTap: onEdit,
        ),
        const SizedBox(width: 8),
        _PoolIconButton(
          icon: Icons.delete_outline_rounded,
          color: appColors.error,
          onTap: onDelete,
        ),
      ],
    );
  }
}

class _PoolActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PoolActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyles.font12BlackBold.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _PoolIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _PoolIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}
