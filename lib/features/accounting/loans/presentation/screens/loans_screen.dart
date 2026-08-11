import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loan_card.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loan_empty_state.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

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
                    calculateRemaining(t, allTransactions) > 0,
              )
              .toList();

          final takenLoans = allTransactions
              .where(
                (t) =>
                    t.type == TransactionType.getLoan &&
                    calculateRemaining(t, allTransactions) > 0,
              )
              .toList();

          return TabBarView(
            controller: _tabController,
            children: [
              LoanList(
                loans: givenLoans,
                allTransactions: allTransactions,
                isGiven: true,
              ),
              LoanList(
                loans: takenLoans,
                allTransactions: allTransactions,
                isGiven: false,
              ),
            ],
          );
        },
      ),
    );
  }
}

int calculateRemaining(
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

class LoanList extends StatelessWidget {
  final List<TransactionModel> loans;
  final List<TransactionModel> allTransactions;
  final bool isGiven;

  const LoanList({
    super.key,
    required this.loans,
    required this.allTransactions,
    required this.isGiven,
  });

  @override
  Widget build(BuildContext context) {
    if (loans.isEmpty) {
      return LoanEmptyState(isGiven: isGiven);
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      itemCount: loans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final loan = loans[index];
        return LoanCard(
          loan: loan,
          allTransactions: allTransactions,
          isGiven: isGiven,
        );
      },
    );
  }
}
