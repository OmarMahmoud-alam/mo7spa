export 'package:mo7spa/features/accounting/loans/data/loan_math.dart'
    show calculateRemaining;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loan_card.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loan_empty_state.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/merge_loans_dialog.dart';
import 'package:mo7spa/features/accounting/people/presentation/screens/people_screen.dart';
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
  bool _isSelectionMode = false;
  List<String> _selectedLoanIds = [];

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

  void _toggleSelection(String loanId) {
    setState(() {
      if (_selectedLoanIds.contains(loanId)) {
        _selectedLoanIds.remove(loanId);
        if (_selectedLoanIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedLoanIds.add(loanId);
      }
    });
  }

  Future<void> _showMergeDialog() async {
    final selectedLoans = allTransactions
        .where((t) => _selectedLoanIds.contains(t.id))
        .toList();
    if (selectedLoans.length < 2) return;

    int totalAmount = 0;
    for (var loan in selectedLoans) {
      totalAmount += loan.amount;
    }

    final initialTitle = selectedLoans.first.loanTitle ?? "";
    final isGiven = selectedLoans.first.type == TransactionType.giveLoan;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => MergeLoansDialog(
        totalAmountInCents: totalAmount,
        initialTitle: initialTitle,
        isGiven: isGiven,
      ),
    );

    if (result != null && mounted) {
      final newTitle = result['title'] as String;
      final newNote = result['note'] as String?;

      context.read<TransactionsBloc>().add(
        MergeLoans(
          loanIds: List.from(_selectedLoanIds),
          newTitle: newTitle,
          newNote: newNote,
        ),
      );

      setState(() {
        _isSelectionMode = false;
        _selectedLoanIds.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: _isSelectionMode
            ? Text(
                "${_selectedLoanIds.length} محدد",
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              )
            : Text(
                "القروض",
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
        centerTitle: true,
        leading: _isSelectionMode
            ? IconButton(
                icon: Icon(Icons.close, color: appColors.textPrimary),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedLoanIds.clear();
                  });
                },
              )
            : IconButton(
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
        actions: _isSelectionMode && _selectedLoanIds.length >= 2
            ? [
                IconButton(
                  icon: Icon(
                    Icons.merge_type_rounded,
                    color: appColors.primary,
                  ),
                  onPressed: _showMergeDialog,
                  tooltip: "دمج القروض المحددة",
                ),
                const SizedBox(width: 8),
              ]
            : [
                IconButton(
                  icon: Icon(
                    Icons.people_alt_outlined,
                    color: appColors.primary,
                  ),
                  tooltip: "الأشخاص",
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PeopleScreen()),
                  ),
                ),
                const SizedBox(width: 8),
              ],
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
                isSelectionMode: _isSelectionMode,
                selectedLoanIds: _selectedLoanIds,
                onSelect: _toggleSelection,
                onLongPress: (id) {
                  if (!_isSelectionMode) {
                    setState(() {
                      _isSelectionMode = true;
                      _selectedLoanIds.add(id);
                    });
                  }
                },
              ),
              LoanList(
                loans: takenLoans,
                allTransactions: allTransactions,
                isGiven: false,
                isSelectionMode: _isSelectionMode,
                selectedLoanIds: _selectedLoanIds,
                onSelect: _toggleSelection,
                onLongPress: (id) {
                  if (!_isSelectionMode) {
                    setState(() {
                      _isSelectionMode = true;
                      _selectedLoanIds.add(id);
                    });
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class LoanList extends StatelessWidget {
  final List<TransactionModel> loans;
  final List<TransactionModel> allTransactions;
  final bool isGiven;
  final bool isSelectionMode;
  final List<String> selectedLoanIds;
  final Function(String) onSelect;
  final Function(String) onLongPress;

  const LoanList({
    super.key,
    required this.loans,
    required this.allTransactions,
    required this.isGiven,
    required this.isSelectionMode,
    required this.selectedLoanIds,
    required this.onSelect,
    required this.onLongPress,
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
          isSelectionMode: isSelectionMode,
          isSelected: selectedLoanIds.contains(loan.id),
          onTap: isSelectionMode ? () => onSelect(loan.id) : null,
          onLongPress: () => onLongPress(loan.id),
        );
      },
    );
  }
}
