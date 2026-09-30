import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_form_fields.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

/// Shared sheet for moving money between an account and a pool.
/// [isDeposit] true: account -> pool, false: pool -> account.
Future<void> showPoolTransferSheet(
  BuildContext context,
  PoolModel pool, {
  required bool isDeposit,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => PoolTransferSheet(
      hostContext: context,
      pool: pool,
      isDeposit: isDeposit,
    ),
  );
}

class PoolTransferSheet extends StatefulWidget {
  final BuildContext hostContext;
  final PoolModel pool;
  final bool isDeposit;

  const PoolTransferSheet({
    super.key,
    required this.hostContext,
    required this.pool,
    required this.isDeposit,
  });

  @override
  State<PoolTransferSheet> createState() => _PoolTransferSheetState();
}

class _PoolTransferSheetState extends State<PoolTransferSheet> {
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String? _selectedAccountId;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _save() {
    final pool = widget.pool;
    final messenger = ScaffoldMessenger.of(widget.hostContext);
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    if (amount <= 0) {
      messenger.showSnackBar(SnackBar(content: Text("أدخل مبلغاً صحيحاً")));
      return;
    }
    if (_selectedAccountId == null) {
      messenger.showSnackBar(const SnackBar(content: Text("اختر حساباً")));
      return;
    }
    final transaction = TransactionModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: widget.isDeposit
          ? TransactionType.accountToPoolTransfer
          : TransactionType.poolToAccountTransfer,
      amount: (amount * 100).toInt(),
      date: _selectedDate,
      createdAt: DateTime.now(),
      fromAccountId: widget.isDeposit ? _selectedAccountId : null,
      toAccountId: widget.isDeposit ? null : _selectedAccountId,
      poolId: pool.id,
      note: widget.isDeposit
          ? "إيداع في صندوق: ${pool.name}"
          : "سحب من صندوق: ${pool.name}",
    );
    widget.hostContext.read<TransactionsBloc>().add(
      AddTransaction(transaction),
    );
    widget.hostContext.read<AccountsBloc>().add(LoadAccounts());
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          widget.isDeposit
              ? "تم الإيداع في '${pool.name}'"
              : "تم السحب من '${pool.name}'",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isDeposit ? appColors.success : appColors.orange;
    return PoolSheetBody(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                widget.isDeposit
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.isDeposit
                    ? "إيداع في '${widget.pool.name}'"
                    : "سحب من '${widget.pool.name}'",
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        PoolTextField(
          controller: _amountController,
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
            return PoolAccountDropdown(
              accounts: accounts,
              selectedValue: _selectedAccountId,
              label: widget.isDeposit ? "من حساب" : "إلى حساب",
              onChanged: (val) => setState(() => _selectedAccountId = val),
            );
          },
        ),
        const SizedBox(height: 16),
        PoolDateSelector(
          selectedDate: _selectedDate,
          onChanged: (date) => setState(() => _selectedDate = date),
        ),
        const SizedBox(height: 24),
        PoolDialogButtons(onSave: _save),
      ],
    );
  }
}
