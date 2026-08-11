import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import '../../data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/categories/presentation/screens/categories_screen.dart';
import 'package:mo7spa/features/accounting/pools/presentation/screens/pools_screen.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/accounting_defaults_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/widget_categories_screen.dart';
import 'package:mo7spa/core/utils/locator.dart';

class AccountingSettingsScreen extends StatelessWidget {
  const AccountingSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "إعدادات المحاسبة",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: appColors.textPrimary,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // General Section
            _buildSectionHeader("الإعدادات العامة"),
            const SizedBox(height: 12),
            _buildSettingsCard([
              _buildSettingItem(
                icon: Icons.tune_rounded,
                iconColor: appColors.primary,
                title: "الحسابات الافتراضية",
                subtitle: "تخصيص الحسابات الافتراضية للدفع والتحويل",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: locator<AccountsBloc>(),
                        child: const AccountingDefaultsScreen(),
                      ),
                    ),
                  );
                },
              ),
              _buildDivider(),
              _buildSettingItem(
                icon: Icons.widgets_outlined,
                iconColor: appColors.orange,
                title: "تصنيفات الويدجت",
                subtitle:
                    "اختيار التصنيفات التي تظهر على ويدجت الشاشة الرئيسية",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: locator<CategoriesBloc>(),
                        child: const WidgetCategoriesScreen(),
                      ),
                    ),
                  );
                },
              ),
            ]),

            const SizedBox(height: 24),

            // Management Section
            _buildSectionHeader("الإدارة"),
            const SizedBox(height: 12),
            _buildSettingsCard([
              _buildSettingItem(
                icon: Icons.category_outlined,
                iconColor: appColors.blue,
                title: "إدارة التصنيفات",
                subtitle: "إضافة وتعديل تصنيفات المعاملات",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: locator<CategoriesBloc>(),
                        child: const CategoriesScreen(),
                      ),
                    ),
                  );
                },
              ),
              _buildDivider(),
              _buildSettingItem(
                icon: Icons.savings_outlined,
                iconColor: appColors.success,
                title: "إدارة صناديق الادخار",
                subtitle: "إنشاء وتتبع أهدافك المالية",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider(
                        create: (context) => locator<PoolsBloc>(),
                        child: const PoolsScreen(),
                      ),
                    ),
                  );
                },
              ),
            ]),

            const SizedBox(height: 24),

            // Backup Section
            _buildSectionHeader("النسخ الاحتياطي"),
            const SizedBox(height: 12),
            _buildSettingsCard([
              _buildSettingItem(
                icon: Icons.cloud_upload_outlined,
                iconColor: appColors.primary,
                title: "تصدير البيانات",
                subtitle: "إنشاء نسخة احتياطية من بياناتك",
                onTap: () => _showBackupOptions(context),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Text(
        title,
        style: TextStyles.font14BlackBold.copyWith(
          color: appColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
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
            Icon(Icons.chevron_right_rounded, color: appColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      indent: 60,
      endIndent: 16,
      color: appColors.border.withOpacity(0.5),
    );
  }

  void _showBackupOptions(BuildContext context) {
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
              _buildBackupOption(
                context: context,
                icon: Icons.cloud_upload_outlined,
                color: appColors.success,
                title: "تصدير النسخة الاحتياطية",
                subtitle: "حفظ جميع بياناتك في ملف",
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await locator<BackupService>().exportData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.white),
                            const SizedBox(width: 12),
                            Text("تم تصدير النسخة الاحتياطية بنجاح"),
                          ],
                        ),
                        backgroundColor: appColors.success,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("خطأ: $e"),
                        backgroundColor: appColors.error,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 12),
              _buildBackupOption(
                context: context,
                icon: Icons.cloud_download_outlined,
                color: appColors.blue,
                title: "استعادة النسخة الاحتياطية",
                subtitle: "استيراد بياناتك من ملف سابق",
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final success = await locator<BackupService>()
                        .restoreBackup();
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.white),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  "تم استعادة النسخة الاحتياطية. يرجى إعادة تشغيل التطبيق",
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: appColors.success,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("تم إلغاء الاستعادة"),
                          backgroundColor: appColors.orange,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("خطأ: $e"),
                        backgroundColor: appColors.error,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackupOption({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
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
