import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/utils/transaction_type_extension.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/split_selection_widget.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_dropdown_field.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_error_banner.dart';

/// From / To account pickers, with the optional multi-account split mode.
class TransactionAccountSelectors extends StatelessWidget {
  final TransactionType type;
  final bool isMultiAccountMode;
  final String? fromAccountId;
  final String? toAccountId;
  final List<LocalSplit> fromSplits;
  final List<LocalSplit> toSplits;
  final ValueChanged<bool> onMultiModeChanged;
  final ValueChanged<String?> onFromChanged;
  final ValueChanged<String?> onToChanged;
  final void Function(List<LocalSplit> splits) onAddSplit;
  final void Function(List<LocalSplit> splits, int index) onRemoveSplit;
  final VoidCallback onSplitsUpdated;
  final Map<String, dynamic> Function(String accountId) onGetDefaults;

  const TransactionAccountSelectors({
    super.key,
    required this.type,
    required this.isMultiAccountMode,
    required this.fromAccountId,
    required this.toAccountId,
    required this.fromSplits,
    required this.toSplits,
    required this.onMultiModeChanged,
    required this.onFromChanged,
    required this.onToChanged,
    required this.onAddSplit,
    required this.onRemoveSplit,
    required this.onSplitsUpdated,
    required this.onGetDefaults,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountsBloc, AccountsState>(
      builder: (context, state) {
        List<AccountModel> accounts = [];
        if (state is AccountsLoaded) {
          accounts = state.accounts;
        }

        if (accounts.isEmpty) {
          return const TransactionErrorBanner(
            icon: Icons.warning_amber_rounded,
            message: "لا توجد حسابات متاحة",
          );
        }

        final showFrom = type.showsFromAccount;
        final showTo = type.showsToAccount;

        return Column(
          children: [
            if (type.allowsSplit) _buildSplitSwitch(),
            if (!isMultiAccountMode) ...[
              if (showFrom)
                TransactionDropdownField<String>(
                  label: "من حساب",
                  icon: Icons.account_balance_wallet_outlined,
                  value: fromAccountId,
                  items: _accountItems(accounts),
                  onChanged: onFromChanged,
                ),
              if (showFrom && showTo) const SizedBox(height: 12),
              if (showTo)
                TransactionDropdownField<String>(
                  label: "إلى حساب",
                  icon: Icons.account_balance_wallet_outlined,
                  value: toAccountId,
                  items: _accountItems(accounts),
                  onChanged: onToChanged,
                ),
            ] else ...[
              if (showFrom)
                _buildSplits("حسابات الدفع (من)", accounts, fromSplits),
              if (showFrom && showTo) const SizedBox(height: 16),
              if (showTo)
                _buildSplits("حسابات الاستلام (إلى)", accounts, toSplits),
            ],
          ],
        );
      },
    );
  }

  List<DropdownMenuItem<String>> _accountItems(List<AccountModel> accounts) {
    return accounts
        .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
        .toList();
  }

  Widget _buildSplitSwitch() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "تقسيم المعاملة على عدة حسابات؟",
              style: TextStyles.font14BlackBold,
            ),
          ),
          Switch.adaptive(
            value: isMultiAccountMode,
            activeColor: appColors.primary,
            onChanged: onMultiModeChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSplits(
    String title,
    List<AccountModel> accounts,
    List<LocalSplit> splits,
  ) {
    return SplitSelectionWidget(
      title: title,
      accounts: accounts,
      splits: splits,
      onAddSplit: () => onAddSplit(splits),
      onGetDefaults: onGetDefaults,
      onRemoveSplit: (idx) => onRemoveSplit(splits, idx),
      onUpdate: onSplitsUpdated,
    );
  }
}
