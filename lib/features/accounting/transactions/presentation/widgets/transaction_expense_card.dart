import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

class TransactionExpenseCard extends StatelessWidget {
  const TransactionExpenseCard({
    super.key,
    required this.controller,
    required this.amountValue,
    required this.isPercentage,
    required this.onPercentageToggle,
    required this.onChanged,
  });

  final TextEditingController controller;
  final double amountValue;
  final bool isPercentage;
  final VoidCallback onPercentageToggle;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final hasExpense =
        controller.text.isNotEmpty &&
        (double.tryParse(controller.text) ?? 0) > 0;
    final expenseValue = double.tryParse(controller.text) ?? 0;
    final calculatedExpense = isPercentage
        ? (expenseValue * amountValue / 100)
        : expenseValue;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            appColors.orange.withOpacity(0.1),
            appColors.orange.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appColors.orange.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "تكاليف إضافية",
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.orange,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "(اختياري)",
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: TextStyles.font22BlackBlack.copyWith(
                    color: appColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: "0.00",
                    hintStyle: TextStyles.font22BlackBlack.copyWith(
                      color: appColors.textSecondary.withOpacity(0.5),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
              if (isPercentage && hasExpense)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    "= ${calculatedExpense.toStringAsFixed(0)} ج.م",
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.success,
                    ),
                  ),
                ),
              GestureDetector(
                onTap: onPercentageToggle,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: appColors.orange.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isPercentage ? "%" : "ج.م",
                    style: TextStyles.font16BlackBold.copyWith(
                      color: appColors.orange,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
