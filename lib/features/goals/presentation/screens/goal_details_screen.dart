import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/goal_actions.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_calendar.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_check_button.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_status_chip.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';

/// One goal: big streak, why, calendar heat-map and today's toggle.
class GoalDetailsScreen extends StatefulWidget {
  final String goalId;
  const GoalDetailsScreen({super.key, required this.goalId});

  @override
  State<GoalDetailsScreen> createState() => _GoalDetailsScreenState();
}

class _GoalDetailsScreenState extends State<GoalDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showPendingFinishCelebration(context);
    });
  }

  Future<void> _extend(GoalModel g) async {
    final cubit = context.read<GoalCubit>();
    final t = cubit.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(t.year, t.month, t.day + 30),
      firstDate: t,
      lastDate: DateTime(t.year + 5),
      helpText: 'مد الهدف لحد امتى؟',
    );
    if (picked != null) await cubit.extend(g, GoalStreak.keyOf(picked));
  }

  Future<void> _restart(GoalModel g) async {
    final cubit = context.read<GoalCubit>();
    final ok = await confirmGoalDialog(
      context,
      title: 'تبدأ من جديد؟',
      message: 'التاريخ والسلسلة هيتمسحوا والهدف هيبقى مفتوح من غير نهاية.',
      confirm: 'ابدأ من جديد',
    );
    if (ok) await cubit.restart(g);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<GoalCubit>();
    final goal = cubit.byId(widget.goalId);
    if (goal == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.search_off_rounded,
          title: 'الهدف مش موجود',
        ),
      );
    }
    final today = cubit.today;
    final p = cubit.progressOf(goal);
    final auto = cubit.autoOf(goal);
    final status = auto?.status;
    final unit = switch (p.unit) {
      GoalStreakUnit.day => 'أيام',
      GoalStreakUnit.week => 'أسابيع',
      GoalStreakUnit.month => 'شهور',
    };
    final why = goal.why?.trim();
    final deadline = GoalUi.deadlineLabel(p);

    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(goal.title),
        actions: [
          GoalMenuButton(
            goal: goal,
            onDeleted: () => Navigator.maybePop(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: p.current > 0
                    ? const [Color(0xFFFF8A3D), Color(0xFFD9381E)]
                    : brandGradient,
              ),
            ),
            child: Column(
              children: [
                Text(
                  p.current > 0 ? '🔥' : goal.emoji,
                  style: const TextStyle(fontSize: 56),
                ),
                Text(
                  '${p.current}',
                  style: const TextStyle(
                    fontSize: 64,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  p.current > 0
                      ? 'سلسلة $unit متواصلة'
                      : (p.hasHistory
                            ? 'ابدأ سلسلة جديدة النهارده'
                            : 'ابدأ أول يوم النهارده'),
                  style: TextStyles.font16BlackBold.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _Pill(
                      '🏅 أطول سلسلة: ${GoalText.unitCount(p.unit, p.longest)}',
                    ),
                    _Pill(GoalUi.scheduleLabel(goal)),
                    if (deadline != null) _Pill('⏳ $deadline'),
                  ],
                ),
              ],
            ),
          ),
          if (why != null && why.isNotEmpty) ...[
            const SizedBox(height: 14),
            AppCard(
              color: appColors.primary.withValues(alpha: 0.08),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💭', style: TextStyle(fontSize: 26)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ليه بتعملها؟',
                          style: TextStyles.font12BlackBold.copyWith(
                            color: appColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          why,
                          style: TextStyles.font18BlackBold.copyWith(
                            color: appColors.textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (p.finished)
            _FinishedBanner(
              goal: goal,
              progress: p,
              onExtend: () => _extend(goal),
              onRestart: () => _restart(goal),
            )
          else ...[
            if (goal.weekly)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  p.weekMet
                      ? 'الأسبوع ده: ${p.weekDone} من ${p.weekTarget} — خلصت المطلوب ✅'
                      : 'الأسبوع ده: ${p.weekDone} من ${p.weekTarget} • فاضل ${GoalText.times(p.weekRemaining)}',
                  textAlign: TextAlign.center,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
              ),
            if (goal.isAuto)
              if (status != null)
                GoalStatusChip(status: status, large: true)
              else
                Text(
                  'النهارده مش يوم الهدف ده — ارتاح 😌',
                  textAlign: TextAlign.center,
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textSecondary,
                  ),
                )
            else if (p.scheduledToday)
              GoalCheckButton(
                goal: goal,
                progress: p,
                large: true,
                onPressed: () => toggleGoalToday(context, goal),
              )
            else
              Text(
                'النهارده مش يوم الهدف ده — ارتاح 😌',
                textAlign: TextAlign.center,
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
          ],
          const SizedBox(height: 18),
          AppCard(
            child: GoalCalendar(
              key: ValueKey(goal.createdAt),
              goal: goal,
              progress: p,
              today: today,
              onDayTap: (d) {
                if (!goal.isAuto) toggleGoalDay(context, goal, d);
              },
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              goal.isAuto
                  ? 'الهدف ده بيتحسب لوحده من معاملاتك'
                  : 'دوس على أي يوم عشان تصلّح لو غلطت',
              style: TextStyles.font12BlackLight.copyWith(
                color: appColors.textSecondary,
              ),
            ),
          ),
          if (goal.endDate != null) ...[
            const SizedBox(height: 4),
            Center(
              child: Text(
                'النهاية: ${DateFormat('d MMMM yyyy', 'ar_EG').format(GoalStreak.parseKey(goal.endDate!)!)}',
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyles.font12BlackBold.copyWith(color: Colors.white),
      ),
    );
  }
}

class _FinishedBanner extends StatelessWidget {
  final GoalModel goal;
  final GoalProgress progress;
  final VoidCallback onExtend;
  final VoidCallback onRestart;

  const _FinishedBanner({
    required this.goal,
    required this.progress,
    required this.onExtend,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'الهدف ده خلص 🎉',
            textAlign: TextAlign.center,
            style: TextStyles.font18BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            GoalCelebration.finish(goal, progress).message,
            textAlign: TextAlign.center,
            style: TextStyles.font14BlackRegular.copyWith(
              color: appColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onExtend,
                  child: const Text('مد الهدف'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onRestart,
                  child: const Text('ابدأ من جديد'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
