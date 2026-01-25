import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

class TransactionAmountCard extends StatelessWidget {
  const TransactionAmountCard({
    super.key,
    required this.controller,
    required this.onChanged,
    this.readOnly = false,
  });

  final TextEditingController controller;
  final VoidCallback? onChanged;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            appColors.primary.withOpacity(0.1),
            appColors.primary.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "المبلغ",
            style: TextStyles.font14BlackBold.copyWith(
              color: appColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  readOnly: readOnly,
                  controller: controller,
                  keyboardType: TextInputType.number,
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
                  onChanged: (_) => onChanged?.call(),
                ),
              ),
              Text(
                "ج.م",
                style: TextStyles.font16BlackBold.copyWith(
                  color: appColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
