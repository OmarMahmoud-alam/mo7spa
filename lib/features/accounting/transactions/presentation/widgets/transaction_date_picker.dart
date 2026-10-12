import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/bento_tile.dart';

class TransactionDatePicker extends StatelessWidget {
  const TransactionDatePicker({
    super.key,
    required this.selectedDate,
    required this.onDateChanged,
  });

  final DateTime selectedDate;
  final Function(DateTime) onDateChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday =
        selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
    return BentoPickerTile(
      icon: LucideIcons.calendar,
      label: "التاريخ",
      value: isToday
          ? "النهارده"
          : DateFormat('d MMMM yyyy', 'ar').format(selectedDate),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: selectedDate,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) onDateChanged(picked);
      },
    );
  }
}
