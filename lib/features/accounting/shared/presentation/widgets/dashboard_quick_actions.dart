import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/app_theme_data.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// The three money actions. Spending is the most common one, so it gets the
/// filled button; the others are quiet outlined buttons beside it.
class DashboardMoneyActions extends StatelessWidget {
  const DashboardMoneyActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _ActionButton(
            label: "صرف",
            icon: LucideIcons.arrowUp,
            filled: true,
            onTap: () =>
                AppNavigator.transactionForm(context, TransactionType.pay),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _ActionButton(
            label: "إيراد",
            icon: LucideIcons.arrowDown,
            onTap: () =>
                AppNavigator.transactionForm(context, TransactionType.gain),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _ActionButton(
            label: "تحويل",
            icon: LucideIcons.arrowLeftRight,
            onTap: () => AppNavigator.transactionForm(
              context,
              TransactionType.accountTransfer,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : appColors.textPrimary;
    return Material(
      color: filled ? appColors.primary : appColors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: filled ? BorderSide.none : BorderSide(color: appColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: filled ? fg : appColors.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyles.font14BlackBold.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shortcuts to the other sections as a 2×2 grid of labelled tiles, all in
/// the brand colour so they read as one group.
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _Shortcut(
        label: "الأشخاص",
        hint: "العيلة والأصحاب",
        icon: LucideIcons.usersRound,
        onTap: () => AppNavigator.people(context),
      ),
      _Shortcut(
        label: "القروض",
        hint: "ليك وعليك",
        icon: LucideIcons.handCoins,
        onTap: () => AppNavigator.loans(context),
      ),
      _Shortcut(
        label: "الجمعيات",
        hint: "الأقساط والقبض",
        icon: LucideIcons.calendarSync,
        onTap: () => AppNavigator.gameya(context),
      ),
      _Shortcut(
        label: "التحليلات",
        hint: "صرفك بالرسوم",
        icon: LucideIcons.chartNoAxesCombined,
        onTap: () => AppNavigator.analysis(context),
      ),
    ];
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: tiles[0]),
            const SizedBox(width: 8),
            Expanded(child: tiles[1]),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: tiles[2]),
            const SizedBox(width: 8),
            Expanded(child: tiles[3]),
          ],
        ),
      ],
    );
  }
}

class _Shortcut extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;

  const _Shortcut({
    required this.label,
    required this.hint,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppRadius.md,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: appColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 20, color: appColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
