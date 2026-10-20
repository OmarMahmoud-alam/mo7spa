import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_account_balances.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_active_filters.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_category_pie.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_date_filter_chips.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_filter_sheet.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_stats.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_summary_cards.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_top_categories.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_trend_chart.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/models/analysis_filter_result.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  int _selectedDateFilter =
      2; // 0: Today, 1: Week, 2: Month, 3: Year, 4: Custom
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  String? _selectedAccountId;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _loadAnalysis();
  }

  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  /// Calendar periods (same meaning as the home screen's "صرف أكتوبر"):
  /// today, this week (from Saturday), this month, this year, or the picked
  /// range including its whole last day.
  void _loadAnalysis() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime startDate;
    DateTime endDate = _endOfDay(now);

    if (_selectedDateFilter == 4 &&
        _customStartDate != null &&
        _customEndDate != null) {
      startDate = DateTime(
        _customStartDate!.year,
        _customStartDate!.month,
        _customStartDate!.day,
      );
      endDate = _endOfDay(_customEndDate!);
    } else {
      switch (_selectedDateFilter) {
        case 0: // Today
          startDate = today;
          break;
        case 1: // This week, starting Saturday
          startDate = DateTime(
            today.year,
            today.month,
            today.day - (today.weekday + 1) % 7,
          );
          break;
        case 2: // This month
          startDate = DateTime(now.year, now.month);
          break;
        case 3: // This year
          startDate = DateTime(now.year);
          break;
        default:
          startDate = DateTime(now.year, now.month);
      }
    }

    context.read<AnalysisBloc>().add(
      LoadAnalysis(
        startDate: startDate,
        endDate: endDate,
        categoryId: _selectedCategoryId,
        accountId: _selectedAccountId,
      ),
    );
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
      _loadAnalysis();
    }
  }

  void _onDateFilterSelected(int index) {
    if (index == customDateFilterIndex) {
      _selectCustomDateRange();
      return;
    }
    setState(() {
      _selectedDateFilter = index;
      _customStartDate = null;
      _customEndDate = null;
    });
    _loadAnalysis();
  }

  void _clearAccount() {
    setState(() => _selectedAccountId = null);
    _loadAnalysis();
  }

  void _clearCategory() {
    setState(() => _selectedCategoryId = null);
    _loadAnalysis();
  }

  Future<void> _openFilterSheet() async {
    final bloc = context.read<AnalysisBloc>();
    final hasCustomRange =
        _selectedDateFilter == customDateFilterIndex &&
        _customStartDate != null &&
        _customEndDate != null;

    final result = await showAnalysisFilterSheet(
      context,
      accounts: bloc.getAccounts(),
      categories: bloc.getCategories(),
      accountId: _selectedAccountId,
      categoryId: _selectedCategoryId,
      customRange: hasCustomRange
          ? DateTimeRange(start: _customStartDate!, end: _customEndDate!)
          : null,
    );
    if (result == null || !mounted) return;

    switch (result.action) {
      case AnalysisFilterAction.reset:
        setState(() {
          _selectedAccountId = null;
          _selectedCategoryId = null;
          _selectedDateFilter = 2;
          _customStartDate = null;
          _customEndDate = null;
        });
        _loadAnalysis();
      case AnalysisFilterAction.apply:
        setState(() {
          _selectedAccountId = result.accountId;
          _selectedCategoryId = result.categoryId;
        });
        _loadAnalysis();
      case AnalysisFilterAction.pickCustomRange:
        _selectedAccountId = result.accountId;
        _selectedCategoryId = result.categoryId;
        await _selectCustomDateRange();
    }
  }

  Widget _buildActiveFilters(AnalysisLoaded state) {
    final bloc = context.read<AnalysisBloc>();
    final accounts = bloc.getAccounts();
    final categories = bloc.getCategories();
    return AnalysisActiveFilters(
      startDate: state.startDate,
      endDate: state.endDate,
      account: _selectedAccountId == null
          ? null
          : accounts.firstWhere(
              (a) => a.id == _selectedAccountId,
              orElse: () => accounts.first,
            ),
      category: _selectedCategoryId == null
          ? null
          : categories.firstWhere(
              (c) => c.id == _selectedCategoryId,
              orElse: () => categories.first,
            ),
      onDateTap: _selectCustomDateRange,
      onRemoveAccount: _clearAccount,
      onRemoveCategory: _clearCategory,
    );
  }

  Widget _buildBody(AnalysisLoaded state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalysisDateFilterChips(
            selectedIndex: _selectedDateFilter,
            onSelected: _onDateFilterSelected,
          ),
          const SizedBox(height: 12),
          _buildActiveFilters(state),
          const SizedBox(height: 20),
          AnalysisSummaryCards(
            totalIncome: state.totalIncome,
            totalExpense: state.totalExpense,
            netBalance: state.netBalance,
          ),
          const SizedBox(height: 24),
          AnalysisTrendChart(dailyTrend: state.dailyTrend),
          const SizedBox(height: 24),
          if (state.categoryBreakdown.isNotEmpty) ...[
            AnalysisCategoryPie(categories: state.categoryBreakdown),
            const SizedBox(height: 24),
          ],
          if (state.topCategories.isNotEmpty) ...[
            AnalysisTopCategories(categories: state.topCategories),
            const SizedBox(height: 24),
          ],
          if (state.accountBalances.isNotEmpty) ...[
            AnalysisAccountBalances(balances: state.accountBalances),
            const SizedBox(height: 24),
          ],
          AnalysisStats(state: state),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _appBarButton({
    required EdgeInsetsGeometry margin,
    required IconData icon,
    required double iconSize,
    required VoidCallback onPressed,
  }) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appColors.border),
      ),
      child: IconButton(
        icon: Icon(icon, color: appColors.textPrimary, size: iconSize),
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: _appBarButton(
          margin: const EdgeInsets.only(right: 8),
          icon: Icons.arrow_back_ios_new,
          iconSize: 20,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "التحليلات",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          _appBarButton(
            margin: const EdgeInsets.only(left: 8),
            icon: Icons.account_balance_wallet_outlined,
            iconSize: 22,
            onPressed: () => AppNavigator.budgets(context),
          ),
          _appBarButton(
            margin: const EdgeInsets.only(left: 8),
            icon: Icons.filter_alt_outlined,
            iconSize: 22,
            onPressed: _openFilterSheet,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: BlocBuilder<AnalysisBloc, AnalysisState>(
        builder: (context, state) {
          if (state is AnalysisLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is AnalysisError) {
            return Center(
              child: Text(
                state.message,
                style: TextStyle(color: appColors.error),
              ),
            );
          }

          if (state is AnalysisLoaded) return _buildBody(state);

          return const SizedBox();
        },
      ),
    );
  }
}
