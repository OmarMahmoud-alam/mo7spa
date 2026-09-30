import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';

class MergeLoansDialog extends StatefulWidget {
  final int totalAmountInCents;
  final String initialTitle;
  final bool isGiven;

  const MergeLoansDialog({
    super.key,
    required this.totalAmountInCents,
    required this.initialTitle,
    required this.isGiven,
  });

  @override
  State<MergeLoansDialog> createState() => _MergeLoansDialogState();
}

class _MergeLoansDialogState extends State<MergeLoansDialog> {
  late TextEditingController _titleController;
  late TextEditingController _noteController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isGiven ? appColors.success : appColors.error;
    final totalAmount = widget.totalAmountInCents / 100.0;
    final formattedAmount = MoneyFormat.decimal(totalAmount);

    return Dialog(
      backgroundColor: appColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "دمج القروض",
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              // Non-editable amount display
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Text(
                      "إجمالي القرض المدمج",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formattedAmount,
                      style: TextStyles.font18BlackBold.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: "الاسم",
                  labelStyle: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: appColors.scaffoldBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textPrimary,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "يرجى إدخال الاسم";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                decoration: InputDecoration(
                  labelText: "ملاحظات (اختياري)",
                  labelStyle: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: appColors.scaffoldBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textPrimary,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        "إلغاء",
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          Navigator.pop(context, {
                            'title': _titleController.text.trim(),
                            'note': _noteController.text.trim().isEmpty
                                ? null
                                : _noteController.text.trim(),
                          });
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        "دمج",
                        style: TextStyles.font14BlackBold.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
