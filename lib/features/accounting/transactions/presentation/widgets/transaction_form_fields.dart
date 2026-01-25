import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

class TransactionFormFields extends StatelessWidget {
  const TransactionFormFields({
    super.key,
    this.loanTitleController,
    required this.noteController,
    this.showLoanTitle = false,
  });

  final TextEditingController? loanTitleController;
  final TextEditingController noteController;
  final bool showLoanTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (showLoanTitle && loanTitleController != null) ...[
          _buildLoanTitleField(),
          const SizedBox(height: 12),
        ],
        _buildNoteField(),
      ],
    );
  }

  Widget _buildLoanTitleField() {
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
        controller: loanTitleController,
        decoration: InputDecoration(
          labelText: "اسم القرض (اختياري)",
          labelStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
          prefixIcon: Icon(Icons.label_outline, color: appColors.primary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: appColors.cardBackground,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildNoteField() {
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
        controller: noteController,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: "ملاحظات",
          labelStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(bottom: 48),
            child: Icon(Icons.note_outlined, color: appColors.primary),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: appColors.cardBackground,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}
