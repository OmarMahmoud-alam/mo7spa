import 'package:flutter/material.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/dashboard_quick_action_button.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final actions = <DashboardQuickActionButton>[
      DashboardQuickActionButton(
        "صرف",
        Icons.arrow_upward_rounded,
        appColors.error,
        onTap: () => AppNavigator.transactionForm(context, TransactionType.pay),
      ),
      DashboardQuickActionButton(
        "إيراد",
        Icons.arrow_downward_rounded,
        appColors.success,
        onTap: () =>
            AppNavigator.transactionForm(context, TransactionType.gain),
      ),
      DashboardQuickActionButton(
        "تحويل",
        Icons.swap_horiz_rounded,
        appColors.blue,
        onTap: () => AppNavigator.transactionForm(
          context,
          TransactionType.accountTransfer,
        ),
      ),
      DashboardQuickActionButton(
        "القروض",
        Icons.handshake_outlined,
        appColors.orange,
        onTap: () => AppNavigator.loans(context),
      ),
      DashboardQuickActionButton(
        "الجمعيات",
        Icons.groups_rounded,
        appColors.purple,
        onTap: () => AppNavigator.gameya(context),
      ),
      DashboardQuickActionButton(
        "التحليلات",
        Icons.insights_rounded,
        appColors.primary,
        onTap: () => AppNavigator.analysis(context),
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 4,
        childAspectRatio: 1.4,
        children: actions,
      ),
    );
  }
}
