import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';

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

  void _loadAnalysis() {
    final now = DateTime.now();
    DateTime startDate;
    DateTime endDate = now;

    if (_selectedDateFilter == 4 &&
        _customStartDate != null &&
        _customEndDate != null) {
      startDate = _customStartDate!;
      endDate = _customEndDate!;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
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
              Icons.arrow_back_ios_new,
              color: appColors.textPrimary,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          "التحليلات",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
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

          if (state is AnalysisLoaded) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date Filter Chips
                  _buildDateFilterChips(),
                  const SizedBox(height: 12),

                  // Active Filters Display
                  _buildActiveFilters(state),
                  const SizedBox(height: 20),

                  // Summary Cards
                  _buildSummaryCards(state),
                  const SizedBox(height: 24),

                  // Income vs Expense Trend (Line Chart)
                  _buildTrendSection(state),
                  const SizedBox(height: 24),

                  // Expense Category Breakdown (Pie Chart)
                  if (state.categoryBreakdown.isNotEmpty) ...[
                    _buildCategoryPieChart(state),
                    const SizedBox(height: 24),
                  ],

                  // Top Categories (Bar Chart)
                  if (state.topCategories.isNotEmpty) ...[
                    _buildTopCategoriesBar(state),
                    const SizedBox(height: 24),
                  ],

                  // Account Balances
                  if (state.accountBalances.isNotEmpty) ...[
                    _buildAccountBalancesSection(state),
                    const SizedBox(height: 24),
                  ],

                  // Additional Stats
                  _buildAdditionalStats(state),
                  const SizedBox(height: 32),
                ],
              ),
            );
          }

          return const SizedBox();
        },
      ),
    );
  }

  void _showFilterBottomSheet() {
    final bloc = context.read<AnalysisBloc>();
    final accounts = bloc.getAccounts().cast<AccountModel>();
    final categories = bloc.getCategories().cast<CategoryModel>();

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
                            _selectedDateFilter = 2;
                            _customStartDate = null;
                            _customEndDate = null;
                          });
                          Navigator.pop(context);
                          _loadAnalysis();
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
                          _loadAnalysis();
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

  Widget _buildActiveFilters(AnalysisLoaded state) {
    final List<Widget> chips = [];

    // Date range chip
    chips.add(
      _buildFilterChip(
        label:
            '${DateFormat('dd/MM').format(state.startDate)} - ${DateFormat('dd/MM').format(state.endDate)}',
        icon: Icons.calendar_today,
        onTap: _selectCustomDateRange,
      ),
    );

    // Account filter chip
    if (_selectedAccountId != null) {
      final accounts = context
          .read<AnalysisBloc>()
          .getAccounts()
          .cast<AccountModel>();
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
            _loadAnalysis();
          },
        ),
      );
    }

    // Category filter chip
    if (_selectedCategoryId != null) {
      final categories = context
          .read<AnalysisBloc>()
          .getCategories()
          .cast<CategoryModel>();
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
            _loadAnalysis();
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
    VoidCallback? onTap,
    VoidCallback? onRemove,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
                _loadAnalysis();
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

  Widget _buildSummaryCards(AnalysisLoaded state) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            title: 'الإيرادات',
            amount: state.totalIncome,
            color: appColors.success,
            icon: Icons.arrow_downward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            title: 'المصروفات',
            amount: state.totalExpense,
            color: appColors.error,
            icon: Icons.arrow_upward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            title: 'الصافي',
            amount: state.netBalance,
            color: state.netBalance >= 0 ? appColors.success : appColors.error,
            icon: Icons.account_balance_wallet_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required int amount,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyles.font12BlackLight.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              NumberFormat('#,##0', 'en').format(amount / 100),
              style: TextStyles.font16BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendSection(AnalysisLoaded state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'اتجاه الإيرادات والمصروفات',
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _legendItem('الإيرادات', appColors.success),
              const SizedBox(width: 16),
              _legendItem('المصروفات', appColors.error),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: state.dailyTrend.isEmpty
                ? Center(
                    child: Text(
                      'لا توجد بيانات',
                      style: TextStyle(color: appColors.textSecondary),
                    ),
                  )
                : _buildLineChart(state),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildLineChart(AnalysisLoaded state) {
    final data = state.dailyTrend;
    if (data.isEmpty) return const SizedBox();

    // Sample data for better visualization (take every nth point if too many)
    final sampledData = data.length > 30
        ? List.generate(30, (i) => data[(i * data.length / 30).round()])
        : data;

    final maxY = sampledData.fold<double>(0, (max, d) {
      final highest = (d.income > d.expense ? d.income : d.expense) / 100;
      return highest > max ? highest : max;
    });

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY > 0 ? maxY / 4 : 1,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: appColors.border.withOpacity(0.3), strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (sampledData.length / 5).ceilToDouble(),
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < sampledData.length) {
                  return Text(
                    DateFormat('d/M').format(sampledData[index].date),
                    style: TextStyle(
                      color: appColors.textSecondary,
                      fontSize: 10,
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: maxY > 0 ? maxY / 4 : 1,
              getTitlesWidget: (value, meta) {
                return Text(
                  NumberFormat.compact().format(value),
                  style: TextStyle(
                    color: appColors.textSecondary,
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (sampledData.length - 1).toDouble(),
        minY: 0,
        maxY: maxY * 1.1,
        lineBarsData: [
          // Income line
          LineChartBarData(
            spots: sampledData.asMap().entries.map((e) {
              return FlSpot(e.key.toDouble(), e.value.income / 100);
            }).toList(),
            isCurved: true,
            color: appColors.success,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: appColors.success.withOpacity(0.1),
            ),
          ),
          // Expense line
          LineChartBarData(
            spots: sampledData.asMap().entries.map((e) {
              return FlSpot(e.key.toDouble(), e.value.expense / 100);
            }).toList(),
            isCurved: true,
            color: appColors.error,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: appColors.error.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPieChart(AnalysisLoaded state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'توزيع المصروفات حسب الفئة',
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: state.categoryBreakdown.take(6).map((cat) {
                        return PieChartSectionData(
                          color: Color(cat.color),
                          value: cat.percentage,
                          title: '${cat.percentage.toStringAsFixed(0)}%',
                          radius: 50,
                          titleStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: state.categoryBreakdown.take(6).map((cat) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Color(cat.color),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.name,
                                style: TextStyles.font12BlackLight.copyWith(
                                  color: appColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopCategoriesBar(AnalysisLoaded state) {
    final maxAmount = state.topCategories.isNotEmpty
        ? state.topCategories.first.totalAmount
        : 1;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'أعلى الفئات إنفاقاً',
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          ...state.topCategories.map((cat) {
            final percentage = (cat.totalAmount / maxAmount) * 100;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Color(cat.color),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            cat.name,
                            style: TextStyles.font14BlackMedium.copyWith(
                              color: appColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        NumberFormat(
                          '#,##0',
                          'en',
                        ).format(cat.totalAmount / 100),
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: appColors.border.withOpacity(0.3),
                      valueColor: AlwaysStoppedAnimation(Color(cat.color)),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAccountBalancesSection(AnalysisLoaded state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'أرصدة الحسابات',
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY:
                    state.accountBalances.fold<double>(0, (max, a) {
                      final bal = a.balance / 100;
                      return bal > max ? bal : max;
                    }) *
                    1.2,
                barGroups: state.accountBalances.asMap().entries.map((e) {
                  final account = e.value;
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: account.balance / 100,
                        color: Color(account.color),
                        width: 24,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(6),
                          topRight: Radius.circular(6),
                        ),
                      ),
                    ],
                  );
                }).toList(),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          NumberFormat.compact().format(value),
                          style: TextStyle(
                            color: appColors.textSecondary,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 &&
                            index < state.accountBalances.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              state.accountBalances[index].name,
                              style: TextStyle(
                                color: appColors.textSecondary,
                                fontSize: 10,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: appColors.border.withOpacity(0.3),
                    strokeWidth: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalStats(AnalysisLoaded state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'إحصائيات إضافية',
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          _buildStatRow(
            icon: Icons.calendar_today_outlined,
            label: 'متوسط الإنفاق اليومي',
            value:
                '${NumberFormat('#,##0', 'en').format(state.averageDailySpending / 100)} ج.م',
            color: appColors.blue,
          ),
          const Divider(height: 24),
          _buildStatRow(
            icon: Icons.trending_up_rounded,
            label: 'أعلى يوم إنفاقاً',
            value: state.highestSpendingDay != null
                ? DateFormat(
                    'dd MMM yyyy',
                    'ar',
                  ).format(state.highestSpendingDay!)
                : '-',
            color: appColors.orange,
          ),
          const Divider(height: 24),
          _buildStatRow(
            icon: Icons.attach_money_rounded,
            label: 'أعلى مبلغ يومي',
            value:
                '${NumberFormat('#,##0', 'en').format(state.highestSpendingAmount / 100)} ج.م',
            color: appColors.error,
          ),
          const Divider(height: 24),
          _buildStatRow(
            icon: Icons.receipt_long_outlined,
            label: 'عدد المعاملات',
            value: '${state.transactionCount}',
            color: appColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyles.font14BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
