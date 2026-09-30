import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/screens/analysis_screen.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/accounting_settings_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_quick_actions.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_recent_transactions.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_total_balance_card.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/all_transactions_screen.dart';

class AccountingDashboardScreen extends StatefulWidget {
  const AccountingDashboardScreen({super.key});

  @override
  State<AccountingDashboardScreen> createState() =>
      _AccountingDashboardScreenState();
}

class _AccountingDashboardScreenState extends State<AccountingDashboardScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.read<AccountsBloc>().add(LoadAccounts());
    context.read<TransactionsBloc>().add(LoadTransactions());
    context.read<CategoriesBloc>().add(LoadCategories());
    context.read<PoolsBloc>().add(LoadPools());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "المحاسبة",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: Icon(Icons.settings_outlined, color: appColors.textPrimary),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AccountingSettingsScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Total Balance Card
            const DashboardTotalBalanceCard(),
            const SizedBox(height: 24),

            // Quick Actions
            const DashboardQuickActions(),
            const SizedBox(height: 24),

            // Recent Transactions Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "آخر المعاملات",
                  style: TextStyles.font16BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(
                              value: context.read<TransactionsBloc>(),
                            ),
                            BlocProvider.value(
                              value: context.read<AccountsBloc>(),
                            ),
                            BlocProvider.value(
                              value: context.read<CategoriesBloc>(),
                            ),
                            BlocProvider.value(
                              value: context.read<PoolsBloc>(),
                            ),
                          ],
                          child: const AllTransactionsScreen(),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    "عرض الكل",
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Recent Transactions List
            const DashboardRecentTransactions(),
          ],
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [appColors.primary, appColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: appColors.primary.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider(
                  create: (_) => locator<AnalysisBloc>(),
                  child: const AnalysisScreen(),
                ),
              ),
            );
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Icon(
            Icons.analytics_outlined,
            color: appColors.white,
            size: 28,
          ),
        ),
      ),
    );
  }
}
