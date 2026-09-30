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
import 'package:mo7spa/features/accounting/shared/presentation/widgets/account_fees_section.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/add_account_fee_sheet.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/add_transfer_sheet.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/default_account_dropdown_tile.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/favorite_transfers_section.dart';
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
      final storage = locator<StorageService>();
      final payId = await storage.getData(key: 'default_pay_account_id');
      final gainId = await storage.getData(key: 'default_gain_account_id');
      final accFees = await storage.getData(key: 'account_fees');
      final transfers = await storage.getData(key: 'favorite_transfers');

      _defaultPayAccountId = payId;
      _defaultGainAccountId = gainId;
      if (transfers != null) {
        _favoriteTransfers = List<Map<String, String>>.from(
          (transfers as List).map((item) => Map<String, String>.from(item)),
        );
      }

      if (accFees != null) {
        _accountFees = Map<String, dynamic>.from(accFees);
      }
      _isLoading = false;

      setState(() {});
    } catch (e, t) {
      log(e.toString(), error: e, stackTrace: t);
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

  Future<void> _onAddTransfer(List<AccountModel> accounts) async {
    final result = await showAddTransferSheet(context, accounts);
    if (result != null) await _addTransfer(result.from, result.to);
  }

  Future<void> _onAddAccountFee(List<AccountModel> accounts) async {
    final result = await showAddAccountFeeSheet(context, accounts);
    if (result != null) {
      await _addAccountFee(
        result.accountId,
        result.type,
        result.amount,
        result.isPercentage,
      );
    }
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
                        const DefaultsSectionHeader("الحسابات الرئيسية"),
                        const SizedBox(height: 12),
                        DefaultsSettingsCard(
                          children: [
                            DefaultAccountDropdownTile(
                              title: "حساب الدفع الافتراضي",
                              subtitle: "الحساب المستخدم افتراضياً عند الدفع",
                              icon: Icons.payments_outlined,
                              iconColor: appColors.error,
                              value: _defaultPayAccountId,
                              items: state.accounts,
                              onChanged: _savePayAccount,
                            ),
                            const DefaultsDivider(),
                            DefaultAccountDropdownTile(
                              title: "حساب الاستلام الافتراضي",
                              subtitle:
                                  "الحساب المستخدم افتراضياً عند الاستلام",
                              icon: Icons.savings_outlined,
                              iconColor: appColors.success,
                              value: _defaultGainAccountId,
                              items: state.accounts,
                              onChanged: _saveGainAccount,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        AccountFeesSection(
                          accounts: state.accounts,
                          fees: _accountFees,
                          onAdd: () => _onAddAccountFee(state.accounts),
                          onRemove: _removeAccountFee,
                        ),
                        const SizedBox(height: 24),
                        FavoriteTransfersSection(
                          accounts: state.accounts,
                          transfers: _favoriteTransfers,
                          onAdd: () => _onAddTransfer(state.accounts),
                          onRemove: _removeTransfer,
                        ),
                      ],
                    ),
                  );
                }
                return const Center(child: CircularProgressIndicator());
              },
            ),
    );
  }
}
