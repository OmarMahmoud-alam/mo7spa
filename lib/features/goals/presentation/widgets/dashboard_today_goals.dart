import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/goal_actions.dart';
import 'package:mo7spa/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:mo7spa/features/goals/presentation/screens/goals_screen.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_check_button.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_form_sheet.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_status_chip.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';

/// Home card "أهداف النهارده".
class DashboardTodayGoals extends StatefulWidget {
  const DashboardTodayGoals({super.key});

  @override
  State<DashboardTodayGoals> createState() => _DashboardTodayGoalsState();
}

class _DashboardTodayGoalsState extends State<DashboardTodayGoals>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkFinish());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the background (maybe after midnight): refresh "today".
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      _checkFinish();
    }
  }

  void _checkFinish() {
    if (mounted) showPendingFinishCelebration(context);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<GoalCubit>();
    final due = cubit.dueToday;
    final hasAny = cubit.active.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            'أهداف النهارده',
            actionLabel: 'الكل',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GoalsScreen()),
            ),
          ),
          if (!hasAny)
            AppCard(
              child: Column(
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 36)),
                  const SizedBox(height: 8),
                  Text(
                    'ابدأ عادة صغيرة وكمّلها كل يوم',
                    style: TextStyles.font16BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'من غير أرقام ولا ضغط — يوم بعد يوم بس',
                    style: TextStyles.font14BlackRegular.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => showGoalForm(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('ضيف أول هدف'),
                  ),
                ],
              ),
            )
          else if (due.isEmpty)
            AppCard(
              child: Text(
                'مفيش أهداف مطلوبة النهارده 🎉',
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            )
          else
            for (final g in due)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _GoalRow(
                  goal: g,
                  progress: cubit.progressOf(g),
                  status: cubit.statusOf(g),
                ),
              ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  final GoalModel goal;
  final GoalProgress progress;
  final GoalAutoStatus? status;
  const _GoalRow({
    required this.goal,
    required this.progress,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => GoalDetailsScreen(goalId: goal.id)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(goal.emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.font16BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      GoalUi.subtitle(goal, progress),
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (goal.isAuto) ...[
            if (status != null) GoalStatusChip(status: status!),
          ] else
            GoalCheckButton(
              goal: goal,
              progress: progress,
              onPressed: () => toggleGoalToday(context, goal),
            ),
        ],
      ),
    );
  }
}
