import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/core/services/home_widget_service.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_state.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

class AccountingDefaultsScreen extends StatefulWidget {
  const AccountingDefaultsScreen({super.key});

  @override
  State<AccountingDefaultsScreen> createState() =>
      _AccountingDefaultsScreenState();
}

class _AccountingDefaultsScreenState extends State<AccountingDefaultsScreen> {
  String? _defaultPayAccountId;
  String? _defaultGainAccountId;
  String _defaultExpenseValue = "0";
  bool _defaultExpenseIsPercentage = false;

  Map<String, dynamic> _accountFees = {}; // key: "accountId_typeIndex"
  List<Map<String, String>> _favoriteTransfers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDefaults();

    final accountsBloc = context.read<AccountsBloc>();
    if (accountsBloc.state is! AccountsLoaded) {
      accountsBloc.add(LoadAccounts());
    }
  }

  Future<void> _loadDefaults() async {
    try {
      print('Loading defaults...');
      final storage = locator<StorageService>();
      final payId = await storage.getData(key: 'default_pay_account_id');
      final gainId = await storage.getData(key: 'default_gain_account_id');
      final expenseIsPerc = await storage.getData(
        key: 'default_expense_is_percentage',
      );
      final accFees = await storage.getData(key: 'account_fees');
      final transfers = await storage.getData(key: 'favorite_transfers');
      print('Loading defaults1...');

      _defaultPayAccountId = payId;
      _defaultGainAccountId = gainId;
      if (expenseIsPerc != null) _defaultExpenseIsPercentage = expenseIsPerc;
      print('Loading defaults2.5...');

      if (transfers != null) {
        _favoriteTransfers = List<Map<String, String>>.from(
          (transfers as List).map((item) => Map<String, String>.from(item)),
        );
      }

      if (accFees != null) {
        _accountFees = Map<String, dynamic>.from(accFees);
      }
      print('Loading defaults2...');

      _isLoading = false;

      setState(() {});
    } catch (e, t) {
      print('Loading defaults3...');

      log(e.toString(), error: e, stackTrace: t);
      //  setState(() => _isLoading = false);
    }
  }

  Future<void> _savePayAccount(String? id) async {
    setState(() => _defaultPayAccountId = id);
    await locator<StorageService>().saveData(
      key: 'default_pay_account_id',
      value: id,
    );
    // Sync to widget shared prefs for background callback
    await HomeWidgetService.syncDefaultAccounts(defaultPayId: id);
  }

  Future<void> _saveGainAccount(String? id) async {
    setState(() => _defaultGainAccountId = id);
    await locator<StorageService>().saveData(
      key: 'default_gain_account_id',
      value: id,
    );
    // Sync to widget shared prefs for background callback
    await HomeWidgetService.syncDefaultAccounts(defaultGainId: id);
  }

  Future<void> _saveExpenseValue(String value) async {
    setState(() => _defaultExpenseValue = value);
    await locator<StorageService>().saveData(
      key: 'default_expense_value',
      value: value,
    );
  }

  Future<void> _saveExpenseIsPercentage(bool isPercentage) async {
    setState(() => _defaultExpenseIsPercentage = isPercentage);
    await locator<StorageService>().saveData(
      key: 'default_expense_is_percentage',
      value: isPercentage,
    );
  }

  Future<void> _addAccountFee(
    String accountId,
    TransactionType type,
    String amount,
    bool isPercentage,
  ) async {
    final key = "${accountId}_${type.index}";
    final newFees = Map<String, dynamic>.from(_accountFees);
    newFees[key] = {'amount': amount, 'isPercentage': isPercentage};

    setState(() => _accountFees = newFees);
    await locator<StorageService>().saveData(
      key: 'account_fees',
      value: newFees,
    );
  }

  Future<void> _removeAccountFee(String key) async {
    final newFees = Map<String, dynamic>.from(_accountFees);
    newFees.remove(key);

    setState(() => _accountFees = newFees);
    await locator<StorageService>().saveData(
      key: 'account_fees',
      value: newFees,
    );
  }

  Future<void> _addTransfer(String fromId, String toId) async {
    if (fromId == toId) return;

    // Check if exists
    final exists = _favoriteTransfers.any(
      (t) => t['from'] == fromId && t['to'] == toId,
    );
    if (exists) return;

    final newTransfers = List<Map<String, String>>.from(_favoriteTransfers);
    newTransfers.add({'from': fromId, 'to': toId});

    setState(() => _favoriteTransfers = newTransfers);
    await locator<StorageService>().saveData(
      key: 'favorite_transfers',
      value: newTransfers,
    );
  }

  Future<void> _removeTransfer(int index) async {
    final newTransfers = List<Map<String, String>>.from(_favoriteTransfers);
    newTransfers.removeAt(index);

    setState(() => _favoriteTransfers = newTransfers);
    await locator<StorageService>().saveData(
      key: 'favorite_transfers',
      value: newTransfers,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "الإعدادات الافتراضية",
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
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : BlocBuilder<AccountsBloc, AccountsState>(
              builder: (context, state) {
                if (state is AccountsLoaded) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionHeader("الحسابات الرئيسية"),
                        const SizedBox(height: 12),
                        _buildSettingsCard([
                          _buildDropdownItem(
                            title: "حساب الدفع الافتراضي",
                            subtitle: "الحساب المستخدم افتراضياً عند الدفع",
                            icon: Icons.payments_outlined,
                            iconColor: appColors.error,
                            value: _defaultPayAccountId,
                            items: state.accounts,
                            onChanged: _savePayAccount,
                          ),
                          _buildDivider(),
                          _buildDropdownItem(
                            title: "حساب الاستلام الافتراضي",
                            subtitle: "الحساب المستخدم افتراضياً عند الاستلام",
                            icon: Icons.savings_outlined,
                            iconColor: appColors.success,
                            value: _defaultGainAccountId,
                            items: state.accounts,
                            onChanged: _saveGainAccount,
                          ),
                        ]),
                        const SizedBox(height: 24),
                        _buildAccountFeesSection(state.accounts),
                        const SizedBox(height: 24),
                        _buildTransferSection(state.accounts),
                      ],
                    ),
                  );
                }
                return const Center(child: CircularProgressIndicator());
              },
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Text(
        title,
        style: TextStyles.font14BlackBold.copyWith(
          color: appColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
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
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      indent: 60,
      endIndent: 16,
      color: appColors.border.withOpacity(0.5),
    );
  }

  Widget _buildDropdownItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required String? value,
    required List<AccountModel> items,
    required Function(String?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: appColors.scaffoldBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: appColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: items.any((a) => a.id == value) ? value : null,
                hint: Text("اختر الحساب", style: TextStyles.font12BlackLight),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: appColors.textSecondary,
                  size: 20,
                ),
                borderRadius: BorderRadius.circular(12),
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text("بدون"),
                  ),
                  ...items.map(
                    (a) => DropdownMenuItem(
                      value: a.id,
                      child: Text(a.name, style: TextStyles.font14BlackMedium),
                    ),
                  ),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransferSection(List<AccountModel> accounts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader("التحويلات المفضلة"),
            IconButton(
              onPressed: () => _showAddTransferDialog(accounts),
              icon: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: appColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.add, color: appColors.primary, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_favoriteTransfers.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.swap_horiz_rounded,
                  size: 48,
                  color: appColors.textSecondary.withOpacity(0.2),
                ),
                const SizedBox(height: 12),
                Text(
                  "لا توجد تحويلات مفضلة",
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _favoriteTransfers.length,
            separatorBuilder: (ctx, index) => const SizedBox(height: 12),
            itemBuilder: (ctx, index) {
              final transfer = _favoriteTransfers[index];
              final fromAccount = accounts.firstWhere(
                (a) => a.id == transfer['from'],
                orElse: () => AccountModel(
                  id: 'unknown',
                  name: '???',
                  initialBalance: 0,
                  currency: '',
                  createdAt: DateTime.now(),
                ),
              );
              final toAccount = accounts.firstWhere(
                (a) => a.id == transfer['to'],
                orElse: () => AccountModel(
                  id: 'unknown',
                  name: '???',
                  initialBalance: 0,
                  currency: '',
                  createdAt: DateTime.now(),
                ),
              );

              return Container(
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
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: appColors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.swap_horiz_rounded,
                      color: appColors.blue,
                      size: 22,
                    ),
                  ),
                  title: Row(
                    children: [
                      Text(fromAccount.name, style: TextStyles.font14BlackBold),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: appColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Text(toAccount.name, style: TextStyles.font14BlackBold),
                    ],
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: appColors.error,
                      size: 20,
                    ),
                    onPressed: () => _removeTransfer(index),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  void _showAddTransferDialog(List<AccountModel> accounts) {
    String? fromId;
    String? toId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          decoration: BoxDecoration(
            color: appColors.cardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("إضافة تحويل مفضل", style: TextStyles.font18BlackBold),
              const SizedBox(height: 24),
              _buildDialogDropdown(
                label: "من حساب",
                value: fromId,
                items: accounts,
                onChanged: (val) => setState(() => fromId = val),
              ),
              const SizedBox(height: 16),
              _buildDialogDropdown(
                label: "إلى حساب",
                value: toId,
                items: accounts.where((a) => a.id != fromId).toList(),
                onChanged: (val) => setState(() => toId = val),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (fromId != null && toId != null)
                      ? () {
                          _addTransfer(fromId!, toId!);
                          Navigator.pop(ctx);
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    disabledBackgroundColor: appColors.grey,
                  ),
                  child: Text(
                    "إضافة",
                    style: TextStyles.font16BlackBold.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDialogDropdown({
    required String label,
    required String? value,
    required List<AccountModel> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        filled: true,
        fillColor: appColors.scaffoldBackground,
      ),
      items: items.map((a) {
        return DropdownMenuItem(value: a.id, child: Text(a.name));
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildAccountFeesSection(List<AccountModel> accounts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader("مصاريف خاصة بالحسابات"),
            IconButton(
              onPressed: () => _showAddAccountFeeDialog(accounts),
              icon: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: appColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.add, color: appColors.primary, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_accountFees.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              "لا توجد إعدادات مخصصة",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _accountFees.length,
            separatorBuilder: (ctx, index) => const SizedBox(height: 12),
            itemBuilder: (ctx, index) {
              final key = _accountFees.keys.elementAt(index);
              final data = _accountFees[key];
              final parts = key.split('_');
              final accountId = parts[0];
              final typeIndex = int.parse(parts[1]);
              final type = TransactionType.values[typeIndex];

              final account = accounts.firstWhere(
                (a) => a.id == accountId,
                orElse: () => AccountModel(
                  id: 'unknown',
                  name: '???',
                  initialBalance: 0,
                  currency: '',
                  createdAt: DateTime.now(),
                ),
              );

              return Container(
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
                child: ListTile(
                  title: Text(
                    "${account.name} - ${_getTypeName(type)}",
                    style: TextStyles.font14BlackBold,
                  ),
                  subtitle: Text(
                    "${data['amount']} ${data['isPercentage'] ? '%' : 'ج.م'}",
                    style: TextStyles.font12BlackLight,
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: appColors.error),
                    onPressed: () => _removeAccountFee(key),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  String _getTypeName(TransactionType type) {
    switch (type) {
      case TransactionType.pay:
        return "دفع";
      case TransactionType.gain:
        return "استلام";
      case TransactionType.accountTransfer:
        return "تحويل";
      default:
        return type.name;
    }
  }

  void _showAddAccountFeeDialog(List<AccountModel> accounts) {
    String? accountId;
    TransactionType type = TransactionType.pay;
    String amount = "0";
    bool isPercentage = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          decoration: BoxDecoration(
            color: appColors.cardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("إضافة مصروف مخصص", style: TextStyles.font18BlackBold),
              const SizedBox(height: 24),
              _buildDialogDropdown(
                label: "الحساب",
                value: accountId,
                items: accounts,
                onChanged: (val) => setState(() => accountId = val),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TransactionType>(
                value: type,
                decoration: InputDecoration(
                  labelText: "نوع المعاملة",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  filled: true,
                  fillColor: appColors.scaffoldBackground,
                ),
                items:
                    [
                          TransactionType.pay,
                          TransactionType.gain,
                          TransactionType.accountTransfer,
                        ]
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(_getTypeName(t)),
                          ),
                        )
                        .toList(),
                onChanged: (val) => setState(() => type = val!),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: amount,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "قيمة المصروف",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onChanged: (val) => amount = val,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Row(
                    children: [
                      Text("نسبة؟"),
                      Switch(
                        value: isPercentage,
                        onChanged: (val) => setState(() => isPercentage = val),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: accountId != null
                      ? () {
                          _addAccountFee(
                            accountId!,
                            type,
                            amount,
                            isPercentage,
                          );
                          Navigator.pop(ctx);
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    "حفظ",
                    style: TextStyles.font16BlackBold.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
