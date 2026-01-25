import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_options_sheet.dart';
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
    final totalAmount = gameya.totalAmount / 100.0;
    final monthlyPayment = gameya.monthlyPayment / 100.0;
    final remaining = gameya.durationMonths - paidCount;

    final color = appColors.primary;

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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.groups_rounded, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gameya.name,
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        remaining > 0 ? 'اضغط لدفع الشهر التالي' : 'مكتملة',
                        style: TextStyles.font12BlackLight.copyWith(
                          color: remaining > 0
                              ? appColors.textSecondary
                              : appColors.success,
                          fontWeight: remaining > 0
                              ? FontWeight.normal
                              : FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (gameya.myTurn != null)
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
                      'دوري: ${gameya.myTurn}',
                      style: TextStyles.font12BlackBold.copyWith(
                        color: appColors.success,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Progress Bar
            Container(
              height: 8,
              width: double.infinity,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.clamp(0, 1).toDouble(),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withOpacity(0.7)],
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
                _buildAmountDetail(
                  "الإجمالي",
                  NumberFormat('#,##0', 'en').format(totalAmount),
                  appColors.textSecondary,
                ),
                _buildAmountDetail(
                  "الشهري",
                  NumberFormat('#,##0', 'en').format(monthlyPayment),
                  color,
                ),
                _buildAmountDetail(
                  "المتبقي",
                  '$remaining شهر',
                  remaining == 0 ? appColors.success : appColors.error,
                ),
              ],
            ),

            // Show big income button if NOTHING received yet (regardless of my turn)
            if (gameya.receivedAmount == null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showIncomeDialog(context),
                  icon: const Icon(
                    Icons.celebration_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  label: Text(
                    'استلام الجمعية',
                    style: TextStyles.font14BlackBold.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appColors.success,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],

            // Show received badge/progress + small add button if partial
            if (gameya.receivedAmount != null &&
                gameya.receivedAmount! > 0) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: appColors.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          gameya.receivedAmount! >= gameya.totalAmount
                              ? Icons.check_circle
                              : Icons.pie_chart,
                          color: appColors.success,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'تم استلام: ${NumberFormat('#,##0', 'en').format(gameya.receivedAmount! / 100)} / ${NumberFormat('#,##0', 'en').format(totalAmount)} ج.م',
                          style: TextStyles.font12BlackBold.copyWith(
                            color: appColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Small receive more button if partial
                  if (gameya.receivedAmount! < gameya.totalAmount) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _showIncomeDialog(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: appColors.success,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAmountDetail(String label, String amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(amount, style: TextStyles.font14BlackBold.copyWith(color: color)),
      ],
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
