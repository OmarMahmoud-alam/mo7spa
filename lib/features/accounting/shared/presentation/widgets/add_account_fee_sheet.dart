import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

typedef AccountFeeInput = ({
  String accountId,
  TransactionType type,
  String amount,
  bool isPercentage,
});

/// Resolves to the entered fee, or null if dismissed.
Future<AccountFeeInput?> showAddAccountFeeSheet(
  BuildContext context,
  List<AccountModel> accounts,
) {
  String? accountId;
  TransactionType type = TransactionType.pay;
  String amount = "0";
  bool isPercentage = false;

  return showModalBottomSheet<AccountFeeInput>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setState) => DefaultsSheetSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("إضافة مصروف مخصص", style: TextStyles.font18BlackBold),
            const SizedBox(height: 24),
            DefaultsSheetAccountDropdown(
              label: "الحساب",
              value: accountId,
              items: accounts,
              onChanged: (val) => setState(() => accountId = val),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<TransactionType>(
              value: type,
              decoration: InputDecoration(
                labelText: "نوع المعاملة",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                filled: true,
                fillColor: appColors.scaffoldBackground,
              ),
              items:
                  [
                        TransactionType.pay,
                        TransactionType.gain,
                        TransactionType.accountTransfer,
                      ]
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(accountFeeTypeName(t)),
                        ),
                      )
                      .toList(),
              onChanged: (val) => setState(() => type = val!),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: amount,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "قيمة المصروف",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onChanged: (val) => amount = val,
                  ),
                ),
                const SizedBox(width: 12),
                Row(
                  children: [
                    const Text("نسبة؟"),
                    Switch(
                      value: isPercentage,
                      onChanged: (val) => setState(() => isPercentage = val),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: accountId != null
                    ? () => Navigator.pop(ctx, (
                        accountId: accountId!,
                        type: type,
                        amount: amount,
                        isPercentage: isPercentage,
                      ))
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: appColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  "حفظ",
                  style: TextStyles.font16BlackBold.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}
