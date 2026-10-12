import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/bento_tile.dart';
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
        color: Bento.tile,
        borderRadius: BorderRadius.circular(Bento.radius),
        border: Border.all(color: Bento.border),
      ),
      child: TextField(
        controller: loanTitleController,
        style: TextStyles.font14BlackMedium.copyWith(color: Bento.text),
        decoration: InputDecoration(
          labelText: "اسم القرض (اختياري)",
          labelStyle: TextStyles.font14BlackMedium.copyWith(color: Bento.muted),
          prefixIcon: Icon(LucideIcons.tag, color: Bento.accent, size: 20),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildNoteField() {
    return Container(
      decoration: BoxDecoration(
        color: Bento.tile,
        borderRadius: BorderRadius.circular(Bento.radius),
        border: Border.all(color: Bento.border),
      ),
      child: TextField(
        controller: noteController,
        minLines: 1,
        maxLines: 3,
        style: TextStyles.font14BlackMedium.copyWith(color: Bento.text),
        decoration: InputDecoration(
          hintText: "اكتب ملاحظة…",
          hintStyle: TextStyles.font14BlackMedium.copyWith(color: Bento.muted),
          prefixIcon: Padding(
            padding: EdgeInsets.zero,
            child: Icon(LucideIcons.notebookPen, color: Bento.accent, size: 20),
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}
