import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// Full-width save button; disabled while [isEnabled] is false.
class QuickAddSaveButton extends StatelessWidget {
  final bool isEnabled;
  final VoidCallback onPressed;

  const QuickAddSaveButton({
    super.key,
    required this.isEnabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isEnabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: appColors.primary,
          disabledBackgroundColor: appColors.primary.withOpacity(0.3),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: isEnabled ? 4 : 0,
          shadowColor: appColors.primary.withOpacity(0.3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_rounded, size: 24),
            const SizedBox(width: 8),
            Text(
              'حفظ',
              style: TextStyles.font18BlackBold.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
