import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';

enum AnalysisFilterAction { apply, reset, pickCustomRange }

/// What the user chose in the filter sheet.
class AnalysisFilterResult {
  final AnalysisFilterAction action;
  final String? accountId;
  final String? categoryId;

  const AnalysisFilterResult(this.action, {this.accountId, this.categoryId});
}

/// Shows the filters bottom sheet; resolves to null when dismissed.
Future<AnalysisFilterResult?> showAnalysisFilterSheet(
  BuildContext context, {
  required List<AccountModel> accounts,
  required List<CategoryModel> categories,
  required String? accountId,
  required String? categoryId,
  required DateTimeRange? customRange,
}) {
  return showModalBottomSheet<AnalysisFilterResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AnalysisFilterSheet(
      accounts: accounts,
      categories: categories,
      initialAccountId: accountId,
      initialCategoryId: categoryId,
      customRange: customRange,
    ),
  );
}

class _AnalysisFilterSheet extends StatefulWidget {
  final List<AccountModel> accounts;
  final List<CategoryModel> categories;
  final String? initialAccountId;
  final String? initialCategoryId;
  final DateTimeRange? customRange;

  const _AnalysisFilterSheet({
    required this.accounts,
    required this.categories,
    required this.initialAccountId,
    required this.initialCategoryId,
    required this.customRange,
  });

  @override
  State<_AnalysisFilterSheet> createState() => _AnalysisFilterSheetState();
}

class _AnalysisFilterSheetState extends State<_AnalysisFilterSheet> {
  late String? _accountId = widget.initialAccountId;
  late String? _categoryId = widget.initialCategoryId;

  void _close(AnalysisFilterAction action) {
    Navigator.pop(
      context,
      AnalysisFilterResult(
        action,
        accountId: _accountId,
        categoryId: _categoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final range = widget.customRange;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: appColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'الفلاتر',
            style: TextStyles.font18BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          _FilterSection(
            title: 'الفترة الزمنية',
            icon: Icons.calendar_today_outlined,
            child: GestureDetector(
              onTap: () => _close(AnalysisFilterAction.pickCustomRange),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: _fieldDecoration(),
                child: Row(
                  children: [
                    Icon(Icons.date_range, color: appColors.primary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        range != null
                            ? '${DateFormat('dd/MM/yyyy').format(range.start)} - ${DateFormat('dd/MM/yyyy').format(range.end)}'
                            : 'اختر فترة مخصصة',
                        style: TextStyles.font14BlackMedium.copyWith(
                          color: appColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_left, color: appColors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _FilterSection(
            title: 'الحساب',
            icon: Icons.account_balance_wallet_outlined,
            child: _FilterDropdown(
              value: _accountId,
              hint: 'كل الحسابات',
              options: [
                for (final a in widget.accounts)
                  (id: a.id, name: a.name, color: a.color),
              ],
              onChanged: (value) => setState(() => _accountId = value),
            ),
          ),
          const SizedBox(height: 20),
          _FilterSection(
            title: 'الفئة',
            icon: Icons.category_outlined,
            child: _FilterDropdown(
              value: _categoryId,
              hint: 'كل الفئات',
              options: [
                for (final c in widget.categories)
                  (id: c.id, name: c.name, color: c.color),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => _close(AnalysisFilterAction.reset),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: appColors.border),
                    ),
                  ),
                  child: Text(
                    'إعادة تعيين',
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => _close(AnalysisFilterAction.apply),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'تطبيق الفلاتر',
                    style: TextStyles.font14BlackBold.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }
}

BoxDecoration _fieldDecoration() => BoxDecoration(
  color: appColors.scaffoldBackground,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: appColors.border),
);

class _FilterSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _FilterSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: appColors.primary, size: 18),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

typedef _FilterOption = ({String id, String name, int color});

class _FilterDropdown extends StatelessWidget {
  final String? value;
  final String hint;
  final List<_FilterOption> options;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.hint,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: _fieldDecoration(),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          dropdownColor: appColors.cardBackground,
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(
                hint,
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ),
            ...options.map(
              (option) => DropdownMenuItem<String?>(
                value: option.id,
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Color(option.color),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      option.name,
                      style: TextStyles.font14BlackMedium.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
