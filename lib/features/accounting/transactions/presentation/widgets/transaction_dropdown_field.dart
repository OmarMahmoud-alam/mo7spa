import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/bento_tile.dart';

/// Bento-cell dropdown used across the transaction form (accounts, loans).
class TransactionDropdownField<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const TransactionDropdownField({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return BentoTile(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: DropdownButtonFormField<T>(
        value: value,
        dropdownColor: Bento.tile,
        borderRadius: BorderRadius.circular(16),
        iconEnabledColor: Bento.muted,
        style: TextStyles.font14BlackBold.copyWith(color: Bento.text),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyles.font14BlackMedium.copyWith(color: Bento.muted),
          floatingLabelStyle: TextStyles.font12BlackLight.copyWith(
            color: Bento.muted,
          ),
          prefixIcon: Icon(icon, color: Bento.accent, size: 22),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}
