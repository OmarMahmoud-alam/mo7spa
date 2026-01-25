import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';

class GameyaOptionsSheet extends StatelessWidget {
  final GameyaModel gameya;
  final Function(BuildContext context) onEdit;
  final Function(BuildContext context) onDelete;

  const GameyaOptionsSheet({
    super.key,
    required this.gameya,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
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
            onTap: () => onEdit(context),
          ),
          ListTile(
            leading: Icon(Icons.delete, color: appColors.error),
            title: Text(
              'حذف',
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.error,
              ),
            ),
            onTap: () => onDelete(context),
          ),
        ],
      ),
    );
  }
}
