import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';

class FavoriteTransfersSection extends StatelessWidget {
  final List<AccountModel> accounts;
  final List<Map<String, String>> transfers;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  const FavoriteTransfersSection({
    super.key,
    required this.accounts,
    required this.transfers,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DefaultsSectionHeaderWithAdd(title: "التحويلات المفضلة", onAdd: onAdd),
        const SizedBox(height: 12),
        if (transfers.isEmpty)
          DefaultsEmptyBox(
            child: Column(
              children: [
                Icon(
                  Icons.swap_horiz_rounded,
                  size: 48,
                  color: appColors.textSecondary.withOpacity(0.2),
                ),
                const SizedBox(height: 12),
                Text(
                  "لا توجد تحويلات مفضلة",
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: transfers.length,
            separatorBuilder: (ctx, index) => const SizedBox(height: 12),
            itemBuilder: (ctx, index) {
              final transfer = transfers[index];
              return _FavoriteTransferTile(
                fromAccount: findAccountOrUnknown(accounts, transfer['from']!),
                toAccount: findAccountOrUnknown(accounts, transfer['to']!),
                onRemove: () => onRemove(index),
              );
            },
          ),
      ],
    );
  }
}

class _FavoriteTransferTile extends StatelessWidget {
  final AccountModel fromAccount;
  final AccountModel toAccount;
  final VoidCallback onRemove;

  const _FavoriteTransferTile({
    required this.fromAccount,
    required this.toAccount,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: defaultsCardDecoration(),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: appColors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.swap_horiz_rounded,
            color: appColors.blue,
            size: 22,
          ),
        ),
        title: Row(
          children: [
            Text(fromAccount.name, style: TextStyles.font14BlackBold),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: appColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(toAccount.name, style: TextStyles.font14BlackBold),
          ],
        ),
        trailing: IconButton(
          icon: Icon(
            Icons.delete_outline_rounded,
            color: appColors.error,
            size: 20,
          ),
          onPressed: onRemove,
        ),
      ),
    );
  }
}
