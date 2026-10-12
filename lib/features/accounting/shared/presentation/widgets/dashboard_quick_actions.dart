import 'package:flutter/material.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/app_theme_data.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Main money actions as three tinted buttons, then the other sections as
/// compact shortcut tiles.
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: "صرف",
                icon: Icons.arrow_upward_rounded,
                color: appColors.error,
                onTap: () =>
                    AppNavigator.transactionForm(context, TransactionType.pay),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionButton(
                label: "إيراد",
                icon: Icons.arrow_downward_rounded,
                color: appColors.success,
                onTap: () =>
                    AppNavigator.transactionForm(context, TransactionType.gain),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionButton(
                label: "تحويل",
                icon: Icons.swap_horiz_rounded,
                color: appColors.blue,
                onTap: () => AppNavigator.transactionForm(
                  context,
                  TransactionType.accountTransfer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _Shortcut(
                label: "القروض",
                icon: Icons.handshake_outlined,
                color: appColors.orange,
                onTap: () => AppNavigator.loans(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Shortcut(
                label: "الجمعيات",
                icon: Icons.groups_rounded,
                color: appColors.purple,
                onTap: () => AppNavigator.gameya(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Shortcut(
                label: "التحليلات",
                icon: Icons.insights_rounded,
                color: appColors.primary,
                onTap: () => AppNavigator.analysis(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color.withValues(alpha: AppThemes().isDark ? 0.16 : 0.10);
    return Material(
      color: tint,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyles.font14BlackBold.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _Shortcut({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          IconBadge(icon, color, size: 30),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.font12BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
