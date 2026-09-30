import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';

/// Resolves to the chosen (from, to) account ids, or null if dismissed.
Future<({String from, String to})?> showAddTransferSheet(
  BuildContext context,
  List<AccountModel> accounts,
) {
  String? fromId;
  String? toId;

  return showModalBottomSheet<({String from, String to})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setState) => DefaultsSheetSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("إضافة تحويل مفضل", style: TextStyles.font18BlackBold),
            const SizedBox(height: 24),
            DefaultsSheetAccountDropdown(
              label: "من حساب",
              value: fromId,
              items: accounts,
              onChanged: (val) => setState(() => fromId = val),
            ),
            const SizedBox(height: 16),
            DefaultsSheetAccountDropdown(
              label: "إلى حساب",
              value: toId,
              items: accounts.where((a) => a.id != fromId).toList(),
              onChanged: (val) => setState(() => toId = val),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (fromId != null && toId != null)
                    ? () => Navigator.pop(ctx, (from: fromId!, to: toId!))
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: appColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  disabledBackgroundColor: appColors.grey,
                ),
                child: Text(
                  "إضافة",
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
