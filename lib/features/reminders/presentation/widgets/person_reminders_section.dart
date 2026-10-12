import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_card.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_form_sheet.dart';

/// A person's reminders (bills, birthday, ...) on their details screen.
class PersonRemindersSection extends StatelessWidget {
  final String personId;

  const PersonRemindersSection({super.key, required this.personId});

  @override
  Widget build(BuildContext context) {
    final reminders = context
        .watch<ReminderCubit>()
        .state
        .where((r) => r.personId == personId && r.isActive)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'التذكيرات',
          actionLabel: 'إضافة',
          onAction: () => showReminderForm(context, personId: personId),
        ),
        if (reminders.isEmpty)
          AppCard(
            onTap: () => showReminderForm(context, personId: personId),
            child: Row(
              children: [
                IconBadge(Icons.notifications_none_rounded, appColors.warning),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'ضيف فاتورة بتدفعها له، أو عيد ميلاده',
                    style: TextStyles.font14BlackRegular.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ),
                Icon(Icons.add_rounded, color: appColors.primary),
              ],
            ),
          )
        else
          for (final r in reminders)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReminderCard(reminder: r, showPerson: false),
            ),
      ],
    );
  }
}
