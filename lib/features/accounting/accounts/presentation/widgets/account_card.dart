import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';

class AccountCard extends StatelessWidget {
  final AccountModel account;
  final int balance;
  final VoidCallback? onDelete;

  const AccountCard({
    super.key,
    required this.account,
    required this.balance,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final balanceColor = balance >= 0 ? appColors.success : appColors.error;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(account.color).withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              account.iconPoint,
              color: Color(account.color),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                _CurrencyLabel(account.currency),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                MoneyFormat.decimal(balance / 100),
                style: TextStyles.font16BlackBold.copyWith(color: balanceColor),
              ),
              const SizedBox(height: 4),
              _CurrencyLabel(account.currency),
            ],
          ),
          if (onDelete != null)
            IconButton(
              tooltip: "حذف الحساب",
              icon: Icon(Icons.delete_outline, color: appColors.error),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}

class _CurrencyLabel extends StatelessWidget {
  final String currency;

  const _CurrencyLabel(this.currency);

  @override
  Widget build(BuildContext context) {
    return Text(
      currency,
      style: TextStyles.font12BlackLight.copyWith(
        color: appColors.textSecondary,
      ),
    );
  }
}
