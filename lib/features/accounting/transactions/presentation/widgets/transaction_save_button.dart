import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/bento_tile.dart';

class TransactionSaveButton extends StatelessWidget {
  const TransactionSaveButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Bento.accent,
          foregroundColor: Bento.onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Text(
          "حفظ",
          style: TextStyles.font16BlackBold.copyWith(color: Bento.onAccent),
        ),
      ),
    );
  }
}
