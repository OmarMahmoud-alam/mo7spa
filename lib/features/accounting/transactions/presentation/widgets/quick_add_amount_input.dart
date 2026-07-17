import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// A large, centered amount input field for the quick-add screen.
class QuickAddAmountInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback? onChanged;

  const QuickAddAmountInput({
    super.key,
    required this.controller,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'المبلغ',
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            autofocus: true,
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w700,
              color: appColors.textPrimary,
              letterSpacing: 2,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
            ],
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: '0.00',
              hintStyle: TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.w700,
                color: appColors.textSecondary.withOpacity(0.3),
                letterSpacing: 2,
              ),
            ),
            onChanged: (_) => onChanged?.call(),
          ),
        ],
      ),
    );
  }
}
