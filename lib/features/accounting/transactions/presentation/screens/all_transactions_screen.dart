import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  // Date filter: 0=Today, 1=Week, 2=Month, 3=Year, 4=Custom
  int _selectedDateFilter = 2;
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  // Additional filters
  TransactionType? _selectedTransactionType;
  String? _selectedAccountId;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    context.read<TransactionsBloc>().add(LoadTransactions());
  }

  List<TransactionModel> _filterTransactions(
    List<TransactionModel> transactions,
  ) {
    final now = DateTime.now();
    DateTime startDate;
    DateTime endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);

    // Apply date filter
    if (_selectedDateFilter == 4 &&
        _customStartDate != null &&
        _customEndDate != null) {
      startDate = _customStartDate!;
      endDate = DateTime(
        _customEndDate!.year,
        _customEndDate!.month,
        _customEndDate!.day,
        23,
        59,
        59,
      );
    } else {
      switch (_selectedDateFilter) {
        case 0: // Today
          startDate = DateTime(now.year, now.month, now.day);
          break;
        case 1: // Week
          startDate = now.subtract(const Duration(days: 7));
          break;
        case 2: // Month
          startDate = DateTime(now.year, now.month - 1, now.day);
          break;
        case 3: // Year
          startDate = DateTime(now.year - 1, now.month, now.day);
          break;
        default:
          startDate = now.subtract(const Duration(days: 30));
      }
    }

    return transactions.where((t) {
      // Date filter
      if (t.date.isBefore(startDate) || t.date.isAfter(endDate)) {
        return false;
      }

      // Transaction type filter
      if (_selectedTransactionType != null &&
          t.type != _selectedTransactionType) {
        return false;
      }

      // Account filter
      if (_selectedAccountId != null) {
        if (t.fromAccountId != _selectedAccountId &&
            t.toAccountId != _selectedAccountId) {
          return false;
        }
      }

      // Category filter
      if (_selectedCategoryId != null && t.categoryId != _selectedCategoryId) {
        return false;
      }

      return true;
    }).toList();
  }

  Future<void> _selectCustomDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _customStartDate != null && _customEndDate != null
          ? DateTimeRange(start: _customStartDate!, end: _customEndDate!)
          : DateTimeRange(
              start: DateTime.now().subtract(const Duration(days: 30)),
              end: DateTime.now(),
            ),
      builder: (context, child) {
        return Theme(
          data: appColors.appTheme.copyWith(
            colorScheme: appColors.appTheme.colorScheme.copyWith(
              primary: appColors.primary,
              onPrimary: Colors.white,
              surface: appColors.cardBackground,
              onSurface: appColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateFilter = 4;
        _customStartDate = picked.start;
        _customEndDate = picked.end;
      });
    }
  }

  void _showFilterBottomSheet() {
    final accounts = context.read<AccountsBloc>().getAll();
    final categories = context.read<CategoriesBloc>().getAll();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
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
                    onTap: () async {
                      Navigator.pop(context);
                      await _selectCustomDateRange();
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
                              _selectedDateFilter == 4 &&
                                      _customStartDate != null
                                  ? '${DateFormat('dd/MM/yyyy').format(_customStartDate!)} - ${DateFormat('dd/MM/yyyy').format(_customEndDate!)}'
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

                // Transaction Type Filter
                _buildFilterSection(
                  title: 'نوع المعاملة',
                  icon: Icons.swap_horiz_outlined,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: appColors.scaffoldBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: appColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<TransactionType?>(
                        value: _selectedTransactionType,
                        isExpanded: true,
                        hint: Text(
                          'كل الأنواع',
                          style: TextStyles.font14BlackMedium.copyWith(
                            color: appColors.textSecondary,
                          ),
                        ),
                        dropdownColor: appColors.cardBackground,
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
                        onChanged: (value) {
                          setModalState(() {
                            _selectedTransactionType = value;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Account Filter
                _buildFilterSection(
                  title: 'الحساب',
                  icon: Icons.account_balance_wallet_outlined,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: appColors.scaffoldBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: appColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _selectedAccountId,
                        isExpanded: true,
                        hint: Text(
                          'كل الحسابات',
                          style: TextStyles.font14BlackMedium.copyWith(
                            color: appColors.textSecondary,
                          ),
                        ),
                        dropdownColor: appColors.cardBackground,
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
                          ...accounts.map(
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
                                    style: TextStyles.font14BlackMedium
                                        .copyWith(color: appColors.textPrimary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setModalState(() {
                            _selectedAccountId = value;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Category Filter
                _buildFilterSection(
                  title: 'الفئة',
                  icon: Icons.category_outlined,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: appColors.scaffoldBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: appColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _selectedCategoryId,
                        isExpanded: true,
                        hint: Text(
                          'كل الفئات',
                          style: TextStyles.font14BlackMedium.copyWith(
                            color: appColors.textSecondary,
                          ),
                        ),
                        dropdownColor: appColors.cardBackground,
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
                          ...categories.map(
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
                                    style: TextStyles.font14BlackMedium
                                        .copyWith(color: appColors.textPrimary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setModalState(() {
                            _selectedCategoryId = value;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Apply & Reset Buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedAccountId = null;
                            _selectedCategoryId = null;
                            _selectedTransactionType = null;
                            _selectedDateFilter = 2;
                            _customStartDate = null;
                            _customEndDate = null;
                          });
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
                          setState(() {});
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
        },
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "جميع المعاملات",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: Container(
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: appColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: appColors.shadow.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: appColors.textPrimary,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: Icon(
                Icons.filter_alt_outlined,
                color: appColors.textPrimary,
                size: 22,
              ),
              onPressed: () => _showFilterBottomSheet(),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: BlocBuilder<TransactionsBloc, TransactionsState>(
        builder: (context, state) {
          if (state is TransactionsLoading) {
            return Center(
              child: CircularProgressIndicator(color: appColors.primary),
            );
          }

          if (state is TransactionsLoaded) {
            final filteredTransactions = _filterTransactions(
              state.transactions,
            );

            return Column(
              children: [
                // Date Filter Chips
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDateFilterChips(),
                      const SizedBox(height: 12),
                      _buildActiveFilters(),
                    ],
                  ),
                ),

                // Transactions List
                Expanded(
                  child: filteredTransactions.isEmpty
                      ? _buildEmptyState()
                      : _buildTransactionsList(filteredTransactions),
                ),
              ],
            );
          }

          return Center(
            child: CircularProgressIndicator(color: appColors.primary),
          );
        },
      ),
    );
  }

  Widget _buildDateFilterChips() {
    final filters = ['اليوم', 'الأسبوع', 'الشهر', 'السنة', 'مخصص'];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final isSelected = _selectedDateFilter == index;
          return GestureDetector(
            onTap: () {
              if (index == 4) {
                _selectCustomDateRange();
              } else {
                setState(() {
                  _selectedDateFilter = index;
                  _customStartDate = null;
                  _customEndDate = null;
                });
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        colors: [appColors.primary, appColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isSelected ? null : appColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: appColors.primary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: appColors.shadow.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  if (index == 4) ...[
                    Icon(
                      Icons.tune,
                      size: 16,
                      color: isSelected
                          ? Colors.white
                          : appColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    filters[index],
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: isSelected
                          ? Colors.white
                          : appColors.textSecondary,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActiveFilters() {
    final List<Widget> chips = [];
    final accounts = context.read<AccountsBloc>().getAll();
    final categories = context.read<CategoriesBloc>().getAll();

    // Transaction type chip
    if (_selectedTransactionType != null) {
      chips.add(
        _buildFilterChip(
          label: _getTypeLabel(_selectedTransactionType!),
          icon: Icons.swap_horiz,
          onRemove: () {
            setState(() => _selectedTransactionType = null);
          },
        ),
      );
    }

    // Account filter chip
    if (_selectedAccountId != null) {
      final account = accounts.firstWhere(
        (a) => a.id == _selectedAccountId,
        orElse: () => accounts.first,
      );
      chips.add(
        _buildFilterChip(
          label: account.name,
          icon: Icons.account_balance_wallet,
          color: Color(account.color),
          onRemove: () {
            setState(() => _selectedAccountId = null);
          },
        ),
      );
    }

    // Category filter chip
    if (_selectedCategoryId != null) {
      final category = categories.firstWhere(
        (c) => c.id == _selectedCategoryId,
        orElse: () => categories.first,
      );
      chips.add(
        _buildFilterChip(
          label: category.name,
          icon: Icons.category,
          color: Color(category.color),
          onRemove: () {
            setState(() => _selectedCategoryId = null);
          },
        ),
      );
    }

    if (chips.isEmpty) return const SizedBox();

    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    Color? color,
    VoidCallback? onRemove,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: (color ?? appColors.primary).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (color ?? appColors.primary).withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color ?? appColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyles.font12BlackBold.copyWith(
              color: color ?? appColors.primary,
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onRemove,
              child: Icon(
                Icons.close,
                size: 14,
                color: color ?? appColors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionsList(List<TransactionModel> transactions) {
    // Sort by date desc
    final sorted = List<TransactionModel>.from(transactions)
      ..sort((a, b) => b.date.compareTo(a.date));

    // Group by date
    final groupedTransactions = <String, List<TransactionModel>>{};
    for (var t in sorted) {
      final dateKey = DateFormat('dd MMM yyyy', 'ar').format(t.date);
      groupedTransactions.putIfAbsent(dateKey, () => []).add(t);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      itemCount: groupedTransactions.length,
      itemBuilder: (context, index) {
        final dateKey = groupedTransactions.keys.elementAt(index);
        final dayTransactions = groupedTransactions[dateKey]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (index != 0) const SizedBox(height: 16),
            // Date Header
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: appColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      dateKey,
                      style: TextStyles.font12BlackBold.copyWith(
                        color: appColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Divider(color: appColors.border)),
                ],
              ),
            ),
            // Transactions for this date
            ...dayTransactions.asMap().entries.map((entry) {
              final i = entry.key;
              final t = entry.value;
              return Padding(
                padding: EdgeInsets.only(
                  bottom: i < dayTransactions.length - 1 ? 8 : 0,
                ),
                child: _buildTransactionCard(t),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildTransactionCard(TransactionModel t) {
    final isPositive =
        t.type == TransactionType.gain ||
        t.type == TransactionType.getLoan ||
        t.type == TransactionType.collectLoan ||
        t.type == TransactionType.poolToAccountTransfer;

    final color = isPositive ? appColors.success : appColors.error;
    final amount = (t.amount / 100).toStringAsFixed(2);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isPositive
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.note ?? _getTypeLabel(t.type),
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getTypeLabel(t.type),
                    style: TextStyles.font12BlackLight.copyWith(
                      color: color,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "${isPositive ? '+' : '-'}$amount",
                style: TextStyles.font14BlackBold.copyWith(color: color),
              ),
              const SizedBox(height: 4),
              Text(
                "ج.م",
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
    }
  }

  Widget _buildEmptyState() {
    final hasFilters =
        _selectedTransactionType != null ||
        _selectedAccountId != null ||
        _selectedCategoryId != null ||
        _selectedDateFilter != 2;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: appColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasFilters
                    ? Icons.filter_alt_off_outlined
                    : Icons.receipt_long_outlined,
                size: 56,
                color: appColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              hasFilters ? "لا توجد نتائج" : "لا توجد معاملات",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? "جرب تغيير الفلاتر للحصول على نتائج"
                  : "ابدأ بإضافة معاملتك الأولى",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasFilters) ...[
              const SizedBox(height: 24),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedAccountId = null;
                    _selectedCategoryId = null;
                    _selectedTransactionType = null;
                    _selectedDateFilter = 2;
                    _customStartDate = null;
                    _customEndDate = null;
                  });
                },
                icon: Icon(Icons.refresh, color: appColors.primary),
                label: Text(
                  'إعادة تعيين الفلاتر',
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
