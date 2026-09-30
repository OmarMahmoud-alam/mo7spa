import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';

void showBackupOptionsSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: appColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "النسخ الاحتياطي",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 24),
            _BackupOptionTile(
              icon: Icons.cloud_upload_outlined,
              color: appColors.success,
              title: "تصدير النسخة الاحتياطية",
              subtitle: "حفظ جميع بياناتك في ملف",
              onTap: () {
                Navigator.pop(ctx);
                _exportBackup(context);
              },
            ),
            const SizedBox(height: 12),
            _BackupOptionTile(
              icon: Icons.cloud_download_outlined,
              color: appColors.blue,
              title: "استعادة النسخة الاحتياطية",
              subtitle: "استيراد بياناتك من ملف سابق",
              onTap: () {
                Navigator.pop(ctx);
                _restoreBackup(context);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    ),
  );
}

Future<void> _exportBackup(BuildContext context) async {
  try {
    await locator<BackupService>().exportData();
    _showStatusSnackBar(
      context,
      color: appColors.success,
      content: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 12),
          const Text("تم تصدير النسخة الاحتياطية بنجاح"),
        ],
      ),
    );
  } catch (e) {
    _showErrorSnackBar(context, e);
  }
}

Future<void> _restoreBackup(BuildContext context) async {
  try {
    final success = await locator<BackupService>().restoreBackup();
    if (success) {
      _showStatusSnackBar(
        context,
        color: appColors.success,
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "تم استعادة النسخة الاحتياطية. يرجى إعادة تشغيل التطبيق",
              ),
            ),
          ],
        ),
      );
    } else {
      _showStatusSnackBar(
        context,
        color: appColors.orange,
        content: const Text("تم إلغاء الاستعادة"),
      );
    }
  } catch (e) {
    _showErrorSnackBar(context, e);
  }
}

void _showErrorSnackBar(BuildContext context, Object error) {
  _showStatusSnackBar(
    context,
    color: appColors.error,
    content: Text("خطأ: $error"),
  );
}

void _showStatusSnackBar(
  BuildContext context, {
  required Widget content,
  required Color color,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: content,
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}

class _BackupOptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BackupOptionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: appColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: appColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
