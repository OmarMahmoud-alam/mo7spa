import 'package:flutter/material.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/models/local_split.dart';

/// Current state of the From / To account pickers.
class AccountSelection {
  final TransactionType type;
  final bool isMultiAccountMode;
  final String? fromAccountId;
  final String? toAccountId;
  final List<LocalSplit> fromSplits;
  final List<LocalSplit> toSplits;

  const AccountSelection({
    required this.type,
    required this.isMultiAccountMode,
    required this.fromAccountId,
    required this.toAccountId,
    required this.fromSplits,
    required this.toSplits,
  });
}

/// Callbacks fired by the From / To account pickers.
class AccountSelectionActions {
  final ValueChanged<bool> onMultiModeChanged;
  final ValueChanged<String?> onFromChanged;
  final ValueChanged<String?> onToChanged;
  final void Function(List<LocalSplit> splits) onAddSplit;
  final void Function(List<LocalSplit> splits, int index) onRemoveSplit;
  final VoidCallback onSplitsUpdated;
  final Map<String, dynamic> Function(String accountId) onGetDefaults;

  const AccountSelectionActions({
    required this.onMultiModeChanged,
    required this.onFromChanged,
    required this.onToChanged,
    required this.onAddSplit,
    required this.onRemoveSplit,
    required this.onSplitsUpdated,
    required this.onGetDefaults,
  });
}
