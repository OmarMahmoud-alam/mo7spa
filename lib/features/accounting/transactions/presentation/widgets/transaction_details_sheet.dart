import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/utils/transaction_type_extension.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

void showTransactionDetails(
  BuildContext context,
  TransactionModel trx, {
  List<AccountModel> accounts = const [],
  List<PoolModel> pools = const [],
  List<CategoryModel> categories = const [],
}) {
  // Helper function to get account name by ID
  String getAccountName(String? id) {
    if (id == null || id.isEmpty) return '';
    final account = accounts.where((a) => a.id == id).firstOrNull;
    return account?.name ?? id;
  }

  // Helper function to get pool name by ID
  String getPoolName(String? id) {
    if (id == null || id.isEmpty) return '';
    final pool = pools.where((p) => p.id == id).firstOrNull;
    return pool?.name ?? id;
  }

  // Helper function to get category name by ID
  String getCategoryName(String? id) {
    if (id == null || id.isEmpty) return '';
    final category = categories.where((c) => c.id == id).firstOrNull;
    return category?.name ?? id;
  }

  // Helper function to get subcategory name by ID
  String getSubcategoryName(String? categoryId, String? subId) {
    if (categoryId == null || subId == null || subId.isEmpty) return '';
    final category = categories.where((c) => c.id == categoryId).firstOrNull;
    if (category == null) return subId;
    final sub = category.subCategories.where((s) => s.id == subId).firstOrNull;
    return sub?.name ?? subId;
  }

  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  // Determine transaction color based on type
  Color getTypeColor() {
    switch (trx.type) {
      case TransactionType.gain:
        return Colors.green;
      case TransactionType.pay:
        return Colors.red;
      case TransactionType.accountTransfer:
        return Colors.blue;
      case TransactionType.giveLoan:
      case TransactionType.getLoan:
        return Colors.orange;
      case TransactionType.repayLoan:
      case TransactionType.collectLoan:
        return Colors.teal;
      case TransactionType.accountToPoolTransfer:
      case TransactionType.poolToAccountTransfer:
        return Colors.purple;
      case TransactionType.gameyaPayment:
        return Colors.deepOrange;
      case TransactionType.gameyaIncome:
        return Colors.green;
      case TransactionType.loanOffset:
        return Colors.indigo;
    }
  }

  // Format transaction type for display
  String getTypeDisplayName() {
    switch (trx.type) {
      case TransactionType.gain:
        return 'دخل';
      case TransactionType.pay:
        return 'مصروف';
      case TransactionType.accountTransfer:
        return 'تحويل';
      case TransactionType.giveLoan:
        return 'قرض معطى';
      case TransactionType.getLoan:
        return 'قرض مأخوذ';
      case TransactionType.repayLoan:
        return 'سداد قرض';
      case TransactionType.collectLoan:
        return 'تحصيل قرض';
      case TransactionType.accountToPoolTransfer:
        return 'تحويل للجمعيه';
      case TransactionType.poolToAccountTransfer:
        return 'سحب من الجمعيه';
      case TransactionType.gameyaPayment:
        return 'دفعة جمعية';
      case TransactionType.gameyaIncome:
        return 'استلام جمعية';
      case TransactionType.loanOffset:
        return 'مقاصة قروض';
    }
  }

  IconData getTypeIcon() {
    switch (trx.type) {
      case TransactionType.gain:
        return Icons.arrow_downward_rounded;
      case TransactionType.pay:
        return Icons.arrow_upward_rounded;
      case TransactionType.accountTransfer:
        return Icons.swap_horiz_rounded;
      case TransactionType.giveLoan:
        return Icons.call_made_rounded;
      case TransactionType.getLoan:
        return Icons.call_received_rounded;
      case TransactionType.repayLoan:
      case TransactionType.collectLoan:
        return Icons.payments_rounded;
      case TransactionType.accountToPoolTransfer:
        return Icons.savings_rounded;
      case TransactionType.poolToAccountTransfer:
        return Icons.account_balance_wallet_rounded;
      case TransactionType.gameyaPayment:
        return Icons.groups_rounded;
      case TransactionType.gameyaIncome:
        return Icons.celebration_rounded;
      case TransactionType.loanOffset:
        return Icons.compare_arrows_rounded;
    }
  }

  final typeColor = getTypeColor();
  final dateFormat = DateFormat('yyyy/MM/dd - hh:mm a', 'ar');

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Container(
                    height: 4,
                    width: 40,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: colorScheme.onSurface.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Header with icon and amount
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          typeColor.withOpacity(0.15),
                          typeColor.withOpacity(0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: typeColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        // Type icon
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: typeColor.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            getTypeIcon(),
                            color: typeColor,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Type label
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: typeColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            getTypeDisplayName(),
                            style: TextStyle(
                              color: typeColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Amount
                        Text(
                          '${(trx.amount / 100).toStringAsFixed(2)} ج.م',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: typeColor,
                          ),
                        ),

                        // Date
                        const SizedBox(height: 8),
                        Text(
                          dateFormat.format(trx.date),
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Details section
                  Container(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withOpacity(
                        0.3,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        if (trx.fromAccountId != null &&
                            trx.fromAccountId!.isNotEmpty)
                          _buildDetailTile(
                            context,
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'من حساب',
                            value: getAccountName(trx.fromAccountId),
                          ),
                        if (trx.toAccountId != null &&
                            trx.toAccountId!.isNotEmpty)
                          _buildDetailTile(
                            context,
                            icon: Icons.account_balance_wallet,
                            label: 'إلى حساب',
                            value: getAccountName(trx.toAccountId),
                          ),
                        if (trx.poolId != null && trx.poolId!.isNotEmpty)
                          _buildDetailTile(
                            context,
                            icon: Icons.savings_outlined,
                            label: 'الجمعية',
                            value: getPoolName(trx.poolId),
                          ),
                        if (trx.categoryId != null &&
                            trx.categoryId!.isNotEmpty)
                          _buildDetailTile(
                            context,
                            icon: Icons.category_outlined,
                            label: 'التصنيف',
                            value: getCategoryName(trx.categoryId),
                          ),
                        if (trx.subCategoryId != null &&
                            trx.subCategoryId!.isNotEmpty)
                          _buildDetailTile(
                            context,
                            icon: Icons.subdirectory_arrow_right,
                            label: 'التصنيف الفرعي',
                            value: getSubcategoryName(
                              trx.categoryId,
                              trx.subCategoryId,
                            ),
                          ),
                        if (trx.note != null && trx.note!.isNotEmpty)
                          _buildDetailTile(
                            context,
                            icon: Icons.notes_rounded,
                            label: 'ملاحظة',
                            value: trx.note!,
                          ),
                        if (trx.expenseAmount > 0)
                          _buildDetailTile(
                            context,
                            icon: Icons.price_change_outlined,
                            label: 'تكاليف إضافية',
                            value:
                                '${(trx.expenseAmount / 100).toStringAsFixed(2)} ج.م',
                          ),
                        if (trx.relatedTransactionId != null &&
                            trx.relatedTransactionId!.isNotEmpty)
                          _buildDetailTile(
                            context,
                            icon: Icons.link_rounded,
                            label: 'معاملة مرتبطة',
                            value: trx.relatedTransactionId!,
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Edit / delete
                  Row(
                    children: [
                      if (isTransactionEditable(trx)) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('تعديل'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TransactionFormScreen(
                                    initialTransaction: trx,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: appColors.error,
                          ),
                          label: Text(
                            'حذف',
                            style: TextStyle(color: appColors.error),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(
                              color: appColors.error.withOpacity(0.5),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            final ok = await confirmDeleteTransaction(
                              sheetContext,
                              trx,
                            );
                            if (ok == true && sheetContext.mounted) {
                              context.read<TransactionsBloc>().add(
                                DeleteTransaction(trx.id),
                              );
                              Navigator.pop(sheetContext);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Close button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.pop(sheetContext),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'إغلاق',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

Widget _buildDetailTile(
  BuildContext context, {
  required IconData icon,
  required String label,
  required String value,
}) {
  final colorScheme = Theme.of(context).colorScheme;

  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Types the transaction form can edit. Pool / gameya / offset transactions
/// and loans merged from several accounts can only be deleted.
bool isTransactionEditable(TransactionModel t) {
  const editable = {
    TransactionType.pay,
    TransactionType.gain,
    TransactionType.accountTransfer,
    TransactionType.getLoan,
    TransactionType.giveLoan,
    TransactionType.repayLoan,
    TransactionType.collectLoan,
  };
  if (!editable.contains(t.type)) return false;
  final hasSplits =
      (t.fromSplits?.isNotEmpty ?? false) || (t.toSplits?.isNotEmpty ?? false);
  return !hasSplits || t.type.allowsSplit;
}

/// Asks before deleting [trx]; mentions what goes with it (repayments, offsets).
Future<bool?> confirmDeleteTransaction(
  BuildContext context,
  TransactionModel trx,
) {
  final state = context.read<TransactionsBloc>().state;
  final linked = state is TransactionsLoaded
      ? state.transactions.where((t) => t.relatedTransactionId == trx.id).length
      : 0;
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('حذف المعاملة'),
      content: Text(
        linked > 0
            ? 'سيتم حذف هذه المعاملة و$linked معاملة مرتبطة بها (سدادات أو مقاصات). لا يمكن التراجع.'
            : 'هل أنت متأكد من حذف هذه المعاملة؟ لا يمكن التراجع.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text('حذف', style: TextStyle(color: appColors.error)),
        ),
      ],
    ),
  );
}
