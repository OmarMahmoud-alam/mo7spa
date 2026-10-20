import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';

/// Big "عملتها ✅" toggle for today.
class GoalCheckButton extends StatelessWidget {
  final GoalModel goal;
  final GoalProgress progress;
  final VoidCallback onPressed;
  final bool large;

  const GoalCheckButton({
    super.key,
    required this.goal,
    required this.progress,
    required this.onPressed,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final doneToday = progress.doneToday;
    // A weekly goal whose target is met shows as done even if today isn't.
    final checked = doneToday || (goal.weekly && progress.weekMet);
    final green = appColors.success;
    final label = checked
        ? (doneToday ? 'عملتها ✅' : 'خلصت الأسبوع ✅')
        : 'عملتها؟';
    final h = large ? 56.0 : 44.0;
    return Semantics(
      button: true,
      checked: checked,
      label: '${goal.title}: $label',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: h,
        decoration: BoxDecoration(
          color: checked ? green : Colors.transparent,
          borderRadius: BorderRadius.circular(h / 2),
          border: Border.all(color: checked ? green : appColors.borderDefault),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(h / 2),
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: large ? 28 : 16),
              child: Row(
                mainAxisSize: large ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      checked
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(checked),
                      size: large ? 26 : 22,
                      color: checked ? Colors.white : appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style:
                        (large
                                ? TextStyles.font16BlackBold
                                : TextStyles.font14BlackBold)
                            .copyWith(
                              color: checked
                                  ? Colors.white
                                  : appColors.textPrimary,
                            ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
