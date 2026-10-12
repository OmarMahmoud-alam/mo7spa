import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/analysis/data/models/analysis_models.dart';
import 'package:mo7spa/features/accounting/analysis/data/services/analysis_calculator.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';

part 'analysis_event.dart';
part 'analysis_state.dart';

class AnalysisBloc extends Bloc<AnalysisEvent, AnalysisState> {
  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;
  final AccountRepository _accountRepo;
  final AccountingService _accountingService;
  final AnalysisCalculator _calculator = const AnalysisCalculator();

  // Current filter state
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _endDate = DateTime.now();
  String? _categoryId;
  String? _accountId;
  TransactionType? _transactionType;

  AnalysisBloc({
    required TransactionRepository transactionRepo,
    required CategoryRepository categoryRepo,
    required AccountRepository accountRepo,
    required AccountingService accountingService,
  }) : _transactionRepo = transactionRepo,
       _accountingService = accountingService,
       _categoryRepo = categoryRepo,
       _accountRepo = accountRepo,
       super(const AnalysisInitial()) {
    on<LoadAnalysis>(_onLoadAnalysis);
    on<FilterByDateRange>(_onFilterByDateRange);
    on<FilterByCategory>(_onFilterByCategory);
    on<FilterByAccount>(_onFilterByAccount);
    on<FilterByTransactionType>(_onFilterByTransactionType);
  }

  /// All accounts, for the filter dropdown.
  List<AccountModel> getAccounts() => _accountRepo.getAll();

  /// All categories, for the filter dropdown.
  List<CategoryModel> getCategories() => _categoryRepo.getAll();

  // Current filter getters
  DateTime get currentStartDate => _startDate;
  DateTime get currentEndDate => _endDate;
  String? get currentCategoryId => _categoryId;
  String? get currentAccountId => _accountId;

  void _onLoadAnalysis(LoadAnalysis event, Emitter<AnalysisState> emit) {
    _recalculate(emit, () {
      if (event.startDate != null) _startDate = event.startDate!;
      if (event.endDate != null) _endDate = event.endDate!;
      _categoryId = event.categoryId;
      _accountId = event.accountId;
      _transactionType = event.transactionType;
    });
  }

  void _onFilterByDateRange(
    FilterByDateRange event,
    Emitter<AnalysisState> emit,
  ) {
    _recalculate(emit, () {
      _startDate = event.startDate;
      _endDate = event.endDate;
    });
  }

  void _onFilterByCategory(
    FilterByCategory event,
    Emitter<AnalysisState> emit,
  ) {
    _recalculate(emit, () => _categoryId = event.categoryId);
  }

  void _onFilterByAccount(FilterByAccount event, Emitter<AnalysisState> emit) {
    _recalculate(emit, () => _accountId = event.accountId);
  }

  void _onFilterByTransactionType(
    FilterByTransactionType event,
    Emitter<AnalysisState> emit,
  ) {
    _recalculate(emit, () => _transactionType = event.type);
  }

  /// Emits loading, applies [updateFilters], then emits the recalculated
  /// analysis (or an error).
  void _recalculate(
    Emitter<AnalysisState> emit,
    void Function() updateFilters,
  ) {
    emit(const AnalysisLoading());
    try {
      updateFilters();
      emit(_calculateAnalysis());
    } catch (e) {
      emit(AnalysisError(e.toString()));
    }
  }

  AnalysisLoaded _calculateAnalysis() {
    final transactions = _calculator.applyFilters(
      _transactionRepo.getAll(),
      startDate: _startDate,
      endDate: _endDate,
      categoryId: _categoryId,
      accountId: _accountId,
      transactionType: _transactionType,
    );

    final (totalIncome, totalExpense) = _calculator.totals(
      transactions,
      accountId: _accountId,
    );

    final categoryBreakdown = _calculator.categoryBreakdown(
      transactions,
      _categoryRepo.getAll(),
      accountId: _accountId,
    );
    final (avgDaily, highestDay, highestAmount) = _calculator.spendingStats(
      transactions,
      _startDate,
      _endDate,
      accountId: _accountId,
    );

    return AnalysisLoaded(
      startDate: _startDate,
      endDate: _endDate,
      categoryId: _categoryId,
      accountId: _accountId,
      transactionType: _transactionType,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      netBalance: totalIncome - totalExpense,
      transactionCount: transactions.length,
      categoryBreakdown: categoryBreakdown,
      dailyTrend: _calculator.trend(
        transactions,
        _startDate,
        _endDate,
        accountId: _accountId,
      ),
      accountBalances: _calculator.accountBalances(
        _accountRepo.getAll(),
        _accountingService.getAccountBalance,
      ),
      averageDailySpending: avgDaily,
      highestSpendingDay: highestDay,
      highestSpendingAmount: highestAmount,
      topCategories: categoryBreakdown.take(5).toList(),
    );
  }
}
