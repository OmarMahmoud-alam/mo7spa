import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';

/// Chips describing the currently applied date range, account and category.
class AnalysisActiveFilters extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final AccountModel? account;
  final CategoryModel? category;
  final VoidCallback onDateTap;
  final VoidCallback onRemoveAccount;
  final VoidCallback onRemoveCategory;

  const AnalysisActiveFilters({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.account,
    required this.category,
    required this.onDateTap,
    required this.onRemoveAccount,
    required this.onRemoveCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _FilterChip(
          label:
              '${DateFormat('dd/MM').format(startDate)} - ${DateFormat('dd/MM').format(endDate)}',
          icon: Icons.calendar_today,
          onTap: onDateTap,
        ),
        if (account != null)
          _FilterChip(
            label: account!.name,
            icon: Icons.account_balance_wallet,
            color: Color(account!.color),
            onRemove: onRemoveAccount,
          ),
        if (category != null)
          _FilterChip(
            label: category!.name,
            icon: Icons.category,
            color: Color(category!.color),
            onRemove: onRemoveCategory,
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const _FilterChip({
    required this.label,
    required this.icon,
    this.color,
    this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? appColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: chipColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: chipColor.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: chipColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyles.font12BlackBold.copyWith(color: chipColor),
            ),
            if (onRemove != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onRemove,
                child: Icon(Icons.close, size: 14, color: chipColor),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
