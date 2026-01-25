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
  late TextEditingController monthlyController; // Changed from totalController
  late TextEditingController durationController;
  int? myTurn;
  late DateTime startDate;
  String? selectedAccountId;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.gameya?.name ?? '');
    // Init with monthly amount (total / duration)
    monthlyController = TextEditingController(
      text: widget.gameya != null
          ? (widget.gameya!.monthlyPayment / 100).toStringAsFixed(0)
          : '',
    );
    durationController = TextEditingController(
      text: widget.gameya?.durationMonths.toString() ?? '',
    );
    // Listen to changes to update UI if needed (for total calculation display)
    monthlyController.addListener(() => setState(() {}));
    durationController.addListener(() => setState(() {}));

    myTurn = widget.gameya?.myTurn;
    startDate = widget.gameya?.startDate ?? DateTime.now();
    selectedAccountId = widget.gameya?.accountId;
  }

  @override
  void dispose() {
    nameController.dispose();
    monthlyController.dispose();
    durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.read<AccountsBloc>().getAll();
    final isEditMode = widget.gameya != null;

    // Calculate total dynamically
    final monthly = double.tryParse(monthlyController.text) ?? 0;
    final duration = int.tryParse(durationController.text) ?? 0;
    final calculatedTotal = monthly * duration;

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
              isEditMode ? 'تعديل الجمعية' : 'جمعية جديدة',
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

            // Monthly Amount (Locked in Edit Mode)
            TextField(
              controller: monthlyController,
              keyboardType: TextInputType.number,
              enabled: !isEditMode, // Locked in edit mode
              decoration: InputDecoration(
                labelText: 'القسط الشهري',
                prefixIcon: Icon(Icons.attach_money, color: appColors.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: isEditMode,
                fillColor: isEditMode
                    ? appColors.grey.withOpacity(0.1)
                    : Colors.transparent,
              ),
            ),
            const SizedBox(height: 16),

            // Duration (Always Editable)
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
            const SizedBox(height: 12),

            // Calculated Total Display
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: appColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: appColors.primary.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Text(
                    'المبلغ الإجمالي (محسوب)',
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${NumberFormat('#,##0', 'en').format(calculatedTotal)} ج.م',
                    style: TextStyles.font16BlackBold.copyWith(
                      color: appColors.primary,
                    ),
                  ),
                ],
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
                  final monthly = double.tryParse(monthlyController.text) ?? 0;
                  final duration = int.tryParse(durationController.text) ?? 0;
                  final totalAmount = (monthly * duration) * 100; // In cents

                  if (name.isEmpty || monthly <= 0 || duration <= 0) {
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
                    receivedAmount:
                        widget.gameya?.receivedAmount, // Preserve received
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
