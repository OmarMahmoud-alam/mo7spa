import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';

/// Month heat-map: done days colored, grace days amber, unscheduled dimmed.
/// Swipe between months; tap a day to fix a mistake.
class GoalCalendar extends StatefulWidget {
  final GoalModel goal;
  final GoalProgress progress;
  final DateTime today;
  final ValueChanged<DateTime> onDayTap;

  const GoalCalendar({
    super.key,
    required this.goal,
    required this.progress,
    required this.today,
    required this.onDayTap,
  });

  @override
  State<GoalCalendar> createState() => _GoalCalendarState();
}

class _GoalCalendarState extends State<GoalCalendar> {
  static const _cell = 44.0;
  late final PageController _controller;
  late DateTime _first;
  late int _count;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    var first = widget.goal.createdAt;
    for (final k in widget.goal.completedDates) {
      final d = GoalStreak.parseKey(k);
      if (d != null && d.isBefore(first)) first = d;
    }
    _first = DateTime(first.year, first.month);
    final last = widget.today;
    _count = (last.year - _first.year) * 12 + last.month - _first.month + 1;
    _page = _count - 1;
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  DateTime _month(int page) => DateTime(_first.year, _first.month + page);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'الشهر اللي قبله',
              onPressed: _page > 0
                  ? () => _controller.previousPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    )
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy', 'ar_EG').format(_month(_page)),
                textAlign: TextAlign.center,
                style: TextStyles.font16BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              tooltip: 'الشهر اللي بعده',
              onPressed: _page < _count - 1
                  ? () => _controller.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    )
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
          ],
        ),
        Row(
          children: [
            for (final s in GoalUi.weekdayInitials)
              Expanded(
                child: Center(
                  child: Text(
                    s,
                    style: TextStyles.font12BlackBold.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: _cell * 6,
          child: PageView.builder(
            controller: _controller,
            itemCount: _count,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => _MonthGrid(
              month: _month(i),
              progress: widget.progress,
              today: widget.today,
              cell: _cell,
              onDayTap: widget.onDayTap,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const _Legend(),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final GoalProgress progress;
  final DateTime today;
  final double cell;
  final ValueChanged<DateTime> onDayTap;

  const _MonthGrid({
    required this.month,
    required this.progress,
    required this.today,
    required this.cell,
    required this.onDayTap,
  });

  @override
  Widget build(BuildContext context) {
    final lead = GoalStreak.saturdayIndex(month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    return Column(
      children: [
        for (var row = 0; row < 6; row++)
          SizedBox(
            height: cell,
            child: Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: () {
                      final day = row * 7 + col - lead + 1;
                      if (day < 1 || day > daysInMonth) {
                        return const SizedBox.shrink();
                      }
                      final date = DateTime(month.year, month.month, day);
                      return _DayCell(
                        date: date,
                        state: progress.stateOn(date),
                        isToday:
                            GoalStreak.keyOf(date) == GoalStreak.keyOf(today),
                        onTap: onDayTap,
                      );
                    }(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime date;
  final GoalDayState state;
  final bool isToday;
  final ValueChanged<DateTime> onTap;

  const _DayCell({
    required this.date,
    required this.state,
    required this.isToday,
    required this.onTap,
  });

  bool get _tappable =>
      state != GoalDayState.future && state != GoalDayState.afterEnd;

  @override
  Widget build(BuildContext context) {
    final filled = state == GoalDayState.done;
    final dim =
        state == GoalDayState.unscheduled ||
        state == GoalDayState.future ||
        state == GoalDayState.afterEnd;
    final base = GoalUi.dayColor(state);
    final bg = filled
        ? base
        : (state == GoalDayState.grace || state == GoalDayState.missed)
        ? base.withValues(alpha: 0.18)
        : Colors.transparent;
    final fg = filled
        ? Colors.white
        : dim
        ? appColors.textSecondary.withValues(alpha: 0.4)
        : appColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Semantics(
        button: _tappable,
        label: '${date.day} ${_label(state)}',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _tappable ? () => onTap(date) : null,
          child: Container(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isToday
                    ? appColors.primary
                    : state == GoalDayState.grace
                    ? base
                    : Colors.transparent,
                width: isToday ? 2 : 1.2,
              ),
            ),
            alignment: Alignment.center,
            child: state == GoalDayState.grace
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${date.day}',
                        style: TextStyles.font14BlackBold.copyWith(color: fg),
                      ),
                      Icon(Icons.shield_rounded, size: 10, color: base),
                    ],
                  )
                : Text(
                    '${date.day}',
                    style: TextStyles.font14BlackBold.copyWith(color: fg),
                  ),
          ),
        ),
      ),
    );
  }

  static String _label(GoalDayState s) => switch (s) {
    GoalDayState.done => 'عملتها',
    GoalDayState.grace => 'يوم سماح',
    GoalDayState.missed => 'فاتك',
    _ => '',
  };
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color c, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          t,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
      ],
    );
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        item(GoalUi.dayColor(GoalDayState.done), 'عملتها'),
        item(GoalUi.dayColor(GoalDayState.grace), 'يوم سماح'),
        item(
          GoalUi.dayColor(GoalDayState.missed).withValues(alpha: 0.3),
          'فاتك',
        ),
      ],
    );
  }
}
