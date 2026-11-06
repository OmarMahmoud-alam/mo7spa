import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_ui.dart';

/// Marks [r] done and offers undo. A bill first asks whether to record the
/// payment as an expense; if so the expense form opens prefilled and the
/// reminder is linked to the saved transaction.
Future<void> markReminderDone(BuildContext context, ReminderModel r) async {
  final cubit = context.read<ReminderCubit>();
  final messenger = ScaffoldMessenger.of(context);
  TransactionModel? paid;
  if (r.kind == ReminderKind.bill) {
    final record = await _askRecordPayment(context, r);
    if (record == null || !context.mounted) return;
    if (record) {
      final now = DateTime.now();
      paid = await AppNavigator.transactionForm(
        context,
        TransactionType.pay,
        draft: TransactionModel(
          id: '',
          type: TransactionType.pay,
          amount: r.amount ?? 0,
          date: now,
          createdAt: now,
          fromAccountId: r.accountId,
          categoryId: r.categoryId,
          subCategoryId: r.subCategoryId,
          note: r.title,
        ),
      );
      if (paid == null) return; // closed the form: nothing was paid
    }
  }
  final previous = paid == null
      ? await cubit.markDone(r)
      : await cubit.markPaid(r, paid);
  final transactions = context.mounted
      ? context.read<TransactionsBloc>()
      : null;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          paid != null
              ? 'اتسجلت "${r.title}" مصروف ${MoneyFormat.decimal(paid.amount / 100)} ج.م'
              : r.kind == ReminderKind.bill
              ? 'تمام، اتسجل إن "${r.title}" اتدفعت'
              : 'تمام، اتسجل إن "${r.title}" اتعمل',
        ),
        persist: false,
        action: SnackBarAction(
          label: 'تراجع',
          onPressed: () {
            cubit.restore(previous);
            if (paid != null) transactions?.add(DeleteTransaction(paid.id));
          },
        ),
      ),
    );
}

/// true = record an expense, false = only mark paid, null = cancelled.
Future<bool?> _askRecordPayment(BuildContext context, ReminderModel r) {
  Widget option(
    BuildContext ctx,
    IconData icon,
    String title,
    String subtitle,
    bool value,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => Navigator.pop(ctx, value),
      child: Row(
        children: [
          Icon(icon, color: appColors.primary),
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
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  final amount = r.amount == null
      ? ''
      : ' (${MoneyFormat.decimal(r.amount! / 100)} ج.م)';
  return showModalBottomSheet<bool>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            SheetHeader('دفعت "${r.title}"؟'),
            const SizedBox(height: 14),
            option(
              ctx,
              Icons.receipt_long_rounded,
              'سجّلها مصروف$amount',
              'هتتخصم من حسابك وتظهر في معاملاتك',
              true,
            ),
            option(
              ctx,
              Icons.check_rounded,
              'اتدفعت بس',
              'من غير ما تتسجل في الحسابات',
              false,
            ),
          ],
        ),
      ),
    ),
  );
}

/// "ذكرني بعدين": tomorrow / 2 days / a week / pick a date.
Future<void> showSnoozeSheet(BuildContext context, ReminderModel r) async {
  final cubit = context.read<ReminderCubit>();
  final choice = await showModalBottomSheet<Object>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            SheetHeader('ذكرني بـ "${r.title}" كمان…'),
            const SizedBox(height: 14),
            for (final (days, label) in const [
              (1, 'بكرة'),
              (2, 'يومين'),
              (3, '3 أيام'),
              (7, 'أسبوع'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  onTap: () => Navigator.pop(ctx, days),
                  child: Row(
                    children: [
                      Icon(Icons.snooze_rounded, color: appColors.primary),
                      const SizedBox(width: 12),
                      Text(
                        label,
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () => Navigator.pop(ctx, 'pick'),
              child: Row(
                children: [
                  Icon(Icons.event_rounded, color: appColors.primary),
                  const SizedBox(width: 12),
                  Text(
                    'اختار يوم',
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice is int) {
    await cubit.snooze(r, choice);
  } else {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    await cubit.snoozeUntil(r, picked);
  }
  if (context.mounted) {
    final updated = cubit.state.where((e) => e.id == r.id).firstOrNull;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'هفكرك ${updated == null ? '' : ReminderText.due(updated, DateTime.now())}',
          ),
        ),
      );
  }
}
