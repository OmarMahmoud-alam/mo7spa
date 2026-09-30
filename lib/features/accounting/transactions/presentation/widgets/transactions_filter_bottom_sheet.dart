import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/models/transactions_filter_selection.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/multi_select_dropdown.dart';

class TransactionsFilterBottomSheet extends StatefulWidget {
  const TransactionsFilterBottomSheet({
    super.key,
    required this.accounts,
    required this.categories,
    required this.selection,
    required this.onApply,
    required this.onReset,
    required this.onSelectCustomDateRange,
  });

  final List<AccountModel> accounts;
  final List<CategoryModel> categories;
  final TransactionsFilterSelection selection;
  final Function({
    required Set<TransactionType> transactionTypes,
    required Set<String> accountIds,
    required Set<String> categoryIds,
  })
  onApply;
  final VoidCallback onReset;
  final VoidCallback onSelectCustomDateRange;

  @override
  State<TransactionsFilterBottomSheet> createState() =>
      _TransactionsFilterBottomSheetState();
}

class _TransactionsFilterBottomSheetState
    extends State<TransactionsFilterBottomSheet> {
  late final Set<TransactionType> _types;
  late final Set<String> _accountIds;
  late final Set<String> _categoryIds;

  @override
  void initState() {
    super.initState();
    _types = {...widget.selection.transactionTypes};
    _accountIds = {...widget.selection.accountIds};
    _categoryIds = {...widget.selection.categoryIds};
  }

  String _getTypeLabel(TransactionType type) {
    switch (type) {
      case TransactionType.pay:
        return "صرف";
      case TransactionType.gain:
        return "إيراد";
      case TransactionType.accountTransfer:
        return "تحويل";
      case TransactionType.getLoan:
        return "استلام قرض";
      case TransactionType.giveLoan:
        return "إعطاء قرض";
      case TransactionType.repayLoan:
        return "سداد قرض";
      case TransactionType.collectLoan:
        return "تحصيل قرض";
      case TransactionType.accountToPoolTransfer:
        return "إيداع صندوق";
      case TransactionType.poolToAccountTransfer:
        return "سحب صندوق";
      case TransactionType.gameyaPayment:
        return "دفعة جمعية";
      case TransactionType.gameyaIncome:
        return "استلام جمعية";
      case TransactionType.loanOffset:
        return "مقاصة قروض";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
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
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Custom Date Range
                  _buildFilterSection(
                    title: 'الفترة الزمنية',
                    icon: Icons.calendar_today_outlined,
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        widget.onSelectCustomDateRange();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: appColors.scaffoldBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: appColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.date_range,
                              color: appColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.selection.selectedDateFilter == 4 &&
                                        widget.selection.customStartDate != null
                                    ? '${DateFormat('dd/MM/yyyy').format(widget.selection.customStartDate!)} - ${DateFormat('dd/MM/yyyy').format(widget.selection.customEndDate!)}'
                                    : 'اختر فترة مخصصة',
                                style: TextStyles.font14BlackMedium.copyWith(
                                  color: appColors.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_left,
                              color: appColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  _buildFilterSection(
                    title: 'نوع المعاملة',
                    icon: Icons.swap_horiz_outlined,
                    count: _types.length,
                    onClear: () => setState(_types.clear),
                    child: MultiSelectDropdown<TransactionType>(
                      allLabel: 'كل الأنواع',
                      items: [
                        for (final t in TransactionType.values)
                          MultiSelectItem(t, _getTypeLabel(t)),
                      ],
                      selected: _types,
                      onChanged: (v) => setState(() {
                        _types
                          ..clear()
                          ..addAll(v);
                      }),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildFilterSection(
                    title: 'الحساب',
                    icon: Icons.account_balance_wallet_outlined,
                    count: _accountIds.length,
                    onClear: () => setState(_accountIds.clear),
                    child: MultiSelectDropdown<String>(
                      allLabel: 'كل الحسابات',
                      items: [
                        for (final a in widget.accounts)
                          MultiSelectItem(a.id, a.name, color: Color(a.color)),
                      ],
                      selected: _accountIds,
                      onChanged: (v) => setState(() {
                        _accountIds
                          ..clear()
                          ..addAll(v);
                      }),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildFilterSection(
                    title: 'الفئة',
                    icon: Icons.category_outlined,
                    count: _categoryIds.length,
                    onClear: () => setState(_categoryIds.clear),
                    child: MultiSelectDropdown<String>(
                      allLabel: 'كل الفئات',
                      items: [
                        for (final c in widget.categories)
                          MultiSelectItem(c.id, c.name, color: Color(c.color)),
                      ],
                      selected: _categoryIds,
                      onChanged: (v) => setState(() {
                        _categoryIds
                          ..clear()
                          ..addAll(v);
                      }),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          // Apply & Reset Buttons
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () {
                    widget.onReset();
                    Navigator.pop(context);
                  },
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
                  onPressed: () {
                    widget.onApply(
                      transactionTypes: _types,
                      accountIds: _accountIds,
                      categoryIds: _categoryIds,
                    );
                    Navigator.pop(context);
                  },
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

  Widget _buildFilterSection({
    required String title,
    required IconData icon,
    required Widget child,
    int? count,
    VoidCallback? onClear,
  }) {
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
            if (count != null && count > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: appColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyles.font12BlackBold.copyWith(
                    color: appColors.primary,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onClear,
                child: Text(
                  'مسح',
                  style: TextStyles.font12BlackBold.copyWith(
                    color: appColors.error,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}
