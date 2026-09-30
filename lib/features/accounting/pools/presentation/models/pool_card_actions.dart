import 'package:flutter/material.dart';

/// Callbacks fired by a [PoolCard].
class PoolCardActions {
  final VoidCallback onTap;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PoolCardActions({
    required this.onTap,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onEdit,
    required this.onDelete,
  });
}
