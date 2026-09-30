import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_card_header.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_options_sheet.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_progress_bar.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_receive_section.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_stats_row.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/income_bottom_sheet.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/payment_bottom_sheet.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_form_bottom_sheet.dart';

class GameyaCard extends StatelessWidget {
  final GameyaModel gameya;
  final int paidCount;

  const GameyaCard({super.key, required this.gameya, required this.paidCount});

  @override
  Widget build(BuildContext context) {
    final progress = gameya.durationMonths > 0
        ? paidCount / gameya.durationMonths
        : 0.0;
    final remaining = gameya.durationMonths - paidCount;

    return GestureDetector(
      onTap: remaining > 0 ? () => _showPaymentDialog(context) : null,
      onLongPress: () => _showOptionsSheet(context),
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
            GameyaCardHeader(gameya: gameya, remainingMonths: remaining),
            const SizedBox(height: 16),
            GameyaProgressBar(progress: progress),
            const SizedBox(height: 12),
            GameyaStatsRow(
              totalAmount: gameya.totalAmount / 100.0,
              monthlyPayment: gameya.monthlyPayment / 100.0,
              remainingMonths: remaining,
            ),
            GameyaReceiveSection(
              gameya: gameya,
              onReceive: () => _showIncomeDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentDialog(BuildContext context) {
    final gameyaBloc = context.read<GameyaBloc>();
    final accountsBloc = context.read<AccountsBloc>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: gameyaBloc),
          BlocProvider.value(value: accountsBloc),
        ],
        child: PaymentBottomSheet(gameya: gameya, paidCount: paidCount),
      ),
    );
  }

  void _showIncomeDialog(BuildContext context) {
    final gameyaBloc = context.read<GameyaBloc>();
    final accountsBloc = context.read<AccountsBloc>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: gameyaBloc),
          BlocProvider.value(value: accountsBloc),
        ],
        child: IncomeBottomSheet(gameya: gameya),
      ),
    );
  }

  void _showOptionsSheet(BuildContext context) {
    final gameyaBloc = context.read<GameyaBloc>();
    final accountsBloc = context.read<AccountsBloc>();

    showModalBottomSheet(
      context: context,
      backgroundColor: appColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => GameyaOptionsSheet(
        gameya: gameya,
        onEdit: (myContext) {
          Navigator.pop(myContext); // Close options sheet
          // Open edit sheet using the original context's providers
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => MultiBlocProvider(
              providers: [
                BlocProvider.value(value: gameyaBloc),
                BlocProvider.value(value: accountsBloc),
              ],
              child: GameyaFormBottomSheet(gameya: gameya),
            ),
          );
        },
        onDelete: (myContext) {
          Navigator.pop(myContext); // Close options sheet
          _confirmDelete(context, gameyaBloc);
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, GameyaBloc gameyaBloc) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(
            'حذف الجمعية',
            style: TextStyles.font18BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          content: Text(
            'هل أنت متأكد من حذف "${gameya.name}"؟\nسيتم حذف جميع الدفعات المرتبطة.',
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                gameyaBloc.add(DeleteGameya(gameya.id));
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: appColors.error),
              child: const Text('حذف', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }
}
