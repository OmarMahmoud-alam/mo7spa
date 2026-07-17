import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/services/voice_transaction_service.dart';
import 'package:mo7spa/core/services/voice_transaction_result.dart';
import 'package:mo7spa/core/services/storage_service.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_state.dart'
    as acc;
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/quick_add_type_toggle.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/quick_add_amount_input.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/voice_input_button.dart';

/// The mode the quick-add screen was opened in.
enum QuickAddMode {
  /// Pay-only mode: only allows adding pay transactions.
  payOnly,

  /// General mode: allows toggling between pay and gain.
  general,

  /// Voice mode: opens with the mic immediately listening.
  voice,
}

/// A simplified screen for quickly adding transactions without the full form.
///
/// Can be opened from the home screen widget in three modes:
/// - [QuickAddMode.payOnly]: Only pay transactions, uses default pay account.
/// - [QuickAddMode.general]: Toggle between pay/gain.
/// - [QuickAddMode.voice]: Opens with voice input active.
class QuickAddTransactionScreen extends StatefulWidget {
  final QuickAddMode mode;
  final double? initialAmount;

  const QuickAddTransactionScreen({
    super.key,
    this.mode = QuickAddMode.general,
    this.initialAmount,
  });

  @override
  State<QuickAddTransactionScreen> createState() =>
      _QuickAddTransactionScreenState();
}

class _QuickAddTransactionScreenState extends State<QuickAddTransactionScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final VoiceTransactionService _voiceService = VoiceTransactionService();

  TransactionType _type = TransactionType.pay;
  String? _selectedAccountId;
  String? _selectedCategoryId;
  String? _defaultPayId;
  String? _defaultGainId;
  VoiceInputStatus _voiceStatus = VoiceInputStatus.idle;
  String _recognizedText = '';
  String? _voiceNote;

  @override
  void initState() {
    super.initState();
    _loadDefaults();
    // Pre-fill amount if coming from widget preset button
    if (widget.initialAmount != null) {
      final amt = widget.initialAmount!;
      _amountController.text = amt == amt.roundToDouble()
          ? amt.toInt().toString()
          : amt.toStringAsFixed(2);
    }
    if (widget.mode == QuickAddMode.voice) {
      // Delay to allow the screen to build before starting voice
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _toggleVoice();
      });
    }

    // Ensure categories are loaded
    final categoriesState = context.read<CategoriesBloc>().state;
    if (categoriesState is! CategoriesLoaded) {
      context.read<CategoriesBloc>().add(LoadCategories());
    }
  }

  Future<void> _loadDefaults() async {
    final storage = locator<StorageService>();
    final pay = await storage.getData(key: 'default_pay_account_id');
    final gain = await storage.getData(key: 'default_gain_account_id');

    if (!mounted) return;
    setState(() {
      _defaultPayId = pay;
      _defaultGainId = gain;
      _selectedAccountId = _type == TransactionType.pay ? pay : gain;
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  void _toggleVoice() async {
    if (_voiceStatus == VoiceInputStatus.listening) {
      await _voiceService.stopListening();
      setState(() => _voiceStatus = VoiceInputStatus.idle);
      return;
    }

    // Get accounts for matching
    List<AccountModel> accounts = [];
    final accountsState = context.read<AccountsBloc>().state;
    if (accountsState is acc.AccountsLoaded) {
      accounts = accountsState.accounts;
    }

    setState(() {
      _voiceStatus = VoiceInputStatus.listening;
      _recognizedText = '';
    });

    await _voiceService.startListening(
      onResult: (text, isFinal) {
        setState(() => _recognizedText = text);
        if (isFinal && text.isNotEmpty) {
          final result = _voiceService.parseText(text, accounts);
          _applyVoiceResult(result);
        }
      },
      onStatusChange: (status) {
        if (mounted) {
          setState(() => _voiceStatus = status);
        }
      },
    );
  }

  void _applyVoiceResult(VoiceTransactionResult result) {
    setState(() {
      _voiceStatus = VoiceInputStatus.done;

      // Apply type (unless payOnly mode)
      if (widget.mode != QuickAddMode.payOnly) {
        _type = result.type;
      }

      // Apply amount
      if (result.amount != null) {
        _amountController.text = result.amount!.toStringAsFixed(
          result.amount! == result.amount!.roundToDouble() ? 0 : 2,
        );
      }

      // Apply account
      if (result.matchedAccountId != null) {
        _selectedAccountId = result.matchedAccountId;
      } else {
        // Fall back to defaults
        _selectedAccountId = _type == TransactionType.pay
            ? _defaultPayId
            : _defaultGainId;
      }

      // Save the full spoken text as note
      _voiceNote = result.rawText;
    });
  }

  void _submit() {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      _showError('يرجى إدخال المبلغ');
      return;
    }

    final parsedAmount = double.tryParse(amountText);
    if (parsedAmount == null || parsedAmount <= 0) {
      _showError('يرجى إدخال مبلغ صحيح');
      return;
    }

    if (_selectedAccountId == null) {
      _showError('يرجى اختيار حساب');
      return;
    }

    final amountInCents = (parsedAmount * 100).round();

    final transaction = TransactionModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: _type,
      amount: amountInCents,
      date: DateTime.now(),
      createdAt: DateTime.now(),
      fromAccountId: _type == TransactionType.pay ? _selectedAccountId : null,
      toAccountId: _type == TransactionType.gain ? _selectedAccountId : null,
      categoryId: _selectedCategoryId,
      note: _buildNote(),
    );

    context.read<TransactionsBloc>().add(AddTransaction(transaction));

    // Show success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              _type == TransactionType.pay
                  ? 'تم إضافة مصروف ${parsedAmount.toStringAsFixed(0)}'
                  : 'تم إضافة دخل ${parsedAmount.toStringAsFixed(0)}',
            ),
          ],
        ),
        backgroundColor: const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.pop(context);
  }

  /// Builds the note from the text field and/or voice input.
  String? _buildNote() {
    final typed = _noteController.text.trim();
    if (typed.isNotEmpty && _voiceNote != null && _voiceNote!.isNotEmpty) {
      return '$typed\n(صوت: $_voiceNote)';
    }
    if (typed.isNotEmpty) return typed;
    if (_voiceNote != null && _voiceNote!.isNotEmpty) return _voiceNote;
    return null;
  }

  void _showError(String message) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black54, // Transparent dark overlay
      body: GestureDetector(
        onTap: () => Navigator.pop(context), // Dismiss when tapping outside
        child: SafeArea(
          child: Center(
            child: GestureDetector(
              onTap: () {}, // Prevent dismissing when tapping the card
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: appColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                    child: BlocBuilder<AccountsBloc, acc.AccountsState>(
                      builder: (context, accountsState) {
                        List<AccountModel> accounts = [];
                        if (accountsState is acc.AccountsLoaded) {
                          accounts = accountsState.accounts;
                        }

                        return BlocBuilder<CategoriesBloc, CategoriesState>(
                          builder: (context, categoriesState) {
                            List<CategoryModel> categories = [];
                            if (categoriesState is CategoriesLoaded) {
                              categories = categoriesState.categories
                                  .where((c) => c.isActive)
                                  .toList();
                            }

                            return Column(
                              mainAxisSize:
                                  MainAxisSize.min, // Wrap content height
                              children: [
                                // Header
                                _buildHeader(),
                                const SizedBox(height: 20),

                                // Type Toggle
                                QuickAddTypeToggle(
                                  selectedType: _type,
                                  payOnly: widget.mode == QuickAddMode.payOnly,
                                  onTypeChanged: (type) {
                                    setState(() {
                                      _type = type;
                                      _selectedAccountId =
                                          type == TransactionType.pay
                                          ? _defaultPayId
                                          : _defaultGainId;
                                    });
                                  },
                                ),
                                const SizedBox(height: 20),

                                // Amount Input
                                QuickAddAmountInput(
                                  controller: _amountController,
                                  onChanged: () => setState(() {}),
                                ),
                                const SizedBox(height: 20),

                                // Account Selector
                                _buildAccountSelector(accounts),
                                const SizedBox(height: 20),

                                // Category Selector
                                if (categories.isNotEmpty) ...[
                                  _buildCategorySelector(categories),
                                  const SizedBox(height: 20),
                                ],

                                // Note Input
                                _buildNoteInput(),
                                const SizedBox(height: 20),

                                // Voice Input
                                VoiceInputButton(
                                  status: _voiceStatus,
                                  recognizedText: _recognizedText,
                                  onTap: _toggleVoice,
                                ),
                                const SizedBox(height: 24),

                                // Save Button
                                _buildSaveButton(),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isPayOnly = widget.mode == QuickAddMode.payOnly;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const SizedBox(width: 32), // Balance spacing
        Text(
          isPayOnly ? 'صرف سريع' : 'إضافة سريعة',
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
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
        ),
      ],
    );
  }

  Widget _buildCategorySelector(List<CategoryModel> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'التصنيف',
          style: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: categories.take(8).map((cat) {
            final isSelected = _selectedCategoryId == cat.id;
            return ChoiceChip(
              label: Text(cat.name),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => _selectedCategoryId = selected ? cat.id : null);
              },
              selectedColor: appColors.primary.withOpacity(0.2),
              backgroundColor: appColors.cardBackground,
              labelStyle: TextStyles.font14BlackMedium.copyWith(
                color: isSelected ? appColors.primary : appColors.textPrimary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isSelected ? appColors.primary : Colors.transparent,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAccountSelector(List<AccountModel> accounts) {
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
              'لا توجد حسابات متاحة',
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.error,
              ),
            ),
          ],
        ),
      );
    }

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
      child: DropdownButtonFormField<String>(
        value: _selectedAccountId,
        decoration: InputDecoration(
          labelText: _type == TransactionType.pay ? 'من حساب' : 'إلى حساب',
          labelStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
          prefixIcon: Icon(
            Icons.account_balance_wallet_outlined,
            color: appColors.primary,
          ),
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
        items: accounts
            .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
            .toList(),
        onChanged: (val) => setState(() => _selectedAccountId = val),
      ),
    );
  }

  Widget _buildNoteInput() {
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
        textDirection: TextDirection.rtl,
        decoration: InputDecoration(
          hintText: 'ملاحظة (اختياري) - مثلاً: أكل، مواصلات',
          hintStyle: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary.withOpacity(0.5),
          ),
          prefixIcon: Icon(Icons.edit_note_rounded, color: appColors.primary),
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
        style: TextStyles.font14BlackMedium.copyWith(
          color: appColors.textPrimary,
        ),
        maxLines: 2,
        minLines: 1,
      ),
    );
  }

  Widget _buildSaveButton() {
    final hasAmount = _amountController.text.trim().isNotEmpty;
    final hasAccount = _selectedAccountId != null;
    final isEnabled = hasAmount && hasAccount;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isEnabled ? _submit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: appColors.primary,
          disabledBackgroundColor: appColors.primary.withOpacity(0.3),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: isEnabled ? 4 : 0,
          shadowColor: appColors.primary.withOpacity(0.3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_rounded, size: 24),
            const SizedBox(width: 8),
            Text(
              'حفظ',
              style: TextStyles.font18BlackBold.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
