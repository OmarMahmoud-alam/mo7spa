import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';

class IncomeBottomSheet extends StatefulWidget {
  final GameyaModel gameya;

  const IncomeBottomSheet({super.key, required this.gameya});

  @override
  State<IncomeBottomSheet> createState() => _IncomeBottomSheetState();
}

class _IncomeBottomSheetState extends State<IncomeBottomSheet> {
  late TextEditingController amountController;
  late DateTime selectedDate;
  String? selectedAccountId;

  @override
  void initState() {
    super.initState();
    // Calculate remaining amount
    final received = widget.gameya.receivedAmount ?? 0;
    final remaining = widget.gameya.totalAmount - received;

    amountController = TextEditingController(
      text: (remaining / 100).toStringAsFixed(0),
    );
    selectedDate = DateTime.now();
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.read<AccountsBloc>().getAll();
    final received = widget.gameya.receivedAmount ?? 0;
    final remaining = widget.gameya.totalAmount - received;

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: appColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'استلام دفعة',
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: appColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'المتبقي: ${MoneyFormat.whole(remaining / 100)}',
                  style: TextStyles.font12BlackBold.copyWith(
                    color: appColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Amount Field
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'المبلغ المستلم',
              prefixIcon: Icon(Icons.attach_money, color: appColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Date Picker
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) {
                setState(() => selectedDate = picked);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: appColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: appColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: appColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    DateFormat('dd MMM yyyy', 'ar').format(selectedDate),
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Account Dropdown
          _buildAccountDropdown(
            accounts,
            selectedAccountId,
            'إلى حساب',
            (val) => setState(() => selectedAccountId = val),
          ),
          const SizedBox(height: 24),

          // Confirm Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: selectedAccountId == null
                  ? null
                  : () {
                      final amount =
                          (double.tryParse(amountController.text) ?? 0) * 100;
                      context.read<GameyaBloc>().add(
                        RecordGameyaIncome(
                          gameyaId: widget.gameya.id,
                          amount: amount.toInt(),
                          receivedDate: selectedDate,
                          accountId: selectedAccountId!,
                        ),
                      );
                      Navigator.pop(context);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: appColors.success,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'تأكيد الاستلام',
                style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountDropdown(
    List<AccountModel> accounts,
    String? selectedValue,
    String label,
    Function(String?) onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: appColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedValue,
          isExpanded: true,
          hint: Text(
            label,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          dropdownColor: appColors.cardBackground,
          items: accounts.map((account) {
            return DropdownMenuItem<String>(
              value: account.id,
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Color(account.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    account.name,
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
