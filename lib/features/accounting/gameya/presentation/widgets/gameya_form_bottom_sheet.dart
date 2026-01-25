import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:uuid/uuid.dart';

class GameyaFormBottomSheet extends StatefulWidget {
  final GameyaModel? gameya;

  const GameyaFormBottomSheet({super.key, this.gameya});

  @override
  State<GameyaFormBottomSheet> createState() => _GameyaFormBottomSheetState();
}

class _GameyaFormBottomSheetState extends State<GameyaFormBottomSheet> {
  late TextEditingController nameController;
  late TextEditingController totalController;
  late TextEditingController durationController;
  int? myTurn;
  late DateTime startDate;
  String? selectedAccountId;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.gameya?.name ?? '');
    totalController = TextEditingController(
      text: widget.gameya != null
          ? (widget.gameya!.totalAmount / 100).toStringAsFixed(0)
          : '',
    );
    durationController = TextEditingController(
      text: widget.gameya?.durationMonths.toString() ?? '',
    );
    myTurn = widget.gameya?.myTurn;
    startDate = widget.gameya?.startDate ?? DateTime.now();
    selectedAccountId = widget.gameya?.accountId;
  }

  @override
  void dispose() {
    nameController.dispose();
    totalController.dispose();
    durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.read<AccountsBloc>().getAll();

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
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
            Text(
              widget.gameya == null ? 'جمعية جديدة' : 'تعديل الجمعية',
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 24),

            // Name
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'اسم الجمعية',
                prefixIcon: Icon(Icons.groups, color: appColors.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Total Amount
            TextField(
              controller: totalController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'المبلغ الإجمالي',
                prefixIcon: Icon(Icons.attach_money, color: appColors.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Duration
            TextField(
              controller: durationController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'عدد الشهور',
                prefixIcon: Icon(
                  Icons.calendar_month,
                  color: appColors.primary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // My Turn (Optional)
            TextField(
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'دوري (اختياري)',
                hintText: 'اتركه فارغ إذا نص دور',
                prefixIcon: Icon(Icons.person, color: appColors.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              controller: TextEditingController(text: myTurn?.toString() ?? ''),
              onChanged: (val) => myTurn = int.tryParse(val),
            ),
            const SizedBox(height: 16),

            // Start Date
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: startDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() => startDate = picked);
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
                      'تاريخ البدء: ${DateFormat('dd MMM yyyy', 'ar').format(startDate)}',
                      style: TextStyles.font14BlackMedium.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Account Dropdown with default label
            _buildAccountDropdown(
              accounts,
              selectedAccountId,
              'حساب الدفع الافتراضي',
              (val) => setState(() => selectedAccountId = val),
            ),
            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  final totalAmount =
                      (double.tryParse(totalController.text) ?? 0) * 100;
                  final duration = int.tryParse(durationController.text) ?? 0;

                  if (name.isEmpty || totalAmount <= 0 || duration <= 0) {
                    return;
                  }

                  final newGameya = GameyaModel(
                    id: widget.gameya?.id ?? const Uuid().v4(),
                    name: name,
                    totalAmount: totalAmount.toInt(),
                    durationMonths: duration,
                    startDate: startDate,
                    createdAt: widget.gameya?.createdAt ?? DateTime.now(),
                    myTurn: myTurn,
                    accountId: selectedAccountId,
                    isActive: true,
                  );

                  if (widget.gameya == null) {
                    context.read<GameyaBloc>().add(AddGameya(newGameya));
                  } else {
                    context.read<GameyaBloc>().add(UpdateGameya(newGameya));
                  }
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
                  widget.gameya == null ? 'إضافة' : 'حفظ التغييرات',
                  style: TextStyles.font14BlackBold.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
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
