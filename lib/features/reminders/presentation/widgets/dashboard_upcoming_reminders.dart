import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/shell/home_shell.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_card.dart';

/// Up to three reminders due within a week (or late). Hidden when none.
class DashboardUpcomingReminders extends StatelessWidget {
  const DashboardUpcomingReminders({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming = context
        .watch<ReminderCubit>()
        .state
        .where((ReminderModel r) {
          final s = ReminderSchedule.status(r, now);
          return s == ReminderStatus.overdue ||
              s == ReminderStatus.today ||
              s == ReminderStatus.thisWeek;
        })
        .take(3)
        .toList();
    if (upcoming.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            'التذكيرات الجاية',
            actionLabel: 'الكل',
            onAction: () => HomeShell.select(context, HomeTab.reminders),
          ),
          for (final r in upcoming)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReminderCard(reminder: r),
            ),
        ],
      ),
    );
  }
}
