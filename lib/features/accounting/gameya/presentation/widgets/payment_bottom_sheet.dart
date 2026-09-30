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

class PaymentBottomSheet extends StatefulWidget {
  final GameyaModel gameya;
  final int paidCount;

  const PaymentBottomSheet({
    super.key,
    required this.gameya,
    required this.paidCount,
  });

  @override
  State<PaymentBottomSheet> createState() => _PaymentBottomSheetState();
}

class _PaymentBottomSheetState extends State<PaymentBottomSheet> {
  late DateTime selectedDate;
  String? selectedAccountId;

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();

    // Initialize with default account if available
    // We'll verify it exists in the list in build or just set it
    // Setting it here is fine, dropdown will handle showing it only if in list
    selectedAccountId = widget.gameya.accountId;
  }

  @override
  Widget build(BuildContext context) {
    final nextPaymentIndex = widget.paidCount + 1;
    // Calculate target month for this payment
    // Month 1 is startDate, Month 2 is startDate + 1 month, etc.
    final targetMonthDate = DateTime(
      widget.gameya.startDate.year,
      widget.gameya.startDate.month + widget.paidCount,
      widget.gameya.startDate.day,
    );

    final accounts = context.read<AccountsBloc>().getAll();

    // Ensure selectedAccountId is valid (exists in current accounts)
    // If the default account was deleted, reset to null
    if (selectedAccountId != null &&
        !accounts.any((a) => a.id == selectedAccountId)) {
      selectedAccountId = null;
    }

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

          // Header showing Payment Number and Month
          Text(
            'دفع القسط رقم $nextPaymentIndex',
            style: TextStyles.font18BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'عن شهر: ${DateFormat('MMMM yyyy', 'ar').format(targetMonthDate)}',
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'المبلغ: ${MoneyFormat.whole(widget.gameya.monthlyPayment / 100)} ج.م',
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.primary,
            ),
          ),
          const SizedBox(height: 24),

          // Date Picker
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تاريخ الدفع الفعلي',
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('dd MMM yyyy', 'ar').format(selectedDate),
                        style: TextStyles.font14BlackMedium.copyWith(
                          color: appColors.textPrimary,
                        ),
                      ),
                    ],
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
            'من حساب',
            (val) => setState(() => selectedAccountId = val),
          ),
          const SizedBox(height: 24),

          // Pay Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: selectedAccountId == null
                  ? null
                  : () {
                      context.read<GameyaBloc>().add(
                        PayGameyaMonth(
                          gameyaId: widget.gameya.id,
                          paymentDate: selectedDate,
                          accountId: selectedAccountId!,
                        ),
                      );
                      Navigator.pop(context);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: appColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'تأكيد الدفع',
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
