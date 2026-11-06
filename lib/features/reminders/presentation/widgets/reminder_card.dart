import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_actions.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_details_sheet.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_ui.dart';

class ReminderCard extends StatelessWidget {
  final ReminderModel reminder;

  /// Hide the person name (e.g. on that person's own screen).
  final bool showPerson;

  const ReminderCard({
    super.key,
    required this.reminder,
    this.showPerson = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = reminder;
    final now = DateTime.now();
    final person = context.select(
      (PeopleCubit c) => c.state.where((p) => p.id == r.personId).firstOrNull,
    );
    final status = ReminderSchedule.status(r, now);
    final urgent =
        status == ReminderStatus.overdue || status == ReminderStatus.today;
    final dueColor = ReminderText.dueColor(r, now);

    final meta = <String>[
      if (showPerson) person?.name ?? 'أنا',
      r.repeat.label,
      if (!r.notify) 'من غير تنبيه',
      if (r.amount != null) '${MoneyFormat.decimal(r.amount! / 100)} ج.م',
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      onTap: () => showReminderDetails(context, r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(r.kind.icon, r.kind.color, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.font16BlackBold.copyWith(
                        color: r.isActive
                            ? appColors.textPrimary
                            : appColors.textSecondary,
                        decoration: r.isActive
                            ? null
                            : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      meta.join(' • '),
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: dueColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (r.snoozedUntil != null) ...[
                      Icon(Icons.snooze_rounded, size: 13, color: dueColor),
                      const SizedBox(width: 3),
                    ],
                    Text(
                      ReminderText.due(r, now),
                      style: TextStyles.font12BlackBold.copyWith(
                        color: dueColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.history_rounded,
                size: 15,
                color: appColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  r.lastDoneAt == null
                      ? 'لسه متسجلش ولا مرة'
                      : '${r.kind.lastDonePrefix}: ${ReminderText.sinceDone(r.lastDoneAt!, now)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ),
              if (r.isActive) ...[
                TextButton(
                  onPressed: () => showSnoozeSheet(context, r),
                  style: TextButton.styleFrom(
                    foregroundColor: appColors.textSecondary,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('ذكرني بعدين'),
                ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: () => markReminderDone(context, r),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    backgroundColor: urgent
                        ? appColors.primary
                        : appColors.primaryLight,
                    foregroundColor: urgent ? Colors.white : appColors.primary,
                    textStyle: TextStyles.font14BlackBold,
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(r.kind.doneLabel),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
