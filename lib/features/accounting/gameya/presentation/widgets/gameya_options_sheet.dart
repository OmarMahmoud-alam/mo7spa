import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_form_bottom_sheet.dart';

class GameyaOptionsSheet extends StatelessWidget {
  final GameyaModel gameya;

  const GameyaOptionsSheet({super.key, required this.gameya});

  @override
  Widget build(BuildContext context) {
    // Capture blocs from the sheet's context
    final gameyaBloc = context.read<GameyaBloc>();
    final accountsBloc = context.read<AccountsBloc>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.edit, color: appColors.primary),
            title: Text(
              'تعديل',
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              // Show edit sheet wrapped with providers
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: gameyaBloc),
                    BlocProvider.value(value: accountsBloc),
                  ],
                  child: GameyaFormBottomSheet(gameya: gameya),
                ),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.delete, color: appColors.error),
            title: Text(
              'حذف',
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.error,
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              // Pass the captured bloc to the confirmation dialog
              _confirmDelete(context, gameyaBloc);
            },
          ),
        ],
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
