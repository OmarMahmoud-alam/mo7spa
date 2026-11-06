import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_actions.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_form_sheet.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_ui.dart';

Future<void> showReminderDetails(BuildContext context, ReminderModel r) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: context.read<ReminderCubit>()),
        BlocProvider.value(value: context.read<PeopleCubit>()),
      ],
      child: _ReminderDetails(id: r.id),
    ),
  );
}

class _ReminderDetails extends StatelessWidget {
  final String id;
  const _ReminderDetails({required this.id});

  Future<void> _delete(BuildContext context, ReminderModel r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف التذكير'),
        content: Text('هتمسح "${r.title}" وكل تاريخه؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('حذف', style: TextStyle(color: appColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await context.read<ReminderCubit>().delete(r.id);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.select(
      (ReminderCubit c) => c.state.where((e) => e.id == id).firstOrNull,
    );
    if (r == null) return const SizedBox(height: 120);
    final person = context.select(
      (PeopleCubit c) => c.state.where((p) => p.id == r.personId).firstOrNull,
    );
    final now = DateTime.now();
    final history = r.doneHistory.reversed.toList();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const SheetHandle(),
          Row(
            children: [
              IconBadge(r.kind.icon, r.kind.color, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      style: TextStyles.font18BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.kind.label} • ${person?.name ?? 'أنا'}',
                      style: TextStyles.font14BlackRegular.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'تعديل',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showReminderForm(context, reminder: r),
              ),
              IconButton(
                tooltip: 'حذف',
                icon: Icon(Icons.delete_outline, color: appColors.error),
                onPressed: () => _delete(context, r),
              ),
              IconButton(
                tooltip: 'إغلاق',
                icon: Icon(Icons.close_rounded, color: appColors.textSecondary),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _InfoRow(
                  Icons.event_rounded,
                  'الميعاد الجاي',
                  r.isActive
                      ? '${ReminderText.dateWithYear(r.dueDate)} (${ReminderText.due(r.copyWith(clearSnooze: true), now)})'
                      : 'خلص',
                ),
                if (r.snoozedUntil != null)
                  _InfoRow(
                    Icons.snooze_rounded,
                    'متأجل لحد',
                    ReminderText.date(r.snoozedUntil!),
                    trailing: TextButton(
                      onPressed: () =>
                          context.read<ReminderCubit>().clearSnooze(r),
                      child: const Text('إلغاء'),
                    ),
                  ),
                _InfoRow(Icons.repeat_rounded, 'التكرار', r.repeat.label),
                _InfoRow(
                  Icons.schedule_rounded,
                  'وقت التنبيه',
                  r.notify
                      ? ReminderText.time(r.notifyMinutes)
                      : 'من غير تنبيه',
                ),
                if (r.amount != null)
                  _InfoRow(
                    Icons.payments_outlined,
                    'المبلغ',
                    '${MoneyFormat.decimal(r.amount! / 100)} ج.م',
                  ),
                if (r.paymentIds.isNotEmpty)
                  _InfoRow(
                    Icons.receipt_long_rounded,
                    'اتسجلت مصروف',
                    '${r.paymentIds.length} مرة',
                  ),
                if (r.notes != null && r.notes!.isNotEmpty)
                  _InfoRow(Icons.notes_rounded, 'ملاحظات', r.notes!),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (r.isActive)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showSnoozeSheet(context, r),
                    icon: const Icon(Icons.snooze_rounded),
                    label: const Text('ذكرني بعدين'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => markReminderDone(context, r),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(r.kind.doneLabel),
                  ),
                ),
              ],
            )
          else
            FilledButton.icon(
              onPressed: () => showReminderForm(context, reminder: r),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('فعّله تاني'),
            ),
          const SizedBox(height: 22),
          SectionHeader(r.kind == ReminderKind.bill ? 'سجل الدفع' : 'السجل'),
          if (history.isEmpty)
            Text(
              'لسه متسجلش ولا مرة',
              style: TextStyles.font14BlackRegular.copyWith(
                color: appColors.textSecondary,
              ),
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < history.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: appColors.border),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.check_circle_rounded,
                        color: appColors.success,
                        size: 20,
                      ),
                      title: Text(
                        ReminderText.dateWithYear(history[i]),
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textPrimary,
                        ),
                      ),
                      trailing: Text(
                        ReminderText.time(
                          history[i].hour * 60 + history[i].minute,
                        ),
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  const _InfoRow(this.icon, this.label, this.value, {this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: appColors.textSecondary),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyles.font14BlackRegular.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyles.font14BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
