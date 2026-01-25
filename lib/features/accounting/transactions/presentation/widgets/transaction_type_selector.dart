import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

class TransactionTypeSelector extends StatelessWidget {
  const TransactionTypeSelector({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
  });

  final TransactionType selectedType;
  final Function(TransactionType) onTypeChanged;

  @override
  Widget build(BuildContext context) {
    final types = [
      (TransactionType.pay, "صرف", Icons.arrow_upward_rounded, appColors.error),
      (
        TransactionType.gain,
        "إيراد",
        Icons.arrow_downward_rounded,
        appColors.success,
      ),
      (
        TransactionType.accountTransfer,
        "تحويل",
        Icons.swap_horiz_rounded,
        appColors.blue,
      ),
      (TransactionType.getLoan, "استلام قرض", Icons.money, appColors.orange),
      (
        TransactionType.giveLoan,
        "إعطاء قرض",
        Icons.monetization_on,
        appColors.purple,
      ),
      (TransactionType.repayLoan, "سداد قرض", Icons.payment, appColors.error),
      (
        TransactionType.collectLoan,
        "تحصيل قرض",
        Icons.receipt,
        appColors.success,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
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
          Text(
            "نوع المعاملة",
            style: TextStyles.font14BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: types.map((t) {
              final isSelected = selectedType == t.$1;
              return InkWell(
                onTap: () => onTypeChanged(t.$1),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(colors: [t.$4, t.$4.withOpacity(0.8)])
                        : null,
                    color: isSelected ? null : t.$4.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: t.$4.withOpacity(isSelected ? 0 : 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        t.$3,
                        size: 18,
                        color: isSelected ? Colors.white : t.$4,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        t.$2,
                        style: TextStyles.font12BlackBold.copyWith(
                          color: isSelected ? Colors.white : t.$4,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
