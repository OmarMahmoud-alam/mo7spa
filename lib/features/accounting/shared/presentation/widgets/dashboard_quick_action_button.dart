import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/app_theme_data.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';

/// Icon + label tile in the dashboard quick actions grid.
class DashboardQuickActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const DashboardQuickActionButton(
    this.label,
    this.icon,
    this.color, {
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconBadge(icon, color, size: 46),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyles.font12BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
