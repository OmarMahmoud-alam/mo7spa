import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

Future<void> showPoolTransactionsSheet(BuildContext context, PoolModel pool) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: BlocBuilder<TransactionsBloc, TransactionsState>(
        builder: (context, state) {
          List<TransactionModel> poolTransactions = [];
          if (state is TransactionsLoaded) {
            poolTransactions = state.transactions
                .where((t) => t.poolId == pool.id)
                .toList();
          }
          return Column(
            children: [
              _SheetHeader(
                poolName: pool.name,
                onClose: () => Navigator.pop(ctx),
              ),
              Divider(height: 1, color: appColors.border),
              Expanded(
                child: poolTransactions.isEmpty
                    ? const _EmptyTransactions()
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: poolTransactions.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) =>
                            _PoolTransactionTile(trx: poolTransactions[index]),
                      ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _SheetHeader extends StatelessWidget {
  final String poolName;
  final VoidCallback onClose;

  const _SheetHeader({required this.poolName, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: appColors.grey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "معاملات '$poolName'",
                  style: TextStyles.font18BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, color: appColors.textSecondary),
                onPressed: onClose,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 48,
            color: appColors.textSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            "لا توجد معاملات لهذا الصندوق",
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PoolTransactionTile extends StatelessWidget {
  final TransactionModel trx;

  const _PoolTransactionTile({required this.trx});

  @override
  Widget build(BuildContext context) {
    final isPayment = trx.type == TransactionType.accountToPoolTransfer;
    final color = isPayment ? appColors.success : appColors.orange;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isPayment
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPayment ? "إيداع" : "سحب",
                  style: TextStyles.font14BlackBold.copyWith(color: color),
                ),
                Text(
                  DateFormat('dd/MM/yyyy').format(trx.date),
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            "${isPayment ? '+' : '-'}${MoneyFormat.decimal(trx.amount / 100)}",
            style: TextStyles.font14BlackBold.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
