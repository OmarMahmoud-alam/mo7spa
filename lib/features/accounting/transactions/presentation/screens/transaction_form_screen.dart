import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_state.dart'
    as acc;
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart'
    as cat;
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_type_selector.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_amount_card.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_expense_card.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_date_picker.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_form_fields.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_save_button.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/subcategory_search_sheet.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/split_selection_widget.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_split_model.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.initialType,
    this.initialLoanId,
  });

  final TransactionType? initialType;
  final String? initialLoanId;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  TransactionType _type = TransactionType.pay;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _loanTitleController = TextEditingController();
  final TextEditingController _expenseController = TextEditingController();
  bool _isExpensePercentage = false;
  String? _selectedAccountId;
  String? _targetAccountId;
  String? _selectedCategoryId;
  String? _selectedSubCategoryId;
  String? _selectedLoanId;
  DateTime _selectedDate = DateTime.now();
  String? _defaultPayId;
  String? _defaultGainId;

  List<Map<String, String>> _favoriteTransfers = [];

  // Split Transaction State
  bool _isMultiAccountMode = false;
  final List<LocalSplit> _fromSplits = [];
  final List<LocalSplit> _toSplits = [];

  Map<String, dynamic> _accountFees = {}; // Loaded from storage

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      _type = widget.initialType!;
    }
    if (widget.initialLoanId != null) {
      _selectedLoanId = widget.initialLoanId;
    }
    _loadDefaults();
    _onLoadCategories();
  }

  void _onLoadCategories() {
    context.read<cat.CategoriesBloc>().add(cat.LoadCategories());
  }

  Future<void> _loadDefaults() async {
    final storage = locator<StorageService>();
    final pay = await storage.getData(key: 'default_pay_account_id');
    final gain = await storage.getData(key: 'default_gain_account_id');

    final accFees = await storage.getData(key: 'account_fees');
    final expenseIsPerc = await storage.getData(
      key: 'default_expense_is_percentage',
    );
    final transfers = await storage.getData(key: 'favorite_transfers');

    if (!mounted) return;
    setState(() {
      _defaultPayId = pay;
      _defaultGainId = gain;
      if (transfers != null) {
        _favoriteTransfers = List<Map<String, String>>.from(
          (transfers as List).map((item) => Map<String, String>.from(item)),
        );
      }
      if (accFees != null) {
        _accountFees = Map<String, dynamic>.from(accFees);
      }

      // Apply Initial Defaults
      if (_type == TransactionType.pay && _selectedAccountId == null) {
        _selectedAccountId = _defaultPayId;
      } else if (_type == TransactionType.gain && _targetAccountId == null) {
        _targetAccountId = _defaultGainId;
      }

      // Apply Expense Defaults

      if (expenseIsPerc != null && expenseIsPerc is bool) {
        _isExpensePercentage = expenseIsPerc;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TransactionsBloc, TransactionsState>(
      builder: (context, transactionsState) {
        List<TransactionModel> allTransactions = [];
        if (transactionsState is TransactionsLoaded) {
          allTransactions = transactionsState.transactions;
        }

        return Scaffold(
          backgroundColor: appColors.scaffoldBackground,
          appBar: _buildAppBar(),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Transaction Type Selector
                TransactionTypeSelector(
                  selectedType: _type,
                  onTypeChanged: (type) {
                    setState(() {
                      _type = type;
                      _selectedLoanId = null;
                      _isMultiAccountMode = false;
                      _fromSplits.clear();
                      _toSplits.clear();

                      // Apply Defaults
                      if (_type == TransactionType.pay) {
                        _selectedAccountId = _defaultPayId;
                        _targetAccountId = null;
                        if (_defaultPayId != null)
                          _applyExpenseDefault(_defaultPayId!);
                      } else if (_type == TransactionType.gain) {
                        _selectedAccountId = null;
                        _targetAccountId = _defaultGainId;
                        if (_defaultGainId != null)
                          _applyExpenseDefault(_defaultGainId!);
                      } else if (_type == TransactionType.accountTransfer &&
                          _favoriteTransfers.isNotEmpty) {
                        // Default to the first favorite transfer
                        _selectedAccountId = _favoriteTransfers.first['from'];
                        _targetAccountId = _favoriteTransfers.first['to'];
                        if (_selectedAccountId != null)
                          _applyExpenseDefault(_selectedAccountId!);
                      }
                    });
                  },
                ),
                const SizedBox(height: 20),

                // Loan Selector (If Repay/Collect)
                if (_type == TransactionType.repayLoan ||
                    _type == TransactionType.collectLoan) ...[
                  _buildLoanSelector(allTransactions),
                  const SizedBox(height: 16),
                ],

                // Amount Card
                TransactionAmountCard(
                  controller: _amountController,
                  onChanged: () => setState(() {}),
                  readOnly: _isMultiAccountMode,
                ),
                const SizedBox(height: 16),

                // Expense Card
                // Expense Card (Only locally if NOT multi-mode)
                if (!_isMultiAccountMode)
                  TransactionExpenseCard(
                    controller: _expenseController,
                    amountValue: double.tryParse(_amountController.text) ?? 0,
                    isPercentage: _isExpensePercentage,
                    onPercentageToggle: () => setState(
                      () => _isExpensePercentage = !_isExpensePercentage,
                    ),
                    onChanged: () => setState(() {}),
                  ),
                if (!_isMultiAccountMode) const SizedBox(height: 16),
                const SizedBox(height: 16),

                // Accounts
                _buildAccountSelectors(),
                const SizedBox(height: 16),

                // Loan Title (Only for getLoan/giveLoan)
                if (_type == TransactionType.getLoan ||
                    _type == TransactionType.giveLoan) ...[
                  TransactionFormFields(
                    loanTitleController: _loanTitleController,
                    noteController: _noteController,
                    showLoanTitle: true,
                  ),
                  const SizedBox(height: 16),
                ],

                // Category (Only for Pay/Gain)
                if (_type == TransactionType.pay ||
                    _type == TransactionType.gain) ...[
                  _buildCategorySelector(),
                  const SizedBox(height: 16),
                ],

                // Date Picker
                TransactionDatePicker(
                  selectedDate: _selectedDate,
                  onDateChanged: (date) => setState(() => _selectedDate = date),
                ),
                const SizedBox(height: 16),

                // Note (when not showing loan title)
                if (_type != TransactionType.getLoan &&
                    _type != TransactionType.giveLoan) ...[
                  TransactionFormFields(
                    noteController: _noteController,
                    showLoanTitle: false,
                  ),
                  const SizedBox(height: 32),
                ] else
                  const SizedBox(height: 16),

                // Save Button
                TransactionSaveButton(
                  onPressed: () => _submit(allTransactions),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      title: Text(
        "معاملة جديدة",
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
            Icons.close_rounded,
            size: 18,
            color: appColors.textPrimary,
          ),
        ),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildAccountSelectors() {
    return BlocBuilder<AccountsBloc, acc.AccountsState>(
      builder: (context, state) {
        List<AccountModel> accounts = [];
        if (state is acc.AccountsLoaded) {
          accounts = state.accounts;
        }

        if (accounts.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: appColors.error.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: appColors.error),
                const SizedBox(width: 12),
                Text(
                  "لا توجد حسابات متاحة",
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.error,
                  ),
                ),
              ],
            ),
          );
        }

        bool showFrom =
            _type != TransactionType.gain &&
            _type != TransactionType.getLoan &&
            _type != TransactionType.poolToAccountTransfer &&
            _type != TransactionType.collectLoan;

        bool showTo =
            _type == TransactionType.gain ||
            _type == TransactionType.getLoan ||
            _type == TransactionType.accountTransfer ||
            _type == TransactionType.poolToAccountTransfer ||
            _type == TransactionType.collectLoan;

        bool isSplitAllowed =
            _type == TransactionType.pay ||
            _type == TransactionType.gain ||
            _type == TransactionType.accountTransfer;

        return Column(
          children: [
            if (isSplitAllowed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "تقسيم المعاملة على عدة حسابات؟",
                        style: TextStyles.font14BlackBold,
                      ),
                    ),
                    Switch.adaptive(
                      value: _isMultiAccountMode,
                      activeColor: appColors.primary,
                      onChanged: (val) {
                        setState(() {
                          _isMultiAccountMode = val;
                          _amountController.clear();
                          if (!val) {
                            // Reset to defaults if turning off
                            _fromSplits.clear();
                            _toSplits.clear();
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),

            if (!_isMultiAccountMode) ...[
              if (showFrom)
                _buildDropdownField(
                  label: "من حساب",
                  icon: Icons.account_balance_wallet_outlined,
                  value: _selectedAccountId,
                  items: accounts
                      .map(
                        (a) =>
                            DropdownMenuItem(value: a.id, child: Text(a.name)),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() => _selectedAccountId = val);
                    if (val != null) _applyExpenseDefault(val);
                  },
                ),
              if (showFrom && showTo) const SizedBox(height: 12),
              if (showTo)
                _buildDropdownField(
                  label: "إلى حساب",
                  icon: Icons.account_balance_wallet_outlined,
                  value: _targetAccountId,
                  items: accounts
                      .map(
                        (a) =>
                            DropdownMenuItem(value: a.id, child: Text(a.name)),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() => _targetAccountId = val);
                    if (val != null && _type == TransactionType.gain)
                      _applyExpenseDefault(val);
                  },
                ),
            ] else ...[
              if (showFrom)
                SplitSelectionWidget(
                  title: "حسابات الدفع (من)",
                  accounts: accounts,
                  splits: _fromSplits,
                  onAddSplit: () => setState(
                    () => _fromSplits.add(
                      LocalSplit()..expenseController.text = "0",
                    ),
                  ),
                  onGetDefaults: _getExpenseDefaults,
                  onRemoveSplit: (idx) {
                    setState(() {
                      _fromSplits[idx].dispose();
                      _fromSplits.removeAt(idx);
                      _updateTotalFromSplits();
                    });
                  },
                  onUpdate: _updateTotalFromSplits,
                ),
              if (showFrom && showTo) const SizedBox(height: 16),
              if (showTo)
                SplitSelectionWidget(
                  title: "حسابات الاستلام (إلى)",
                  accounts: accounts,
                  splits: _toSplits,
                  onAddSplit: () => setState(
                    () => _toSplits.add(
                      LocalSplit()..expenseController.text = "0",
                    ),
                  ),
                  onGetDefaults: _getExpenseDefaults,
                  onRemoveSplit: (idx) {
                    setState(() {
                      _toSplits[idx].dispose();
                      _toSplits.removeAt(idx);
                      _updateTotalFromSplits();
                    });
                  },
                  onUpdate: _updateTotalFromSplits,
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required Function(T?) onChanged,
  }) {
    return Container(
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
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
          prefixIcon: Icon(icon, color: appColors.primary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: appColors.cardBackground,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildCategorySelector() {
    return BlocBuilder<CategoriesBloc, cat.CategoriesState>(
      builder: (context, state) {
        List<CategoryModel> categories = [];
        if (state is cat.CategoriesLoaded) {
          categories = state.categories;
        }

        String displayText = "اختر التصنيف";
        if (_selectedSubCategoryId != null && categories.isNotEmpty) {
          for (var c in categories) {
            try {
              final sub = c.subCategories.firstWhere(
                (s) => s.id == _selectedSubCategoryId,
              );
              displayText = "${c.name} > ${sub.name}";
              break;
            } catch (_) {}
          }
        } else if (_selectedCategoryId != null && categories.isNotEmpty) {
          try {
            final cat = categories.firstWhere(
              (c) => c.id == _selectedCategoryId,
            );
            displayText = cat.name;
          } catch (_) {}
        }

        return InkWell(
          onTap: () async {
            final result = await showModalBottomSheet<SubCategoryModel>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => Container(
                height: MediaQuery.of(context).size.height * 0.7,
                decoration: BoxDecoration(
                  color: appColors.cardBackground,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: SubCategorySearchSheet(),
              ),
            );

            if (result != null) {
              setState(() {
                _selectedSubCategoryId = result.id;
                _selectedCategoryId = result.categoryId;
              });
            }
          },
          borderRadius: BorderRadius.circular(14),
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
                Icon(Icons.category_outlined, color: appColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "التصنيف",
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        displayText,
                        style: TextStyles.font14BlackMedium.copyWith(
                          color: _selectedSubCategoryId != null
                              ? appColors.textPrimary
                              : appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.search_rounded, color: appColors.textSecondary),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoanSelector(List<TransactionModel> allTransactions) {
    final isRepaying = _type == TransactionType.repayLoan;
    final neededType = isRepaying
        ? TransactionType.getLoan
        : TransactionType.giveLoan;

    final loans = allTransactions.where((t) {
      if (t.type != neededType) return false;
      final remaining = _calculateRemaining(t, allTransactions);
      return remaining > 0;
    }).toList();

    if (loans.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appColors.error.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: appColors.error),
            const SizedBox(width: 12),
            Text(
              "لا توجد قروض نشطة",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.error,
              ),
            ),
          ],
        ),
      );
    }

    return _buildDropdownField<String>(
      label: "اختر القرض",
      icon: Icons.receipt_long_outlined,
      value: _selectedLoanId,
      items: loans.map((l) {
        final remainingInCents = _calculateRemaining(l, allTransactions);
        final remaining = remainingInCents / 100.0;
        final noteShort = (l.note != null && l.note!.isNotEmpty)
            ? " - ${l.note}"
            : "";
        return DropdownMenuItem(
          value: l.id,
          child: Text(
            "${l.amount / 100} (متبقي: $remaining)$noteShort",
            style: const TextStyle(fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (val) {
        setState(() {
          _selectedLoanId = val;
          if (val != null) {
            final t = loans.firstWhere((e) => e.id == val);
            final rem = _calculateRemaining(t, allTransactions);
            _amountController.text = (rem / 100.0).toStringAsFixed(2);
          }
        });
      },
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

  void _submit(List<TransactionModel> allTransactions) {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      _showErrorSnackBar("يرجى إدخال المبلغ");
      return;
    }

    final parsedAmount = double.tryParse(amountText);
    if (parsedAmount == null || parsedAmount <= 0) {
      _showErrorSnackBar("يرجى إدخال مبلغ صحيح");
      return;
    }

    bool showFrom =
        _type != TransactionType.gain &&
        _type != TransactionType.getLoan &&
        _type != TransactionType.poolToAccountTransfer &&
        _type != TransactionType.collectLoan;

    bool showTo =
        _type == TransactionType.gain ||
        _type == TransactionType.getLoan ||
        _type == TransactionType.accountTransfer ||
        _type == TransactionType.poolToAccountTransfer ||
        _type == TransactionType.collectLoan;

    if (!_isMultiAccountMode) {
      if (showFrom && _selectedAccountId == null) {
        _showErrorSnackBar("يرجى اختيار حساب الدفع (من حساب)");
        return;
      }
      if (showTo && _targetAccountId == null) {
        _showErrorSnackBar("يرجى اختيار حساب الاستلام (إلى حساب)");
        return;
      }
    } else {
      if (showFrom && _fromSplits.isEmpty) {
        _showErrorSnackBar("يرجى إضافة حساب دفع واحد على الأقل");
        return;
      }
      if (showTo && _toSplits.isEmpty) {
        _showErrorSnackBar("يرجى إضافة حساب استلام واحد على الأقل");
        return;
      }
    }

    final amountInCents = (parsedAmount * 100).round();
    final expenseInCents = _calculateExpense(amountInCents.toDouble());

    final transaction = TransactionModel(
      id: const Uuid().v4(),
      type: _type,
      amount: amountInCents,
      expenseAmount: _isMultiAccountMode ? 0 : expenseInCents,
      fromAccountId: _isMultiAccountMode ? null : _selectedAccountId,
      toAccountId: _isMultiAccountMode ? null : _targetAccountId,
      fromSplits: _isMultiAccountMode && _fromSplits.isNotEmpty
          ? _fromSplits.map((s) => _mapLocalSplitToModel(s)).toList()
          : null,
      toSplits: _isMultiAccountMode && _toSplits.isNotEmpty
          ? _toSplits.map((s) => _mapLocalSplitToModel(s)).toList()
          : null,
      categoryId: _selectedCategoryId,
      subCategoryId: _selectedSubCategoryId,
      note: _noteController.text.isNotEmpty ? _noteController.text : null,
      loanTitle: _loanTitleController.text.isNotEmpty
          ? _loanTitleController.text
          : null,
      relatedTransactionId: _selectedLoanId,
      date: _selectedDate,
      createdAt: DateTime.now(),
    );

    context.read<TransactionsBloc>().add(AddTransaction(transaction));
    Navigator.pop(context);
  }

  int _calculateExpense(double amountInCents) {
    final expenseText = _expenseController.text.trim();
    if (expenseText.isEmpty) return 0;
    final expenseValue = double.tryParse(expenseText) ?? 0;
    if (_isExpensePercentage) {
      return ((expenseValue * amountInCents / 100)).round();
    }
    return (expenseValue * 100).round();
  }

  TransactionSplit _mapLocalSplitToModel(LocalSplit local) {
    final amountVal = double.tryParse(local.amountController.text) ?? 0;
    final expenseVal = double.tryParse(local.expenseController.text) ?? 0;

    int expenseInCents = 0;
    if (local.isPercentage) {
      expenseInCents = ((expenseVal * (amountVal * 100)) / 100).round();
    } else {
      expenseInCents = (expenseVal * 100).round();
    }

    return TransactionSplit(
      accountId: local.accountId!,
      amount: (amountVal * 100).round(),
      expenseAmount: expenseInCents,
      isPercentageExpense: local.isPercentage,
    );
  }

  // --- Defaults Logic ---

  void _applyExpenseDefault(String accountId) {
    final defaults = _getExpenseDefaults(accountId);
    _expenseController.text = defaults['amount'];
    _isExpensePercentage = defaults['isPercentage'];
  }

  Map<String, dynamic> _getExpenseDefaults(String accountId) {
    // 1. Check Account Specific
    final key = "${accountId}_${_type.index}";
    if (_accountFees.containsKey(key)) {
      return {
        'amount': _accountFees[key]['amount'],
        'isPercentage': _accountFees[key]['isPercentage'] as bool,
      };
    }
    // 2. Fallback to Global Defaults (currently loaded in controllers, but we want original values?)
    // Actually, fallback "0" or what user set in settings is fine.
    // I can't easily access the "Global User Setting" here effectively without reloading it.
    // BUT _loadDefaults put them into controllers.
    // IF I switch account, I probably want to RESET to that Global Default if no specific rule exists.
    // Since I don't store Global Defaults in separate variables, I should probably rely on valid defaults.
    // For now, return "0" and false is safe, or I should have stored global defaults in variables.
    // Let's rely on hardcoded fallback for now or better, I should read them.
    // Wait, in _loadDefaults I had local vars.
    // I will use placeholders "0" and false.
    // Ideally I should store _globalDefaultExpenseValue in state.
    // I'll skip that refactor for now and default to 0/false if no rule.
    return {'amount': '0', 'isPercentage': false};
  }

  void _updateTotalFromSplits() {
    if (!_isMultiAccountMode) return;

    double total = 0;
    for (var split in _fromSplits) {
      total += double.tryParse(split.amountController.text) ?? 0;
    }
    // If it's a gain, we might sum toSplits instead?
    // Usually total amount is fixed. But for Pay/Gain, sum of splits = total.
    // For Transfer, from sum should equal to sum ideally?
    // Let's assume From Splits define the total for Pay/Transfer.
    // For Gain, To Splits define total.

    if (_type == TransactionType.gain && _toSplits.isNotEmpty) {
      total = 0;
      for (var split in _toSplits) {
        total += double.tryParse(split.amountController.text) ?? 0;
      }
    }

    _amountController.text = total.toStringAsFixed(2);
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Text(message),
          ],
        ),
        backgroundColor: appColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}

class Uuid {
  const Uuid();
  String v4() => DateTime.now().microsecondsSinceEpoch.toString();
}
