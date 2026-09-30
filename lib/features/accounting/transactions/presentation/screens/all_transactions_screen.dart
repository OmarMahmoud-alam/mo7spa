import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_card.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_details_sheet.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_date_filter_chips.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_filter_chip.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transactions_filter_bottom_sheet.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transactions_empty_state.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transactions_summary_card.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/models/transactions_filter_selection.dart';

class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  int _selectedDateFilter = 2;
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  final Set<TransactionType> _selectedTypes = {};
  final Set<String> _selectedAccountIds = {};
  final Set<String> _selectedCategoryIds = {};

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
        case 0:
          startDate = DateTime(now.year, now.month, now.day);
          break;
        case 1:
          startDate = now.subtract(const Duration(days: 7));
          break;
        case 2:
          startDate = DateTime(now.year, now.month - 1, now.day);
          break;
        case 3:
          startDate = DateTime(now.year - 1, now.month, now.day);
          break;
        default:
          startDate = now.subtract(const Duration(days: 30));
      }
    }

    return transactions.where((t) {
      if (t.date.isBefore(startDate) || t.date.isAfter(endDate)) return false;
      if (_selectedTypes.isNotEmpty && !_selectedTypes.contains(t.type)) {
        return false;
      }
      if (_selectedAccountIds.isNotEmpty &&
          !_selectedAccountIds.any(t.involvesAccount)) {
        return false;
      }
      if (_selectedCategoryIds.isNotEmpty &&
          !_selectedCategoryIds.contains(t.categoryId)) {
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
      builder: (context) => TransactionsFilterBottomSheet(
        accounts: accounts,
        categories: categories,
        selection: TransactionsFilterSelection(
          selectedDateFilter: _selectedDateFilter,
          customStartDate: _customStartDate,
          customEndDate: _customEndDate,
          transactionTypes: _selectedTypes,
          accountIds: _selectedAccountIds,
          categoryIds: _selectedCategoryIds,
        ),
        onApply:
            ({
              required transactionTypes,
              required accountIds,
              required categoryIds,
            }) {
              setState(() {
                _selectedTypes
                  ..clear()
                  ..addAll(transactionTypes);
                _selectedAccountIds
                  ..clear()
                  ..addAll(accountIds);
                _selectedCategoryIds
                  ..clear()
                  ..addAll(categoryIds);
              });
            },
        onReset: () {
          setState(() {
            _selectedAccountIds.clear();
            _selectedCategoryIds.clear();
            _selectedTypes.clear();
            _selectedDateFilter = 2;
            _customStartDate = null;
            _customEndDate = null;
          });
        },
        onSelectCustomDateRange: _selectCustomDateRange,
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
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: _buildAppBar(),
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
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TransactionDateFilterChips(
                        selectedFilter: _selectedDateFilter,
                        onFilterSelected: (index) {
                          setState(() {
                            _selectedDateFilter = index;
                            _customStartDate = null;
                            _customEndDate = null;
                          });
                        },
                        onCustomDatePressed: _selectCustomDateRange,
                      ),
                      const SizedBox(height: 12),
                      _buildActiveFilters(),
                      if (filteredTransactions.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        TransactionsSummaryCards(
                          transactions: filteredTransactions,
                        ),
                      ],
                    ],
                  ),
                ),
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

  AppBar _buildAppBar() {
    return AppBar(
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
            onPressed: _showFilterBottomSheet,
          ),
        ),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildActiveFilters() {
    final List<Widget> chips = [];
    final accounts = context.read<AccountsBloc>().getAll();
    final categories = context.read<CategoriesBloc>().getAll();

    for (final type in _selectedTypes) {
      chips.add(
        TransactionFilterChip(
          label: _getTypeLabel(type),
          icon: Icons.swap_horiz,
          onRemove: () => setState(() => _selectedTypes.remove(type)),
        ),
      );
    }

    for (final id in _selectedAccountIds) {
      final account = accounts.where((a) => a.id == id).firstOrNull;
      if (account == null) continue;
      chips.add(
        TransactionFilterChip(
          label: account.name,
          icon: Icons.account_balance_wallet,
          color: Color(account.color),
          onRemove: () => setState(() => _selectedAccountIds.remove(id)),
        ),
      );
    }

    for (final id in _selectedCategoryIds) {
      final category = categories.where((c) => c.id == id).firstOrNull;
      if (category == null) continue;
      chips.add(
        TransactionFilterChip(
          label: category.name,
          icon: Icons.category,
          color: Color(category.color),
          onRemove: () => setState(() => _selectedCategoryIds.remove(id)),
        ),
      );
    }

    if (chips.isEmpty) return const SizedBox();
    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }

  Widget _buildTransactionsList(List<TransactionModel> transactions) {
    final sorted = List<TransactionModel>.from(transactions)
      ..sort((a, b) => b.date.compareTo(a.date));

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
            _buildDateHeader(dateKey),
            ...dayTransactions.asMap().entries.map((entry) {
              final i = entry.key;
              final t = entry.value;
              return Padding(
                padding: EdgeInsets.only(
                  bottom: i < dayTransactions.length - 1 ? 8 : 0,
                ),
                child: TransactionCard(
                  transaction: t,
                  onTap: () {
                    showTransactionDetails(
                      context,
                      t,
                      accounts: context.read<AccountsBloc>().getAll(),
                      categories: context.read<CategoriesBloc>().getAll(),
                      pools: context.read<PoolsBloc>().getAll(),
                    );
                  },
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildDateHeader(String dateKey) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
    );
  }

  Widget _buildEmptyState() {
    final hasFilters =
        _selectedTypes.isNotEmpty ||
        _selectedAccountIds.isNotEmpty ||
        _selectedCategoryIds.isNotEmpty ||
        _selectedDateFilter != 2;

    return TransactionsEmptyState(
      title: hasFilters ? "لا توجد نتائج" : "لا توجد معاملات",
      subtitle: hasFilters
          ? "جرب تغيير الفلاتر للحصول على نتائج"
          : "ابدأ بإضافة معاملتك الأولى",
      icon: hasFilters
          ? Icons.filter_alt_off_outlined
          : Icons.receipt_long_outlined,
      onAddPressed: hasFilters
          ? () {
              setState(() {
                _selectedAccountIds.clear();
                _selectedCategoryIds.clear();
                _selectedTypes.clear();
                _selectedDateFilter = 2;
                _customStartDate = null;
                _customEndDate = null;
              });
            }
          : null,
    );
  }
}
