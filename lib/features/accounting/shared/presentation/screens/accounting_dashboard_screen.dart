import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_state.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart'
    as tx;
import 'package:mo7spa/features/accounting/analysis/presentation/blocs/analysis_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/bottomsheet/transation_bottom.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/screens/accounts_screen.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loans_screen.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';
import 'accounting_settings_screen.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/screens/analysis_screen.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/all_transactions_screen.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:intl/intl.dart';

class AccountingDashboardScreen extends StatefulWidget {
  const AccountingDashboardScreen({super.key});

  @override
  State<AccountingDashboardScreen> createState() =>
      _AccountingDashboardScreenState();
}

class _AccountingDashboardScreenState extends State<AccountingDashboardScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.read<AccountsBloc>().add(LoadAccounts());
    context.read<TransactionsBloc>().add(tx.LoadTransactions());
    context.read<CategoriesBloc>().add(LoadCategories());
    context.read<PoolsBloc>().add(LoadPools());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "المحاسبة",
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
              icon: Icon(Icons.settings_outlined, color: appColors.textPrimary),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AccountingSettingsScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Total Balance Card
            _buildTotalBalanceCard(),
            const SizedBox(height: 24),

            // Quick Actions
            _buildQuickActions(context),
            const SizedBox(height: 24),

            // Recent Transactions Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "آخر المعاملات",
                  style: TextStyles.font16BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(
                              value: context.read<CategoriesBloc>(),
                            ),
                          ],
                          child: const AllTransactionsScreen(),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    "عرض الكل",
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Recent Transactions List
            _buildRecentTransactions(),
          ],
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [appColors.primary, appColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: appColors.primary.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider(
                  create: (_) => locator<AnalysisBloc>(),
                  child: const AnalysisScreen(),
                ),
              ),
            );
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Icon(
            Icons.analytics_outlined,
            color: appColors.white,
            size: 28,
          ),
        ),
      ),
    );
  }

  Widget _buildTotalBalanceCard() {
    return BlocBuilder<AccountsBloc, AccountsState>(
      builder: (context, state) {
        int total = 0;
        if (state is AccountsLoaded) {
          total = state.balances.values.fold(0, (sum, val) => sum + val);
        }
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AccountsScreen()),
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [appColors.primary, appColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: appColors.primary.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "إجمالي الرصيد",
                      style: TextStyles.font14BlackMedium.copyWith(
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      NumberFormat('#,##0.00', 'en').format(total / 100),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Tajawal',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        "ج.م",
                        style: TextStyles.font14BlackMedium.copyWith(
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.touch_app_outlined,
                        size: 14,
                        color: Colors.white.withOpacity(0.8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "اضغط لعرض الحسابات",
                        style: TextStyles.font12BlackLight.copyWith(
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          /* _actionButton(
            context,
            "التحليلات",
            Icons.analytics_outlined,
            appColors.primary,
            TransactionType.pay,
            onTap: () {
            
            },
          ), */
          _actionButton(
            context,
            "القروض",
            Icons.account_balance_outlined,
            appColors.orange,
            TransactionType.getLoan,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoansScreen()),
              );
            },
          ),
          _actionButton(
            context,
            "صرف",
            Icons.arrow_upward_rounded,
            appColors.error,
            TransactionType.pay,
          ),
          _actionButton(
            context,
            "إيراد",
            Icons.arrow_downward_rounded,
            appColors.success,
            TransactionType.gain,
          ),
          _actionButton(
            context,
            "تحويل",
            Icons.swap_horiz_rounded,
            appColors.blue,
            TransactionType.accountTransfer,
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    TransactionType type, {
    Function()? onTap,
  }) {
    return InkWell(
      onTap:
          onTap ??
          () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: context.read<AccountsBloc>()),
                    BlocProvider.value(value: context.read<TransactionsBloc>()),
                    BlocProvider.value(value: context.read<CategoriesBloc>()),
                  ],
                  child: TransactionFormScreen(initialType: type),
                ),
              ),
            );
          },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withOpacity(0.2), width: 1),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyles.font12BlackBold.copyWith(
                color: appColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions() {
    return BlocBuilder<TransactionsBloc, tx.TransactionsState>(
      builder: (context, state) {
        if (state is tx.TransactionsLoaded) {
          if (state.transactions.isEmpty) {
            return _buildEmptyState();
          }

          // Show max 5 recent transactions
          final recentTransactions = state.transactions.take(5).toList();

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentTransactions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final t = recentTransactions[index];
              return _buildTransactionCard(context, t);
            },
          );
        }
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }

  Widget _buildTransactionCard(BuildContext context, TransactionModel t) {
    final isPositive =
        t.type == TransactionType.gain ||
        t.type == TransactionType.getLoan ||
        t.type == TransactionType.collectLoan ||
        t.type == TransactionType.poolToAccountTransfer;

    final color = isPositive ? appColors.success : appColors.error;

    return GestureDetector(
      onTap: () {
        showTransactionDetails(
          context,
          t,
          accounts: context.read<AccountsBloc>().getAll(),
          categories: context.read<CategoriesBloc>().getAll(),
          pools: context.read<PoolsBloc>().getAll(),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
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
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isPositive
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (t.note?.isEmpty ?? true) ? _getTypeLabel(t.type) : t.note!,
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMM yyyy', 'ar').format(t.date),
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "${isPositive ? '+' : '-'}${NumberFormat('#,##0.00', 'en').format(t.amount / 100)}",
                  style: TextStyles.font14BlackBold.copyWith(color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  "ج.م",
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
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
        return "إيداع في صندوق";
      case TransactionType.poolToAccountTransfer:
        return "سحب من صندوق";
    }
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appColors.shadow.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: appColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: appColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "لا توجد معاملات حتى الآن",
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "ابدأ بإضافة معاملتك الأولى",
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
