import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_celebration_dialog.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_form_sheet.dart';

/// Toggles today's check and celebrates streak milestones.
Future<void> toggleGoalToday(BuildContext context, GoalModel goal) async {
  HapticFeedback.mediumImpact();
  final cubit = context.read<GoalCubit>();
  final result = await cubit.toggleToday(goal, seed: Random().nextInt(1 << 20));
  final cel = result?.celebration;
  if (cel != null && context.mounted) await showGoalCelebration(context, cel);
}

/// Fixes a past (or today's) day from the calendar.
Future<void> toggleGoalDay(
  BuildContext context,
  GoalModel goal,
  DateTime day,
) async {
  HapticFeedback.selectionClick();
  final cubit = context.read<GoalCubit>();
  final result = await cubit.setDone(
    goal,
    day,
    !goal.isDone(day),
    seed: Random().nextInt(1 << 20),
  );
  final cel = result?.celebration;
  if (cel != null && context.mounted) await showGoalCelebration(context, cel);
}

/// Shows the finish celebration for a goal that just reached its deadline.
Future<void> showPendingFinishCelebration(BuildContext context) async {
  final cubit = context.read<GoalCubit>();
  final goal = await cubit.claimFinishCelebration();
  if (goal != null && context.mounted) {
    final progress = cubit.progressOf(goal);
    await showGoalCelebration(
      context,
      GoalCelebration.finish(goal, progress, seed: Random().nextInt(1 << 20)),
    );
    return;
  }
  // A money goal's streak grows by itself when a day or period ends.
  final auto = await cubit.claimAutoCelebration(
    seed: Random().nextInt(1 << 20),
  );
  if (auto != null && context.mounted) {
    await showGoalCelebration(context, auto.celebration);
  }
}

Future<bool> confirmGoalDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}

enum _GoalMenu { edit, archive, unarchive, delete }

/// Edit / archive / delete menu used on the list and the goal page.
class GoalMenuButton extends StatelessWidget {
  final GoalModel goal;

  /// Called after the goal was deleted (e.g. to close the goal page).
  final VoidCallback? onDeleted;

  const GoalMenuButton({super.key, required this.goal, this.onDeleted});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_GoalMenu>(
      tooltip: 'المزيد',
      onSelected: (v) async {
        final cubit = context.read<GoalCubit>();
        switch (v) {
          case _GoalMenu.edit:
            showGoalForm(context, goal: goal);
          case _GoalMenu.archive:
            final ok = await confirmGoalDialog(
              context,
              title: 'أرشفة الهدف؟',
              message:
                  '"${goal.title}" هيتشال من أهداف النهارده وتنبيهاته هتقف، '
                  'وتقدر ترجعه في أي وقت.',
              confirm: 'أرشفة',
            );
            if (ok) await cubit.setArchived(goal, true);
          case _GoalMenu.unarchive:
            await cubit.setArchived(goal, false);
          case _GoalMenu.delete:
            final ok = await confirmGoalDialog(
              context,
              title: 'مسح الهدف؟',
              message: 'هيتمسح "${goal.title}" وكل تاريخه وسلسلته نهائيًا.',
              confirm: 'مسح',
            );
            if (ok) {
              await cubit.delete(goal.id);
              onDeleted?.call();
            }
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: _GoalMenu.edit, child: Text('تعديل')),
        goal.archived
            ? const PopupMenuItem(
                value: _GoalMenu.unarchive,
                child: Text('إرجاع من الأرشيف'),
              )
            : const PopupMenuItem(
                value: _GoalMenu.archive,
                child: Text('أرشفة'),
              ),
        const PopupMenuItem(value: _GoalMenu.delete, child: Text('مسح')),
      ],
    );
  }
}
