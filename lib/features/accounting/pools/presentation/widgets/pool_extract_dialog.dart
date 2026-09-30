import 'package:flutter/material.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_transfer_sheet.dart';

/// Withdraw money from [pool] into an account.
Future<void> showPoolExtractSheet(BuildContext context, PoolModel pool) {
  return showPoolTransferSheet(context, pool, isDeposit: false);
}
