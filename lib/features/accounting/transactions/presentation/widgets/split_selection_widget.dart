import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/transaction_form_fields.dart';

class LocalSplit {
  String? accountId;
  final TextEditingController amountController = TextEditingController();
  final TextEditingController expenseController = TextEditingController();
  bool isPercentage = false;

  void dispose() {
    amountController.dispose();
    expenseController.dispose();
  }
}

class SplitSelectionWidget extends StatefulWidget {
  final String title;
  final List<AccountModel> accounts;
  final List<LocalSplit> splits;
  final VoidCallback onAddSplit;
  final Function(int) onRemoveSplit;
  final VoidCallback onUpdate; // To notify parent of changes

  const SplitSelectionWidget({
    super.key,
    required this.title,
    required this.accounts,
    required this.splits,
    required this.onAddSplit,
    required this.onRemoveSplit,
    required this.onUpdate,
    required this.onGetDefaults,
  });

  final Map<String, dynamic> Function(String accountId) onGetDefaults;

  @override
  State<SplitSelectionWidget> createState() => _SplitSelectionWidgetState();
}

class _SplitSelectionWidgetState extends State<SplitSelectionWidget> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.title,
              style: TextStyles.font14BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            IconButton(
              onPressed: widget.onAddSplit,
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
        const SizedBox(height: 8),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.splits.length,
          separatorBuilder: (ctx, index) => const SizedBox(height: 12),
          itemBuilder: (ctx, index) => _buildSplitRow(index),
        ),
      ],
    );
  }

  Widget _buildSplitRow(int index) {
    final split = widget.splits[index];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: split.accountId,
                  decoration: InputDecoration(
                    labelText: "الحساب",
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: widget.accounts.map((a) {
                    return DropdownMenuItem(value: a.id, child: Text(a.name));
                  }).toList(),
                  onChanged: (val) {
                    setState(() => split.accountId = val);
                    if (val != null) {
                      final defaults = widget.onGetDefaults(val);
                      split.expenseController.text = defaults['amount'] ?? "0";
                      split.isPercentage = defaults['isPercentage'] ?? false;
                    }
                    widget.onUpdate();
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.delete_outline, color: appColors.error),
                onPressed: () => widget.onRemoveSplit(index),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: split.amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "المبلغ",
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (_) => widget.onUpdate(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: split.expenseController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: split.isPercentage
                        ? "المصاريف (%)"
                        : "المصاريف (قيمة)",
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (_) => widget.onUpdate(),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  setState(() => split.isPercentage = !split.isPercentage);
                  widget.onUpdate();
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: split.isPercentage
                        ? appColors.primary.withOpacity(0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: split.isPercentage
                          ? appColors.primary
                          : appColors.border,
                    ),
                  ),
                  child: Text(
                    "%",
                    style: TextStyle(
                      color: split.isPercentage
                          ? appColors.primary
                          : appColors.textSecondary,
                      fontWeight: FontWeight.bold,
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
}
