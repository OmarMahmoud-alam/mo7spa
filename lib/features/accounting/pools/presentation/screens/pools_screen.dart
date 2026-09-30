import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_card.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_delete_dialog.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_extract_dialog.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_form_dialog.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_pay_dialog.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_transactions_sheet.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pools_empty_state.dart';
import 'package:mo7spa/features/accounting/pools/presentation/models/pool_card_actions.dart';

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
              return const PoolsEmptyState();
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: state.pools.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final pool = state.pools[index];
                return PoolCard(
                  pool: pool,
                  actions: PoolCardActions(
                    onTap: () => showPoolTransactionsSheet(context, pool),
                    onDeposit: () => showPoolPaySheet(context, pool),
                    onWithdraw: () => showPoolExtractSheet(context, pool),
                    onEdit: () => showPoolFormSheet(context, pool: pool),
                    onDelete: () => showPoolDeleteDialog(context, pool),
                  ),
                );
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
          onPressed: () => showPoolFormSheet(context),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
