import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// A two-button toggle for selecting pay/gain transaction type.
class QuickAddTypeToggle extends StatelessWidget {
  final TransactionType selectedType;
  final ValueChanged<TransactionType> onTypeChanged;
  final bool payOnly;

  const QuickAddTypeToggle({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
    this.payOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    if (payOnly) {
      return _buildPayOnlyChip();
    }
    return Row(
      children: [
        Expanded(
          child: _TypeButton(
            label: 'صرف',
            icon: Icons.arrow_upward_rounded,
            isSelected: selectedType == TransactionType.pay,
            color: const Color(0xFFE53935),
            onTap: () => onTypeChanged(TransactionType.pay),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _TypeButton(
            label: 'دخل',
            icon: Icons.arrow_downward_rounded,
            isSelected: selectedType == TransactionType.gain,
            color: const Color(0xFF43A047),
            onTap: () => onTypeChanged(TransactionType.gain),
          ),
        ),
      ],
    );
  }

  Widget _buildPayOnlyChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935).withOpacity(0.15),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.arrow_upward_rounded,
            color: Color(0xFFE53935),
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            'صرف سريع',
            style: TextStyles.font14BlackBold.copyWith(
              color: const Color(0xFFE53935),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.15)
              : appColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : appColors.shadow.withOpacity(0.1),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? color : appColors.textSecondary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyles.font16BlackBold.copyWith(
                color: isSelected ? color : appColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
