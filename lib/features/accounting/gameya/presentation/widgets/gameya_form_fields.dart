import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';

/// Read-only box showing monthly payment x duration.
class GameyaTotalPreview extends StatelessWidget {
  final double total;

  const GameyaTotalPreview({super.key, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            'المبلغ الإجمالي (محسوب)',
            style: TextStyles.font12BlackLight.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${MoneyFormat.whole(total)} ج.م',
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class GameyaStartDateField extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const GameyaStartDateField({
    super.key,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appColors.scaffoldBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: appColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, color: appColors.primary, size: 20),
            const SizedBox(width: 12),
            Text(
              'تاريخ البدء: ${DateFormat('dd MMM yyyy', 'ar').format(date)}',
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GameyaAccountDropdown extends StatelessWidget {
  final List<AccountModel> accounts;
  final String? value;
  final String label;
  final ValueChanged<String?> onChanged;

  const GameyaAccountDropdown({
    super.key,
    required this.accounts,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: appColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(
            label,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          dropdownColor: appColors.cardBackground,
          items: accounts.map((account) {
            return DropdownMenuItem<String>(
              value: account.id,
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Color(account.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    account.name,
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
