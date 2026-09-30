import 'package:flutter/material.dart';
import 'package:mo7spa/core/services/app_lock_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';

/// Settings row that turns the biometric app lock on or off.
class AppLockTile extends StatelessWidget {
  const AppLockTile({super.key});

  Future<void> _toggle(BuildContext context, bool value) async {
    final lock = locator<AppLockController>();
    final ok = await lock.setEnabled(value);
    if (ok || !context.mounted) return;
    final supported = await lock.isSupported();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          !supported && value
              ? "هذا الجهاز لا يدعم البصمة أو رمز القفل"
              : "لم يتم التحقق من الهوية",
        ),
        backgroundColor: appColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lock = locator<AppLockController>();
    return ListenableBuilder(
      listenable: lock,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: appColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.fingerprint_rounded,
                  color: appColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "قفل التطبيق",
                      style: TextStyles.font14BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "بصمة أو رمز الجهاز عند فتح التطبيق",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: lock.enabled,
                activeColor: appColors.primary,
                onChanged: lock.authenticating
                    ? null
                    : (v) => _toggle(context, v),
              ),
            ],
          ),
        );
      },
    );
  }
}
