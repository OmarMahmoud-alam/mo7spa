import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';

class DefaultAccountDropdownTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final String? value;
  final List<AccountModel> items;
  final ValueChanged<String?> onChanged;

  const DefaultAccountDropdownTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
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
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: appColors.scaffoldBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: appColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: items.any((a) => a.id == value) ? value : null,
                hint: Text("اختر الحساب", style: TextStyles.font12BlackLight),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: appColors.textSecondary,
                  size: 20,
                ),
                borderRadius: BorderRadius.circular(12),
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text("بدون"),
                  ),
                  ...items.map(
                    (a) => DropdownMenuItem(
                      value: a.id,
                      child: Text(a.name, style: TextStyles.font14BlackMedium),
                    ),
                  ),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
