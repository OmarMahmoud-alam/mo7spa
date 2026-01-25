import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';

class TransactionsFilterBottomSheet extends StatefulWidget {
  const TransactionsFilterBottomSheet({
    super.key,
    required this.accounts,
    required this.categories,
    required this.selectedDateFilter,
    required this.customStartDate,
    required this.customEndDate,
    required this.selectedTransactionType,
    required this.selectedAccountId,
    required this.selectedCategoryId,
    required this.onApply,
    required this.onReset,
    required this.onSelectCustomDateRange,
  });

  final List<AccountModel> accounts;
  final List<CategoryModel> categories;
  final int selectedDateFilter;
  final DateTime? customStartDate;
  final DateTime? customEndDate;
  final TransactionType? selectedTransactionType;
  final String? selectedAccountId;
  final String? selectedCategoryId;
  final Function({
    TransactionType? transactionType,
    String? accountId,
    String? categoryId,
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
  TransactionType? _selectedTransactionType;
  String? _selectedAccountId;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _selectedTransactionType = widget.selectedTransactionType;
    _selectedAccountId = widget.selectedAccountId;
    _selectedCategoryId = widget.selectedCategoryId;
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
    }
  }

  @override
  Widget build(BuildContext context) {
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

          // Title
          Text(
            'الفلاتر',
            style: TextStyles.font18BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),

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
                    Icon(Icons.date_range, color: appColors.primary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.selectedDateFilter == 4 &&
                                widget.customStartDate != null
                            ? '${DateFormat('dd/MM/yyyy').format(widget.customStartDate!)} - ${DateFormat('dd/MM/yyyy').format(widget.customEndDate!)}'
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

          // Transaction Type Filter
          _buildFilterSection(
            title: 'نوع المعاملة',
            icon: Icons.swap_horiz_outlined,
            child: _buildDropdown<TransactionType?>(
              value: _selectedTransactionType,
              hint: 'كل الأنواع',
              items: [
                DropdownMenuItem<TransactionType?>(
                  value: null,
                  child: Text(
                    'كل الأنواع',
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ),
                ...TransactionType.values.map(
                  (type) => DropdownMenuItem<TransactionType?>(
                    value: type,
                    child: Text(
                      _getTypeLabel(type),
                      style: TextStyles.font14BlackMedium.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _selectedTransactionType = value),
            ),
          ),
          const SizedBox(height: 20),

          // Account Filter
          _buildFilterSection(
            title: 'الحساب',
            icon: Icons.account_balance_wallet_outlined,
            child: _buildDropdown<String?>(
              value: _selectedAccountId,
              hint: 'كل الحسابات',
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    'كل الحسابات',
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ),
                ...widget.accounts.map(
                  (account) => DropdownMenuItem<String?>(
                    value: account.id,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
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
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _selectedAccountId = value),
            ),
          ),
          const SizedBox(height: 20),

          // Category Filter
          _buildFilterSection(
            title: 'الفئة',
            icon: Icons.category_outlined,
            child: _buildDropdown<String?>(
              value: _selectedCategoryId,
              hint: 'كل الفئات',
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    'كل الفئات',
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ),
                ...widget.categories.map(
                  (category) => DropdownMenuItem<String?>(
                    value: category.id,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Color(category.color),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          category.name,
                          style: TextStyles.font14BlackMedium.copyWith(
                            color: appColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _selectedCategoryId = value),
            ),
          ),
          const SizedBox(height: 32),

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
                      transactionType: _selectedTransactionType,
                      accountId: _selectedAccountId,
                      categoryId: _selectedCategoryId,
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
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required Function(T?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: appColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          dropdownColor: appColors.cardBackground,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
