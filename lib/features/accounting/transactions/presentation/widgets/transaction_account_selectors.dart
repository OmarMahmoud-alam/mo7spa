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
import 'package:mo7spa/features/accounting/transactions/presentation/models/account_selection.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/models/local_split.dart';

/// From / To account pickers, with the optional multi-account split mode.
class TransactionAccountSelectors extends StatelessWidget {
  final AccountSelection selection;
  final AccountSelectionActions actions;

  const TransactionAccountSelectors({
    super.key,
    required this.selection,
    required this.actions,
  });

  TransactionType get type => selection.type;
  bool get isMultiAccountMode => selection.isMultiAccountMode;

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
                  value: selection.fromAccountId,
                  items: _accountItems(accounts),
                  onChanged: actions.onFromChanged,
                ),
              if (showFrom && showTo) const SizedBox(height: 12),
              if (showTo)
                TransactionDropdownField<String>(
                  label: "إلى حساب",
                  icon: Icons.account_balance_wallet_outlined,
                  value: selection.toAccountId,
                  items: _accountItems(accounts),
                  onChanged: actions.onToChanged,
                ),
            ] else ...[
              if (showFrom)
                _buildSplits(
                  "حسابات الدفع (من)",
                  accounts,
                  selection.fromSplits,
                ),
              if (showFrom && showTo) const SizedBox(height: 16),
              if (showTo)
                _buildSplits(
                  "حسابات الاستلام (إلى)",
                  accounts,
                  selection.toSplits,
                ),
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
            onChanged: actions.onMultiModeChanged,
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
      onAddSplit: () => actions.onAddSplit(splits),
      onGetDefaults: actions.onGetDefaults,
      onRemoveSplit: (idx) => actions.onRemoveSplit(splits, idx),
      onUpdate: actions.onSplitsUpdated,
    );
  }
}
