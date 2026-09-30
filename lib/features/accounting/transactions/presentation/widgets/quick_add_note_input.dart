import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// Optional note field of the quick-add card.
class QuickAddNoteInput extends StatelessWidget {
  final TextEditingController controller;

  const QuickAddNoteInput({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: TextField(
        controller: controller,
        textDirection: TextDirection.rtl,
        decoration: InputDecoration(
          hintText: 'ملاحظة (اختياري) - مثلاً: أكل، مواصلات',
          hintStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary.withOpacity(0.5),
          ),
          prefixIcon: Icon(Icons.edit_note_rounded, color: appColors.primary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: appColors.cardBackground,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        style: TextStyles.font14BlackMedium.copyWith(
          color: appColors.textPrimary,
        ),
        maxLines: 2,
        minLines: 1,
      ),
    );
  }
}
