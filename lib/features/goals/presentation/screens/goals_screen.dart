import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/goal_actions.dart';
import 'package:mo7spa/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_form_sheet.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goals_calendar_view.dart';

/// "أهدافي": every goal with its streak, as a list or as a calendar that
/// also holds one-off things and my reminders.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  bool _calendar = false;
  DateTime _selected = DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showPendingFinishCelebration(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<GoalCubit>();
    final active = cubit.active;
    final finished = cubit.finished;
    final archived = cubit.archived;

    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('أهدافي'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.view_agenda_rounded, size: 18),
                    label: Text('القائمة'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.calendar_month_rounded, size: 18),
                    label: Text('التقويم'),
                  ),
                ],
                selected: {_calendar},
                onSelectionChanged: (s) => setState(() => _calendar = s.first),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: _calendar
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'goals_voice',
                  tooltip: 'ضيف بصوتك',
                  onPressed: () =>
                      showOneTimeForm(context, _selected, listen: true),
                  child: const Icon(Icons.mic_rounded),
                ),
                const SizedBox(width: 10),
                FloatingActionButton.extended(
                  heroTag: 'goals_add_once',
                  onPressed: () => showOneTimeForm(context, _selected),
                  icon: const Icon(Icons.event_available_rounded),
                  label: const Text('حاجة مرة واحدة'),
                ),
              ],
            )
          : FloatingActionButton.extended(
              onPressed: () => showGoalForm(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('هدف جديد'),
            ),
      body: _calendar
          ? GoalsCalendarView(
              selected: _selected,
              onSelect: (d) => setState(() => _selected = d),
            )
          : cubit.state.isEmpty
          ? EmptyState(
              icon: Icons.local_fire_department_rounded,
              color: appColors.orange,
              title: 'لسه مفيش أهداف',
              message: 'ابدأ عادة صغيرة وكمّلها كل يوم. المهم الاستمرار.',
              action: FilledButton.icon(
                onPressed: () => showGoalForm(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('ضيف أول هدف'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                for (final g in active) _GoalTile(goal: g),
                if (finished.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const SectionHeader('خلصت'),
                  for (final g in finished) _GoalTile(goal: g),
                ],
                if (archived.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const SectionHeader('مؤرشفة'),
                  for (final g in archived) _GoalTile(goal: g),
                ],
              ],
            ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  final GoalModel goal;
  const _GoalTile({required this.goal});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<GoalCubit>();
    final p = cubit.progressOf(goal);
    final status = cubit.statusOf(goal);
    final muted = goal.archived || p.finished;
    final streakLine = <String>[
      '🔥 ${GoalText.unitCount(p.unit, p.current)}',
      'أطول ${GoalText.unitCount(p.unit, p.longest)}',
      GoalUi.scheduleLabel(goal),
    ];
    final d = GoalUi.deadlineLabel(p);
    if (d != null) streakLine.add(d);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: muted ? 0.7 : 1,
        child: AppCard(
          padding: const EdgeInsets.all(14),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GoalDetailsScreen(goalId: goal.id),
            ),
          ),
          child: Row(
            children: [
              Text(goal.emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: TextStyles.font16BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      streakLine.join(' • '),
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    if (!muted && status != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        status.text,
                        style: TextStyles.font12BlackBold.copyWith(
                          color: GoalUi.statusColor(status.state),
                        ),
                      ),
                    ] else if (!muted && p.scheduledToday) ...[
                      const SizedBox(height: 4),
                      Text(
                        (goal.weekly ? p.weekMet : p.doneToday)
                            ? 'عملتها النهارده ✅'
                            : 'لسه النهارده',
                        style: TextStyles.font12BlackBold.copyWith(
                          color: (goal.weekly ? p.weekMet : p.doneToday)
                              ? appColors.success
                              : appColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              GoalMenuButton(goal: goal),
            ],
          ),
        ),
      ),
    );
  }
}
