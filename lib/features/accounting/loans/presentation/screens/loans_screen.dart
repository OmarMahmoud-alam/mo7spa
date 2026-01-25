import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:intl/intl.dart';

class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen>
    with SingleTickerProviderStateMixin {
  List<TransactionModel> allTransactions = [];
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionsBloc>().add(LoadTransactions());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "القروض",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: appColors.textPrimary,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: LinearGradient(
                  colors: [appColors.primary, appColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: appColors.textSecondary,
              labelStyle: TextStyles.font14BlackBold,
              unselectedLabelStyle: TextStyles.font14BlackMedium,
              tabs: const [
                Tab(text: "قروض مُعطاة"),
                Tab(text: "قروض مأخوذة"),
              ],
            ),
          ),
        ),
      ),
      body: BlocBuilder<TransactionsBloc, TransactionsState>(
        builder: (context, state) {
          if (state is TransactionsLoaded) {
            allTransactions = state.transactions;
          } else if (state is TransactionsLoading) {
            return Center(
              child: CircularProgressIndicator(color: appColors.primary),
            );
          }

          final givenLoans = allTransactions
              .where(
                (t) =>
                    t.type == TransactionType.giveLoan &&
                    _calculateRemaining(t, allTransactions) > 0,
              )
              .toList();

          final takenLoans = allTransactions
              .where(
                (t) =>
                    t.type == TransactionType.getLoan &&
                    _calculateRemaining(t, allTransactions) > 0,
              )
              .toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildLoanList(context, givenLoans, allTransactions, true),
              _buildLoanList(context, takenLoans, allTransactions, false),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoanList(
    BuildContext context,
    List<TransactionModel> loans,
    List<TransactionModel> allTransactions,
    bool isGiven,
  ) {
    if (loans.isEmpty) {
      return _buildEmptyState(isGiven);
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      itemCount: loans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final loan = loans[index];
        return _buildLoanCard(context, loan, allTransactions, isGiven);
      },
    );
  }

  Widget _buildLoanCard(
    BuildContext context,
    TransactionModel loan,
    List<TransactionModel> allTransactions,
    bool isGiven,
  ) {
    final remainingInCents = _calculateRemaining(loan, allTransactions);
    final totalInCents = loan.amount;
    final paidInCents = totalInCents - remainingInCents;
    final progress = paidInCents / totalInCents;

    final remaining = remainingInCents / 100.0;
    final total = totalInCents / 100.0;
    final paid = paidInCents / 100.0;

    final color = isGiven ? appColors.success : appColors.error;

    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isGiven
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.loanTitle ?? "",
                      style: TextStyles.font14BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('dd MMM yyyy', 'ar').format(loan.date),
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isGiven ? "مُعطى" : "مأخوذ",
                  style: TextStyles.font12BlackBold.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Progress Bar
          Container(
            height: 8,
            width: double.infinity,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress.clamp(0, 1),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Amount Details
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildAmountDetail(
                "الإجمالي",
                NumberFormat('#,##0.00', 'en').format(total),
                appColors.textSecondary,
              ),
              _buildAmountDetail(
                "المسدد",
                NumberFormat('#,##0.00', 'en').format(paid),
                appColors.success,
              ),
              _buildAmountDetail(
                "المتبقي",
                NumberFormat('#,##0.00', 'en').format(remaining),
                color,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Note Section
          if (loan.note != null && loan.note!.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: appColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.note_alt_outlined,
                    size: 16,
                    color: appColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      loan.note!,
                      style: TextStyles.font12BlackBold.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Action Button
          SizedBox(
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withOpacity(0.8)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider.value(
                            value: context.read<TransactionsBloc>(),
                          ),
                          BlocProvider.value(
                            value: context.read<AccountsBloc>(),
                          ),
                        ],
                        child: TransactionFormScreen(
                          initialType: isGiven
                              ? TransactionType.collectLoan
                              : TransactionType.repayLoan,
                          initialLoanId: loan.id,
                        ),
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isGiven ? Icons.call_received : Icons.call_made,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isGiven ? "تحصيل" : "سداد",
                      style: TextStyles.font14BlackBold.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountDetail(String label, String amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(amount, style: TextStyles.font14BlackBold.copyWith(color: color)),
      ],
    );
  }

  Widget _buildEmptyState(bool isGiven) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: (isGiven ? appColors.success : appColors.error)
                    .withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isGiven
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 56,
                color: isGiven ? appColors.success : appColors.error,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isGiven ? "لا توجد قروض مُعطاة" : "لا توجد قروض مأخوذة",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isGiven
                  ? "القروض التي أعطيتها ستظهر هنا"
                  : "القروض التي أخذتها ستظهر هنا",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  int _calculateRemaining(
    TransactionModel loan,
    List<TransactionModel> allTransactions,
  ) {
    final repayments = allTransactions.where(
      (t) => t.relatedTransactionId == loan.id,
    );
    int repaid = 0;
    for (var r in repayments) {
      repaid += r.amount;
    }
    return loan.amount - repaid;
  }
}
