import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/amount_text.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/utils/transaction_type_extension.dart';

/// One transaction row. Shows the category (icon, color, name) when it has
/// one, and the amount on a single line.
///
/// With [grouped] it draws no card of its own, for use inside a shared card
/// (see [TransactionGroupCard]).
class TransactionCard extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback? onTap;
  final bool grouped;

  const TransactionCard({
    super.key,
    required this.transaction,
    this.onTap,
    this.grouped = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final category = context.select<CategoriesBloc, CategoryModel?>((b) {
      final s = b.state;
      if (t.categoryId == null || s is! CategoriesLoaded) return null;
      return s.categories.where((c) => c.id == t.categoryId).firstOrNull;
    });
    final subName = category?.subCategories
        .where((s) => s.id == t.subCategoryId)
        .firstOrNull
        ?.name;

    final prefix = t.type.amountPrefix;
    final amountColor = prefix.isEmpty ? appColors.textPrimary : t.type.color;
    final iconColor = category != null ? Color(category.color) : t.type.color;
    final icon = category?.iconPoint ?? t.type.icon;

    final note = t.note?.trim() ?? '';
    final categoryLabel = category == null
        ? null
        : (subName == null ? category.name : '${category.name} › $subName');
    final title = note.isNotEmpty
        ? note
        : (categoryLabel ?? t.loanTitle ?? t.type.label);
    // Whatever the title didn't already say, then the date.
    final detail = note.isNotEmpty
        ? (categoryLabel ?? t.type.label)
        : (title == t.type.label ? null : t.type.label);
    final date = DateFormat('d MMM', 'ar').format(t.date);
    final subtitle = detail == null ? date : '$detail • $date';

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          IconBadge(icon, iconColor, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AmountText(t.amount, sign: prefix, color: amountColor),
        ],
      ),
    );

    if (grouped) {
      return InkWell(onTap: onTap, child: row);
    }
    return AppCard(
      padding: EdgeInsets.zero,
      radius: 16,
      onTap: onTap,
      child: row,
    );
  }
}

/// Several transactions in one card, separated by hairlines.
class TransactionGroupCard extends StatelessWidget {
  final List<TransactionModel> transactions;
  final void Function(TransactionModel) onTap;

  const TransactionGroupCard({
    super.key,
    required this.transactions,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < transactions.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 68,
                endIndent: 14,
                color: appColors.border,
              ),
            TransactionCard(
              transaction: transactions[i],
              grouped: true,
              onTap: () => onTap(transactions[i]),
            ),
          ],
        ],
      ),
    );
  }
}
