import 'package:flutter/material.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_transfer_sheet.dart';

/// Deposit money from an account into [pool].
Future<void> showPoolPaySheet(BuildContext context, PoolModel pool) {
  return showPoolTransferSheet(context, pool, isDeposit: true);
}
