import 'package:flutter/material.dart';
import 'package:mo7spa/features/budgets/presentation/widgets/dashboard_budgets.dart';
import 'package:mo7spa/features/goals/presentation/widgets/dashboard_today_goals.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/shell/home_shell.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_quick_actions.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_recent_transactions.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_total_balance_card.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/dashboard_upcoming_reminders.dart';

class AccountingDashboardScreen extends StatefulWidget {
  const AccountingDashboardScreen({super.key});

  @override
  State<AccountingDashboardScreen> createState() =>
      _AccountingDashboardScreenState();
}

class _AccountingDashboardScreenState extends State<AccountingDashboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AccountsBloc>().add(LoadAccounts());
    context.read<TransactionsBloc>().add(LoadTransactions());
    context.read<CategoriesBloc>().add(LoadCategories());
    context.read<PoolsBloc>().add(LoadPools());
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return "صباح الخير";
    if (h < 18) return "نهارك سعيد";
    return "مساء الخير";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
              _greeting,
              style: TextStyles.font22BlackBlack.copyWith(
                color: appColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              DateFormat('EEEE، d MMMM', 'ar_EG').format(DateTime.now()),
              style: TextStyles.font14BlackRegular.copyWith(
                color: appColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            const DashboardTotalBalanceCard(),
            const SizedBox(height: 12),
            const DashboardMoneyActions(),
            const SizedBox(height: 20),
            const DashboardQuickActions(),
            const SizedBox(height: 20),
            const DashboardBudgets(),
            const DashboardTodayGoals(),
            const DashboardUpcomingReminders(),
            SectionHeader(
              "آخر المعاملات",
              actionLabel: "عرض الكل",
              onAction: () => HomeShell.select(context, HomeTab.transactions),
            ),
            const DashboardRecentTransactions(),
          ],
        ),
      ),
    );
  }
}
