import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';

/// Receive button (nothing received yet) or received badge plus a small
/// "receive more" button (partially received).
class GameyaReceiveSection extends StatelessWidget {
  final GameyaModel gameya;
  final VoidCallback onReceive;

  const GameyaReceiveSection({
    super.key,
    required this.gameya,
    required this.onReceive,
  });

  @override
  Widget build(BuildContext context) {
    final received = gameya.receivedAmount;

    if (received == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onReceive,
            icon: const Icon(
              Icons.celebration_rounded,
              color: Colors.white,
              size: 20,
            ),
            label: Text(
              'استلام الجمعية',
              style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: appColors.success,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    }

    if (received <= 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: appColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  received >= gameya.totalAmount
                      ? Icons.check_circle
                      : Icons.pie_chart,
                  color: appColors.success,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'تم استلام: ${MoneyFormat.whole(received / 100)} / ${MoneyFormat.whole(gameya.totalAmount / 100.0)} ج.م',
                  style: TextStyles.font12BlackBold.copyWith(
                    color: appColors.success,
                  ),
                ),
              ],
            ),
          ),
          if (received < gameya.totalAmount) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: onReceive,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: appColors.success,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 18),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
