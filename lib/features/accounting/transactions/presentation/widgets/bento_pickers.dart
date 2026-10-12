import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/bento_tile.dart';

/// Types offered by the form: everyday ones first, then loans.
const bentoMainTypes = [
  (TransactionType.pay, "صرف", LucideIcons.arrowUp),
  (TransactionType.gain, "إيراد", LucideIcons.arrowDown),
  (TransactionType.accountTransfer, "تحويل", LucideIcons.arrowLeftRight),
];
const bentoLoanTypes = [
  (TransactionType.giveLoan, "إعطاء قرض", LucideIcons.handCoins),
  (TransactionType.getLoan, "استلام قرض", LucideIcons.banknote),
  (TransactionType.repayLoan, "سداد قرض", LucideIcons.receipt),
  (TransactionType.collectLoan, "تحصيل قرض", LucideIcons.wallet),
];

String bentoTypeLabel(TransactionType t) =>
    [
      ...bentoMainTypes,
      ...bentoLoanTypes,
    ].where((e) => e.$1 == t).firstOrNull?.$2 ??
    "";

Future<T?> _sheet<T>(BuildContext context, List<Widget> children) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Bento.tile,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          16 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Bento.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    ),
  );
}

Widget _sheetTitle(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 10, top: 4),
  child: Text(
    text,
    style: TextStyles.font14BlackBold.copyWith(color: Bento.muted),
  ),
);

/// One row in a picker sheet; the chosen row is filled with the accent.
class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SheetOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Bento.onAccent : Bento.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? Bento.accent : Bento.page,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Icon(icon, size: 20, color: selected ? fg : Bento.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyles.font14BlackBold.copyWith(color: fg),
                  ),
                ),
                if (selected) Icon(LucideIcons.check, size: 18, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<TransactionType?> showBentoTypeSheet(
  BuildContext context,
  TransactionType current,
) {
  Widget option((TransactionType, String, IconData) t) => Builder(
    builder: (ctx) => _SheetOption(
      icon: t.$3,
      label: t.$2,
      selected: t.$1 == current,
      onTap: () => Navigator.pop(ctx, t.$1),
    ),
  );
  return _sheet<TransactionType>(context, [
    _sheetTitle("نوع المعاملة"),
    for (final t in bentoMainTypes) option(t),
    const SizedBox(height: 6),
    _sheetTitle("قروض"),
    for (final t in bentoLoanTypes) option(t),
  ]);
}

/// Result of the account sheet: an account id, or a request to split.
class AccountPick {
  final String? accountId;
  final bool split;
  const AccountPick.account(this.accountId) : split = false;
  const AccountPick.split() : accountId = null, split = true;
}

Future<AccountPick?> showBentoAccountSheet(
  BuildContext context, {
  required String title,
  required List<AccountModel> accounts,
  required String? selectedId,
  required bool allowSplit,
}) {
  return _sheet<AccountPick>(context, [
    _sheetTitle(title),
    for (final a in accounts)
      Builder(
        builder: (ctx) => _SheetOption(
          icon: LucideIcons.wallet,
          label: a.name,
          selected: a.id == selectedId,
          onTap: () => Navigator.pop(ctx, AccountPick.account(a.id)),
        ),
      ),
    if (allowSplit)
      Builder(
        builder: (ctx) => TextButton.icon(
          onPressed: () => Navigator.pop(ctx, const AccountPick.split()),
          style: TextButton.styleFrom(foregroundColor: Bento.accent),
          icon: const Icon(LucideIcons.split, size: 18),
          label: Text(
            "تقسيم على كذا حساب",
            style: TextStyles.font14BlackBold.copyWith(color: Bento.accent),
          ),
        ),
      ),
  ]);
}

/// Edits the optional fees in place: amount or percentage of the total.
Future<void> showBentoFeesSheet(
  BuildContext context, {
  required TextEditingController controller,
  required bool isPercentage,
  required ValueChanged<bool> onPercentageChanged,
}) {
  var percent = isPercentage;
  // A stored "0" would turn typing "15" into "015".
  if ((double.tryParse(controller.text) ?? 0) == 0) controller.clear();
  final big = TextStyles.font22BlackBlack.copyWith(
    fontSize: 36,
    color: Bento.text,
  );
  return _sheet<void>(context, [
    _sheetTitle("رسوم إضافية"),
    StatefulBuilder(
      builder: (ctx, setSheet) => Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              cursorColor: Bento.accent,
              style: big,
              decoration: InputDecoration(
                hintText: "0",
                hintStyle: big.copyWith(
                  color: Bento.muted.withValues(alpha: 0.5),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
          for (final p in [false, true])
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: ChoiceChip(
                label: Text(p ? "%" : "ج.م"),
                selected: percent == p,
                showCheckmark: false,
                selectedColor: Bento.accent,
                backgroundColor: Bento.page,
                side: BorderSide(color: Bento.border),
                labelStyle: TextStyles.font14BlackBold.copyWith(
                  color: percent == p ? Bento.onAccent : Bento.text,
                ),
                onSelected: (_) {
                  setSheet(() => percent = p);
                  onPercentageChanged(p);
                },
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 12),
    Builder(
      builder: (ctx) => SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: () => Navigator.pop(ctx),
          style: FilledButton.styleFrom(
            backgroundColor: Bento.accent,
            foregroundColor: Bento.onAccent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: const Text("تم"),
        ),
      ),
    ),
  ]);
}
