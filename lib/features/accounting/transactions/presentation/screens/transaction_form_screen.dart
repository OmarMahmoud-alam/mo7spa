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
import 'package:intl/intl.dart';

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

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      _type = widget.initialType!;
    }
    if (widget.initialLoanId != null) {
      _selectedLoanId = widget.initialLoanId;
    }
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
          appBar: AppBar(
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
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Transaction Type Selector
                _buildTypeSelector(),
                const SizedBox(height: 20),

                // Loan Selector (If Repay/Collect)
                if (_type == TransactionType.repayLoan ||
                    _type == TransactionType.collectLoan) ...[
                  _buildLoanSelector(allTransactions),
                  const SizedBox(height: 16),
                ],

                // Amount Card
                // Amount Card
                _buildAmountCard(),
                const SizedBox(height: 16),

                // Expense Card
                _buildExpenseCard(),
                const SizedBox(height: 16),

                // Accounts
                _buildAccountSelectors(),
                const SizedBox(height: 16),

                // Loan Title (Only for getLoan/giveLoan)
                if (_type == TransactionType.getLoan ||
                    _type == TransactionType.giveLoan) ...[
                  _buildLoanTitleField(),
                  const SizedBox(height: 16),
                ],

                // Category (Only for Pay/Gain)
                if (_type == TransactionType.pay ||
                    _type == TransactionType.gain) ...[
                  _buildCategorySelector(),
                  const SizedBox(height: 16),
                ],

                // Date Picker
                _buildDatePicker(),
                const SizedBox(height: 16),

                // Note
                _buildNoteField(),
                const SizedBox(height: 32),

                // Save Button
                _buildSaveButton(allTransactions),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTypeSelector() {
    final types = [
      (TransactionType.pay, "صرف", Icons.arrow_upward_rounded, appColors.error),
      (
        TransactionType.gain,
        "إيراد",
        Icons.arrow_downward_rounded,
        appColors.success,
      ),
      (
        TransactionType.accountTransfer,
        "تحويل",
        Icons.swap_horiz_rounded,
        appColors.blue,
      ),
      (TransactionType.getLoan, "استلام قرض", Icons.money, appColors.orange),
      (
        TransactionType.giveLoan,
        "إعطاء قرض",
        Icons.monetization_on,
        appColors.purple,
      ),
      (TransactionType.repayLoan, "سداد قرض", Icons.payment, appColors.error),
      (
        TransactionType.collectLoan,
        "تحصيل قرض",
        Icons.receipt,
        appColors.success,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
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
          Text(
            "نوع المعاملة",
            style: TextStyles.font14BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: types.map((t) {
              final isSelected = _type == t.$1;
              return InkWell(
                onTap: () {
                  setState(() {
                    _type = t.$1;
                    _selectedLoanId = null;
                  });
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(colors: [t.$4, t.$4.withOpacity(0.8)])
                        : null,
                    color: isSelected ? null : t.$4.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: t.$4.withOpacity(isSelected ? 0 : 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        t.$3,
                        size: 18,
                        color: isSelected ? Colors.white : t.$4,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        t.$2,
                        style: TextStyles.font12BlackBold.copyWith(
                          color: isSelected ? Colors.white : t.$4,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            appColors.primary.withOpacity(0.1),
            appColors.primary.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "المبلغ",
            style: TextStyles.font14BlackBold.copyWith(
              color: appColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: TextStyles.font22BlackBlack.copyWith(
                    color: appColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: "0.00",
                    hintStyle: TextStyles.font22BlackBlack.copyWith(
                      color: appColors.textSecondary.withOpacity(0.5),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Text(
                "ج.م",
                style: TextStyles.font16BlackBold.copyWith(
                  color: appColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseCard() {
    final hasExpense =
        _expenseController.text.isNotEmpty &&
        (double.tryParse(_expenseController.text) ?? 0) > 0;
    final expenseValue = double.tryParse(_expenseController.text) ?? 0;
    final amountValue = double.tryParse(_amountController.text) ?? 0;
    final calculatedExpense = _isExpensePercentage
        ? (expenseValue * amountValue / 100)
        : expenseValue;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            appColors.orange.withOpacity(0.1),
            appColors.orange.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appColors.orange.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "تكاليف إضافية",
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.orange,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "(اختياري)",
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: _expenseController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: TextStyles.font22BlackBlack.copyWith(
                    color: appColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: "0.00",
                    hintStyle: TextStyles.font22BlackBlack.copyWith(
                      color: appColors.textSecondary.withOpacity(0.5),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (_isExpensePercentage && hasExpense)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    "= ${calculatedExpense.toStringAsFixed(0)} ج.م",
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.success,
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () => setState(
                  () => _isExpensePercentage = !_isExpensePercentage,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: appColors.orange.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _isExpensePercentage ? "%" : "ج.م",
                    style: TextStyles.font16BlackBold.copyWith(
                      color: appColors.orange,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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
            _type != TransactionType.collectLoan &&
            _type != TransactionType.repayLoan;
        bool showTo =
            _type == TransactionType.gain ||
            _type == TransactionType.getLoan ||
            _type == TransactionType.accountTransfer ||
            _type == TransactionType.poolToAccountTransfer ||
            _type == TransactionType.collectLoan ||
            _type == TransactionType.repayLoan;

        return Column(
          children: [
            if (showFrom)
              _buildDropdownField(
                label: "من حساب",
                icon: Icons.account_balance_wallet_outlined,
                value: _selectedAccountId,
                items: accounts
                    .map(
                      (a) => DropdownMenuItem(value: a.id, child: Text(a.name)),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedAccountId = val),
              ),
            if (showFrom && showTo) const SizedBox(height: 12),
            if (showTo)
              _buildDropdownField(
                label: "إلى حساب",
                icon: Icons.account_balance_wallet_outlined,
                value: _targetAccountId,
                items: accounts
                    .map(
                      (a) => DropdownMenuItem(value: a.id, child: Text(a.name)),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _targetAccountId = val),
              ),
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
                child: SubCategorySearchSheet(categories: categories),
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

  Widget _buildDatePicker() {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          setState(() => _selectedDate = picked);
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
            Icon(Icons.calendar_today_outlined, color: appColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "التاريخ",
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMMM yyyy', 'ar').format(_selectedDate),
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.edit_calendar_outlined, color: appColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildLoanTitleField() {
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
      child: TextField(
        controller: _loanTitleController,
        decoration: InputDecoration(
          labelText: "اسم القرض (اختياري)",
          labelStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
          prefixIcon: Icon(Icons.label_outline, color: appColors.primary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: appColors.cardBackground,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildNoteField() {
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
      child: TextField(
        controller: _noteController,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: "ملاحظات",
          labelStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(bottom: 48),
            child: Icon(Icons.note_outlined, color: appColors.primary),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: appColors.cardBackground,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildSaveButton(List<TransactionModel> allTransactions) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [appColors.primary, appColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: appColors.primary.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () => _submit(allTransactions),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.save_outlined, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              "حفظ المعاملة",
              style: TextStyles.font16BlackBold.copyWith(color: Colors.white),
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

  void _submit(List<TransactionModel> allTransactions) {
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    if (amount <= 0) {
      _showErrorSnackBar("أدخل مبلغاً صحيحاً");
      return;
    }

    if (_type == TransactionType.pay && _selectedAccountId == null) {
      _showErrorSnackBar("اختر حساباً");
      return;
    }

    if ((_type == TransactionType.repayLoan ||
            _type == TransactionType.collectLoan) &&
        _selectedLoanId == null) {
      _showErrorSnackBar("اختر القرض");
      return;
    }

    if (_type == TransactionType.repayLoan && _targetAccountId == null) {
      _showErrorSnackBar("اختر الحساب الذي سيستلم المبلغ");
      return;
    }

    if (_selectedLoanId != null) {
      final loan = allTransactions.firstWhere((t) => t.id == _selectedLoanId);
      final remaining = _calculateRemaining(loan, allTransactions);
      if ((amount * 100).toInt() > remaining) {
        _showErrorSnackBar("المبلغ أكبر من المتبقي من القرض");
        return;
      }
    }

    final transaction = TransactionModel(
      id: const Uuid().v4(),
      type: _type,
      amount: (amount * 100).toInt(),
      date: _selectedDate,
      createdAt: DateTime.now(),
      fromAccountId: _selectedAccountId,
      toAccountId: _targetAccountId,
      categoryId: _selectedCategoryId,
      subCategoryId: _selectedSubCategoryId,
      note: _noteController.text,
      relatedTransactionId: _selectedLoanId,
      loanTitle: _loanTitleController.text.isNotEmpty
          ? _loanTitleController.text
          : null,
      expenseAmount: _calculateExpense(amount * 100),
    );

    context.read<TransactionsBloc>().add(AddTransaction(transaction));
    context.read<AccountsBloc>().add(acc.LoadAccounts());

    Navigator.pop(context);
  }

  int _calculateExpense(double amountInCents) {
    final val = double.tryParse(_expenseController.text) ?? 0.0;
    if (val <= 0) return 0;
    if (_isExpensePercentage) {
      return (amountInCents * val / 100).toInt();
    } else {
      return (val * 100).toInt();
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Text(message),
          ],
        ),
        backgroundColor: appColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class SubCategorySearchSheet extends StatefulWidget {
  final List<CategoryModel> categories;
  const SubCategorySearchSheet({super.key, required this.categories});

  @override
  State<SubCategorySearchSheet> createState() => _SubCategorySearchSheetState();
}

class _SubCategorySearchSheetState extends State<SubCategorySearchSheet> {
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final List<({CategoryModel category, SubCategoryModel sub})> allItems = [];

    for (var cat in widget.categories) {
      for (var sub in cat.subCategories) {
        allItems.add((category: cat, sub: sub));
      }
    }

    final filtered = allItems.where((item) {
      final q = _searchQuery.toLowerCase();
      return item.sub.name.toLowerCase().contains(q) ||
          item.category.name.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: appColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: "البحث في التصنيفات",
                  prefixIcon: Icon(Icons.search, color: appColors.primary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: appColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: appColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: appColors.primary, width: 2),
                  ),
                  filled: true,
                  fillColor: appColors.surface,
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = filtered[index];
              return InkWell(
                onTap: () => Navigator.pop(context, item.sub),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: appColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: appColors.border.withOpacity(0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Color(item.category.color).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          item.category.iconPoint,
                          color: Color(item.category.color),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.sub.name,
                              style: TextStyles.font14BlackBold.copyWith(
                                color: appColors.textPrimary,
                              ),
                            ),
                            Text(
                              item.category.name,
                              style: TextStyles.font12BlackLight.copyWith(
                                color: appColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_left_rounded,
                        color: appColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class Uuid {
  const Uuid();
  String v4() => DateTime.now().microsecondsSinceEpoch.toString();
}
