import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';

Color budgetLevelColor(BudgetLevel level) => switch (level) {
  BudgetLevel.ok => appColors.success,
  BudgetLevel.warning => appColors.warning,
  BudgetLevel.over => appColors.error,
};

/// Thin progress bar colored by how much of the budget is used.
class BudgetBar extends StatelessWidget {
  final double fraction;
  final BudgetLevel level;
  final double height;
  final Color? background;

  const BudgetBar({
    super.key,
    required this.fraction,
    required this.level,
    this.height = 8,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: height,
        color: budgetLevelColor(level),
        backgroundColor: background ?? appColors.greyExtraLight,
      ),
    );
  }
}

/// One category's budget line: name, spent / budget, bar and what is left.
class BudgetRow extends StatelessWidget {
  final BudgetStatus status;
  final DateTime now;
  final bool showPace;
  final Color? color;
  final IconData? icon;
  final VoidCallback? onTap;

  const BudgetRow({
    super.key,
    required this.status,
    required this.now,
    this.showPace = true,
    this.color,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = budgetLevelColor(status.level);
    final pace = showPace ? BudgetText.paceHint(status, now) : null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: color ?? appColors.primary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    status.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${status.percent}%',
                  style: TextStyles.font14BlackBold.copyWith(color: c),
                ),
              ],
            ),
            const SizedBox(height: 8),
            BudgetBar(fraction: status.fraction, level: status.level),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${BudgetText.money(status.spent)} من ${BudgetText.money(status.budget)}',
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  BudgetText.remainingOrOver(status),
                  style: TextStyles.font12BlackLight.copyWith(
                    color: c,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (pace != null) ...[
              const SizedBox(height: 2),
              Text(
                pace,
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textHint,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
