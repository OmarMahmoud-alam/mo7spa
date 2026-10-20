import 'package:flutter/material.dart';
import 'package:mo7spa/features/goals/presentation/screens/goals_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/theme_mode_selector.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/screens/categories_screen.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/screens/pools_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/accounting_defaults_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/widget_categories_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/backup_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/data_cleanup_screen.dart';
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
        automaticallyImplyLeading: false,
        title: const Text("المزيد"),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sections
            const DefaultsSectionHeader("الأقسام"),
            const SizedBox(height: 12),
            DefaultsSettingsCard(
              children: [
                SettingsNavTile(
                  icon: Icons.people_alt_outlined,
                  iconColor: appColors.blue,
                  title: "الأشخاص",
                  subtitle: "العيلة والأصحاب، القروض والتذكيرات الخاصة بكل حد",
                  onTap: () => AppNavigator.people(context),
                ),
                const DefaultsDivider(),
                SettingsNavTile(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: appColors.orange,
                  title: "أهدافي",
                  subtitle: "عادات تكملها كل يوم وسلاسل تفتخر بيها",
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GoalsScreen()),
                  ),
                ),
                const DefaultsDivider(),
                SettingsNavTile(
                  icon: Icons.account_balance_outlined,
                  iconColor: appColors.orange,
                  title: "القروض",
                  subtitle: "اللي ليك واللي عليك",
                  onTap: () => AppNavigator.loans(context),
                ),
                const DefaultsDivider(),
                SettingsNavTile(
                  icon: Icons.groups_rounded,
                  iconColor: appColors.purple,
                  title: "الجمعيات",
                  subtitle: "متابعة الأقساط والقبض",
                  onTap: () => AppNavigator.gameya(context),
                ),
                const DefaultsDivider(),
                SettingsNavTile(
                  icon: Icons.insights_rounded,
                  iconColor: appColors.primary,
                  title: "التحليلات",
                  subtitle: "مصروفاتك ودخلك بالرسوم",
                  onTap: () => AppNavigator.analysis(context),
                ),
                const DefaultsDivider(),
                SettingsNavTile(
                  icon: Icons.account_balance_wallet_outlined,
                  iconColor: appColors.success,
                  title: "الميزانيات",
                  subtitle: "حد شهري لكل تصنيف، وتنبيه لما تقرب منه",
                  onTap: () => AppNavigator.budgets(context),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Appearance
            const DefaultsSectionHeader("المظهر"),
            const SizedBox(height: 12),
            const DefaultsSettingsCard(children: [ThemeModeSelector()]),

            const SizedBox(height: 24),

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
            const DefaultsSectionHeader("البيانات والتخزين"),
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
                const DefaultsDivider(),
                SettingsNavTile(
                  icon: Icons.cleaning_services_outlined,
                  iconColor: appColors.orange,
                  title: "تنظيف البيانات",
                  subtitle:
                      "مسح المعاملات القديمة والملفات المؤقتة لتوفير المساحة",
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DataCleanupScreen(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Security Section
            const DefaultsSectionHeader("الأمان"),
            const SizedBox(height: 12),
            const DefaultsSettingsCard(children: [AppLockTile()]),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
