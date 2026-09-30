import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

class DefaultsSectionHeader extends StatelessWidget {
  final String title;

  const DefaultsSectionHeader(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Text(
        title,
        style: TextStyles.font14BlackBold.copyWith(
          color: appColors.textSecondary,
        ),
      ),
    );
  }
}

/// Section header with a trailing "add" button.
class DefaultsSectionHeaderWithAdd extends StatelessWidget {
  final String title;
  final VoidCallback onAdd;

  const DefaultsSectionHeaderWithAdd({
    super.key,
    required this.title,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        DefaultsSectionHeader(title),
        IconButton(
          onPressed: onAdd,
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
    );
  }
}

BoxDecoration defaultsCardDecoration() {
  return BoxDecoration(
    color: appColors.cardBackground,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: appColors.shadow.withOpacity(0.06),
        blurRadius: 10,
        offset: const Offset(0, 2),
      ),
    ],
  );
}

class DefaultsSettingsCard extends StatelessWidget {
  final List<Widget> children;

  const DefaultsSettingsCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: defaultsCardDecoration(),
      child: Column(children: children),
    );
  }
}

class DefaultsDivider extends StatelessWidget {
  const DefaultsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 60,
      endIndent: 16,
      color: appColors.border.withOpacity(0.5),
    );
  }
}

/// Empty-state box shared by the defaults sections.
class DefaultsEmptyBox extends StatelessWidget {
  final Widget child;

  const DefaultsEmptyBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

/// Rounded bottom-sheet surface used by the add sheets.
class DefaultsSheetSurface extends StatelessWidget {
  final Widget child;

  const DefaultsSheetSurface({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: child,
    );
  }
}

class DefaultsSheetAccountDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<AccountModel> items;
  final ValueChanged<String?> onChanged;

  const DefaultsSheetAccountDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        filled: true,
        fillColor: appColors.scaffoldBackground,
      ),
      items: items.map((a) {
        return DropdownMenuItem(value: a.id, child: Text(a.name));
      }).toList(),
      onChanged: onChanged,
    );
  }
}

AccountModel findAccountOrUnknown(List<AccountModel> accounts, String id) {
  return accounts.firstWhere(
    (a) => a.id == id,
    orElse: () => AccountModel(
      id: 'unknown',
      name: '???',
      initialBalance: 0,
      currency: '',
      createdAt: DateTime.now(),
    ),
  );
}

String accountFeeTypeName(TransactionType type) {
  switch (type) {
    case TransactionType.pay:
      return "دفع";
    case TransactionType.gain:
      return "استلام";
    case TransactionType.accountTransfer:
      return "تحويل";
    default:
      return type.name;
  }
}
