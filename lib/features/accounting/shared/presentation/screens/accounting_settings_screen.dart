import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/screens/categories_screen.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/screens/pools_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/accounting_defaults_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/widget_categories_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/backup_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/app_lock_tile.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/settings_nav_tile.dart';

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
            const DefaultsSectionHeader("الإعدادات العامة"),
            const SizedBox(height: 12),
            DefaultsSettingsCard(
              children: [
                SettingsNavTile(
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
                const DefaultsDivider(),
                SettingsNavTile(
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
              ],
            ),

            const SizedBox(height: 24),

            // Management Section
            const DefaultsSectionHeader("الإدارة"),
            const SizedBox(height: 12),
            DefaultsSettingsCard(
              children: [
                SettingsNavTile(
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
                const DefaultsDivider(),
                SettingsNavTile(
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
              ],
            ),

            const SizedBox(height: 24),

            // Backup Section
            const DefaultsSectionHeader("النسخ الاحتياطي"),
            const SizedBox(height: 12),
            DefaultsSettingsCard(
              children: [
                SettingsNavTile(
                  icon: Icons.cloud_upload_outlined,
                  iconColor: appColors.primary,
                  title: "النسخ الاحتياطي والاستعادة",
                  subtitle: "نسخ تلقائي، تصدير، واستعادة بياناتك",
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BackupScreen()),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Security Section
            const DefaultsSectionHeader("الأمان"),
            const SizedBox(height: 12),
            const DefaultsSettingsCard(children: [AppLockTile()]),
          ],
        ),
      ),
    );
  }
}
