import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

class AccountFeesSection extends StatelessWidget {
  final List<AccountModel> accounts;

  /// key: "accountId_typeIndex"
  final Map<String, dynamic> fees;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  const AccountFeesSection({
    super.key,
    required this.accounts,
    required this.fees,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DefaultsSectionHeaderWithAdd(
          title: "مصاريف خاصة بالحسابات",
          onAdd: onAdd,
        ),
        const SizedBox(height: 12),
        if (fees.isEmpty)
          DefaultsEmptyBox(
            child: Text(
              "لا توجد إعدادات مخصصة",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: fees.length,
            separatorBuilder: (ctx, index) => const SizedBox(height: 12),
            itemBuilder: (ctx, index) {
              final key = fees.keys.elementAt(index);
              final data = fees[key];
              final parts = key.split('_');
              final type = TransactionType.values[int.parse(parts[1])];
              final account = findAccountOrUnknown(accounts, parts[0]);

              return Container(
                decoration: defaultsCardDecoration(),
                child: ListTile(
                  title: Text(
                    "${account.name} - ${accountFeeTypeName(type)}",
                    style: TextStyles.font14BlackBold,
                  ),
                  subtitle: Text(
                    "${data['amount']} ${data['isPercentage'] ? '%' : 'ج.م'}",
                    style: TextStyles.font12BlackLight,
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: appColors.error),
                    onPressed: () => onRemove(key),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
