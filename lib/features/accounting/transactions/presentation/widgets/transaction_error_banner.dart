import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// Red inline notice, e.g. "no accounts available".
class TransactionErrorBanner extends StatelessWidget {
  final IconData icon;
  final String message;

  const TransactionErrorBanner({
    super.key,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: appColors.error),
          const SizedBox(width: 12),
          Text(
            message,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
