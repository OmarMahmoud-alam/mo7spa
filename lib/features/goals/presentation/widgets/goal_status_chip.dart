import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';

/// Replaces the check button on money goals: shows how the day / period is
/// going ("لحد دلوقتي تمام ✅", "اتكسرت النهارده", "فاضلك 200 ج.م").
class GoalStatusChip extends StatelessWidget {
  final GoalAutoStatus status;
  final bool large;

  const GoalStatusChip({super.key, required this.status, this.large = false});

  @override
  Widget build(BuildContext context) {
    final c = GoalUi.statusColor(status.state);
    return Semantics(
      label: status.text,
      child: Container(
        height: large ? 52 : 40,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: c.withValues(alpha: 0.5)),
        ),
        child: Text(
          status.text,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              (large ? TextStyles.font16BlackBold : TextStyles.font14BlackBold)
                  .copyWith(color: c),
        ),
      ),
    );
  }
}
