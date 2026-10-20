import 'package:flutter/material.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_sheet_parts.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';

/// Sets, edits or removes a category's monthly budget. Never blocks anything:
/// it only stores the amount.
Future<void> showBudgetAmountSheet(
  BuildContext context, {
  required String categoryId,
  required String categoryName,
}) {
  final repo = locator<BudgetRepository>();
  final current = repo.budgetOf(categoryId);
  final controller = TextEditingController(
    text: current == null
        ? ''
        : (current % 100 == 0
              ? '${current ~/ 100}'
              : (current / 100).toStringAsFixed(2)),
  );

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CategorySheetFrame(
      children: [
        CategorySheetTitle('ميزانية $categoryName'),
        const SizedBox(height: 6),
        Text(
          'المبلغ ده بيتكرر كل شهر. هنفكرك لما تقرب منه، ومش هنمنعك من حاجة.',
          style: TextStyles.font14BlackRegular.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        CategorySheetTextField(
          controller: controller,
          label: 'الميزانية الشهرية (ج.م)',
          icon: Icons.account_balance_wallet_outlined,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
        ),
        const SizedBox(height: 24),
        if (current != null) ...[
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () async {
                await repo.remove(categoryId);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: Icon(Icons.delete_outline_rounded, color: appColors.error),
              label: Text(
                'شيل الميزانية',
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.error,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        CategorySheetActions(
          onSave: () async {
            final cents = BudgetText.parseCents(controller.text);
            if (cents == null) return;
            await repo.setBudget(categoryId, cents);
            if (repo.alertsEnabled) {
              locator<ReminderNotificationService>().requestPermission();
            }
            if (ctx.mounted) Navigator.pop(ctx);
          },
        ),
      ],
    ),
  );
}
