import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_state.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:intl/intl.dart';

class PoolsScreen extends StatefulWidget {
  const PoolsScreen({super.key});

  @override
  State<PoolsScreen> createState() => _PoolsScreenState();
}

class _PoolsScreenState extends State<PoolsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<PoolsBloc>().add(LoadPools());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "صناديق الادخار",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: appColors.textPrimary,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: BlocBuilder<PoolsBloc, PoolsState>(
        builder: (context, state) {
          if (state is PoolsLoaded) {
            if (state.pools.isEmpty) {
              return _buildEmptyState();
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: state.pools.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final pool = state.pools[index];
                return _buildPoolCard(context, pool);
              },
            );
          }
          if (state is PoolsError) {
            return Center(
              child: Text(
                "خطأ: ${state.message}",
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.error,
                ),
              ),
            );
          }
          return Center(
            child: CircularProgressIndicator(color: appColors.primary),
          );
        },
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [appColors.primary, appColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: appColors.primary.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () => _showPoolDialog(context),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _buildPoolCard(BuildContext context, PoolModel pool) {
    // Get pool transactions to calculate current amount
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

    final progress = pool.amount > 0
        ? (currentAmount / pool.amount).clamp(0.0, 1.0)
        : 0.0;
    final progressColor = pool.isFinished
        ? appColors.success
        : appColors.primary;

    return GestureDetector(
      onTap: () => _showPoolTransactions(context, pool),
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
            Row(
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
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
            ),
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

            // Progress Bar
            Container(
              height: 8,
              width: double.infinity,
              decoration: BoxDecoration(
                color: progressColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.toDouble(),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [progressColor, progressColor.withOpacity(0.7)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Amount Details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "الحالي",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                    Text(
                      "${NumberFormat('#,##0.00', 'en').format(currentAmount / 100)} ج.م",
                      style: TextStyles.font14BlackBold.copyWith(
                        color: progressColor,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "الهدف",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                    Text(
                      "${NumberFormat('#,##0.00', 'en').format(pool.amount / 100)} ج.م",
                      style: TextStyles.font14BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.arrow_downward_rounded,
                    label: "إيداع",
                    color: appColors.success,
                    onTap: () => _showPayDialog(context, pool),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.arrow_upward_rounded,
                    label: "سحب",
                    color: appColors.orange,
                    onTap: () => _showExtractDialog(context, pool),
                  ),
                ),
                const SizedBox(width: 8),
                _buildIconButton(
                  icon: Icons.edit_outlined,
                  color: appColors.blue,
                  onTap: () => _showPoolDialog(context, pool: pool),
                ),
                const SizedBox(width: 8),
                _buildIconButton(
                  icon: Icons.delete_outline_rounded,
                  color: appColors.error,
                  onTap: () => _confirmDelete(context, pool),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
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

  Widget _buildIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: appColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.savings_outlined,
                size: 56,
                color: appColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "لا توجد صناديق ادخار",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "ابدأ بإنشاء صندوق ادخار لتحقيق أهدافك المالية",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showPoolDialog(BuildContext context, {PoolModel? pool}) {
    final nameController = TextEditingController(text: pool?.name);
    final amountController = TextEditingController(
      text: pool != null ? (pool.amount / 100).toString() : "0",
    );
    final notesController = TextEditingController(text: pool?.notes);
    DateTime selectedDate = pool?.startDate ?? DateTime.now();
    bool isFinished = pool?.isFinished ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (newContext, setState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: appColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    pool == null ? "صندوق جديد" : "تعديل الصندوق",
                    style: TextStyles.font18BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildTextField(
                    controller: nameController,
                    label: "اسم الصندوق",
                    icon: Icons.savings_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: amountController,
                    label: "المبلغ المستهدف",
                    icon: Icons.attach_money,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: notesController,
                    label: "ملاحظات",
                    icon: Icons.note_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildDateSelector(
                    newContext,
                    selectedDate,
                    (date) => setState(() => selectedDate = date),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => setState(() => isFinished = !isFinished),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: appColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: appColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isFinished
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            color: appColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            "تم الانتهاء من الصندوق",
                            style: TextStyles.font14BlackMedium.copyWith(
                              color: appColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildDialogButtons(
                    context: ctx,
                    onSave: () {
                      if (nameController.text.isNotEmpty) {
                        final newPool = PoolModel(
                          id:
                              pool?.id ??
                              DateTime.now().millisecondsSinceEpoch.toString(),
                          name: nameController.text,
                          amount: (double.parse(amountController.text) * 100)
                              .toInt(),
                          startDate: selectedDate,
                          notes: notesController.text,
                          isFinished: isFinished,
                        );
                        if (pool == null) {
                          context.read<PoolsBloc>().add(AddPool(newPool));
                        } else {
                          context.read<PoolsBloc>().add(UpdatePool(newPool));
                        }
                        Navigator.pop(ctx);
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyles.font14BlackMedium.copyWith(
          color: appColors.textSecondary,
        ),
        prefixIcon: Icon(icon, color: appColors.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: appColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: appColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: appColors.primary, width: 2),
        ),
        filled: true,
        fillColor: appColors.surface,
      ),
    );
  }

  Widget _buildDateSelector(
    BuildContext context,
    DateTime selectedDate,
    Function(DateTime) onChanged,
  ) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: selectedDate,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          onChanged(picked);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: appColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: appColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, color: appColors.primary),
            const SizedBox(width: 12),
            Text(
              "تاريخ البداية: ",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
            ),
            Text(
              DateFormat('dd MMM yyyy', 'ar').format(selectedDate),
              style: TextStyles.font14BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogButtons({
    required BuildContext context,
    required VoidCallback onSave,
  }) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(color: appColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              "إلغاء",
              style: TextStyles.font14BlackBold.copyWith(
                color: appColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [appColors.primary, appColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: appColors.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                "حفظ",
                style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, PoolModel pool) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "حذف الصندوق",
          style: TextStyles.font16BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        content: Text(
          "هل أنت متأكد من حذف '${pool.name}'؟",
          style: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "إلغاء",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: appColors.error,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () {
                context.read<PoolsBloc>().add(DeletePool(pool.id));
                Navigator.pop(ctx);
              },
              child: Text(
                "حذف",
                style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPayDialog(BuildContext context, PoolModel pool) {
    DateTime selectedDate = DateTime.now();
    String? selectedAccountId;
    final amountController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (newContext, setState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: appColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: appColors.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.arrow_downward_rounded,
                          color: appColors.success,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "إيداع في '${pool.name}'",
                          style: TextStyles.font18BlackBold.copyWith(
                            color: appColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildTextField(
                    controller: amountController,
                    label: "المبلغ",
                    icon: Icons.attach_money,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  BlocBuilder<AccountsBloc, AccountsState>(
                    builder: (context, state) {
                      List<AccountModel> accounts = [];
                      if (state is AccountsLoaded) {
                        accounts = state.accounts;
                      }
                      return _buildAccountDropdown(
                        accounts,
                        selectedAccountId,
                        "من حساب",
                        (val) => setState(() => selectedAccountId = val),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildDateSelector(
                    newContext,
                    selectedDate,
                    (date) => setState(() => selectedDate = date),
                  ),
                  const SizedBox(height: 24),
                  _buildDialogButtons(
                    context: ctx,
                    onSave: () {
                      final amount =
                          double.tryParse(amountController.text) ?? 0.0;
                      if (amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("أدخل مبلغاً صحيحاً")),
                        );
                        return;
                      }
                      if (selectedAccountId != null) {
                        final transaction = TransactionModel(
                          id: DateTime.now().microsecondsSinceEpoch.toString(),
                          type: TransactionType.accountToPoolTransfer,
                          amount: (amount * 100).toInt(),
                          date: selectedDate,
                          createdAt: DateTime.now(),
                          fromAccountId: selectedAccountId,
                          poolId: pool.id,
                          note: "إيداع في صندوق: ${pool.name}",
                        );
                        context.read<TransactionsBloc>().add(
                          AddTransaction(transaction),
                        );
                        context.read<AccountsBloc>().add(LoadAccounts());
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("تم الإيداع في '${pool.name}'"),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("اختر حساباً")),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showExtractDialog(BuildContext context, PoolModel pool) {
    final amountController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String? selectedAccountId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (newContext, setState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: appColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: appColors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.arrow_upward_rounded,
                          color: appColors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "سحب من '${pool.name}'",
                          style: TextStyles.font18BlackBold.copyWith(
                            color: appColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildTextField(
                    controller: amountController,
                    label: "المبلغ",
                    icon: Icons.attach_money,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  BlocBuilder<AccountsBloc, AccountsState>(
                    builder: (context, state) {
                      List<AccountModel> accounts = [];
                      if (state is AccountsLoaded) {
                        accounts = state.accounts;
                      }
                      return _buildAccountDropdown(
                        accounts,
                        selectedAccountId,
                        "إلى حساب",
                        (val) => setState(() => selectedAccountId = val),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildDateSelector(
                    newContext,
                    selectedDate,
                    (date) => setState(() => selectedDate = date),
                  ),
                  const SizedBox(height: 24),
                  _buildDialogButtons(
                    context: ctx,
                    onSave: () {
                      final amount =
                          double.tryParse(amountController.text) ?? 0.0;
                      if (amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("أدخل مبلغاً صحيحاً")),
                        );
                        return;
                      }
                      if (selectedAccountId != null) {
                        final transaction = TransactionModel(
                          id: DateTime.now().microsecondsSinceEpoch.toString(),
                          type: TransactionType.poolToAccountTransfer,
                          amount: (amount * 100).toInt(),
                          date: selectedDate,
                          createdAt: DateTime.now(),
                          toAccountId: selectedAccountId,
                          poolId: pool.id,
                          note: "سحب من صندوق: ${pool.name}",
                        );
                        context.read<TransactionsBloc>().add(
                          AddTransaction(transaction),
                        );
                        context.read<AccountsBloc>().add(LoadAccounts());
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("تم السحب من '${pool.name}'")),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("اختر حساباً")),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAccountDropdown(
    List<AccountModel> accounts,
    String? selectedValue,
    String label,
    Function(String?) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: selectedValue,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyles.font14BlackMedium.copyWith(
          color: appColors.textSecondary,
        ),
        prefixIcon: Icon(
          Icons.account_balance_wallet_outlined,
          color: appColors.primary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: appColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: appColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: appColors.primary, width: 2),
        ),
        filled: true,
        fillColor: appColors.surface,
      ),
      items: accounts
          .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
          .toList(),
      onChanged: onChanged,
    );
  }

  void _showPoolTransactions(BuildContext context, PoolModel pool) {
    showModalBottomSheet(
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
                Padding(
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
                              "معاملات '${pool.name}'",
                              style: TextStyles.font18BlackBold.copyWith(
                                color: appColors.textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.close,
                              color: appColors.textSecondary,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: appColors.border),
                if (poolTransactions.isEmpty)
                  Expanded(
                    child: Center(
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
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: poolTransactions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final trx = poolTransactions[index];
                        final isPayment =
                            trx.type == TransactionType.accountToPoolTransfer;
                        final color = isPayment
                            ? appColors.success
                            : appColors.orange;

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
                                      style: TextStyles.font14BlackBold
                                          .copyWith(color: color),
                                    ),
                                    Text(
                                      DateFormat('dd/MM/yyyy').format(trx.date),
                                      style: TextStyles.font12BlackLight
                                          .copyWith(
                                            color: appColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                "${isPayment ? '+' : '-'}${NumberFormat('#,##0.00', 'en').format(trx.amount / 100)}",
                                style: TextStyles.font14BlackBold.copyWith(
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
