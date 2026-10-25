import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/goals/data/goal_agenda.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/goal_actions.dart';
import 'package:mo7spa/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_details_sheet.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_form_sheet.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_ui.dart';

/// Opens the reminder form as a one-off on [day] (today if [day] is past).
Future<void> showOneTimeForm(BuildContext context, DateTime day) {
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  return showReminderForm(
    context,
    kind: ReminderKind.general,
    repeat: ReminderRepeat.once,
    date: day.isBefore(today) ? today : day,
  );
}

/// "أهدافي" as a month calendar: each day shows its goals and my (non-daily)
/// reminders; tap a day for its list and to add something once on it.
class GoalsCalendarView extends StatefulWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  const GoalsCalendarView({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  @override
  State<GoalsCalendarView> createState() => _GoalsCalendarViewState();
}

class _GoalsCalendarViewState extends State<GoalsCalendarView> {
  static const _back = 12, _ahead = 24, _cell = 48.0;
  late final DateTime _base;
  late final PageController _controller;
  int _page = _back;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _base = DateTime(n.year, n.month - _back);
    final s = widget.selected;
    _page = ((s.year - _base.year) * 12 + s.month - _base.month).clamp(
      0,
      _back + _ahead,
    );
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  DateTime _month(int page) => DateTime(_base.year, _base.month + page);

  void _go(int delta) => _controller.animateToPage(
    _page + delta,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalCubit>();
    final reminders = context.watch<ReminderCubit>().state;
    final today = goals.today;
    final month = _month(_page);
    // This month and its neighbours (seen while swiping), plus the selection.
    final from = DateTime(month.year, month.month - 1);
    final to = DateTime(month.year, month.month + 2, 0);
    final pairs = [
      for (final g in goals.state)
        if (!g.archived) (g, goals.progressOf(g)),
    ];
    final agenda = GoalAgenda.build(
      goals: pairs,
      reminders: reminders,
      from: from.isAfter(widget.selected) ? widget.selected : from,
      to: to.isBefore(widget.selected) ? widget.selected : to,
    );
    final selectedDay =
        agenda[GoalStreak.keyOf(widget.selected)] ?? AgendaDay.empty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'الشهر اللي قبله',
                    onPressed: _page > 0 ? () => _go(-1) : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  Expanded(
                    child: Text(
                      DateFormat('MMMM yyyy', 'ar_EG').format(month),
                      textAlign: TextAlign.center,
                      style: TextStyles.font16BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'الشهر اللي بعده',
                    onPressed: _page < _back + _ahead ? () => _go(1) : null,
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
                  itemCount: _back + _ahead + 1,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => _MonthGrid(
                    month: _month(i),
                    agenda: agenda,
                    today: today,
                    selected: widget.selected,
                    cell: _cell,
                    onTap: widget.onSelect,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const _Legend(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _DayAgenda(day: widget.selected, today: today, agenda: selectedDay),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final Map<String, AgendaDay> agenda;
  final DateTime today;
  final DateTime selected;
  final double cell;
  final ValueChanged<DateTime> onTap;

  const _MonthGrid({
    required this.month,
    required this.agenda,
    required this.today,
    required this.selected,
    required this.cell,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lead = GoalStreak.saturdayIndex(month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final todayKey = GoalStreak.keyOf(today);
    final selectedKey = GoalStreak.keyOf(selected);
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
                      final key = GoalStreak.keyOf(date);
                      return _DayCell(
                        date: date,
                        day: agenda[key] ?? AgendaDay.empty,
                        isToday: key == todayKey,
                        isPast: key.compareTo(todayKey) < 0,
                        selected: key == selectedKey,
                        onTap: onTap,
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
  final AgendaDay day;
  final bool isToday;
  final bool isPast;
  final bool selected;
  final ValueChanged<DateTime> onTap;

  const _DayCell({
    required this.date,
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.selected,
    required this.onTap,
  });

  /// Green: every goal done; red: a past day with a missed goal; grey: open.
  Color? get _goalsDot {
    if (day.goals.isEmpty) return null;
    if (day.goals.every((g) => g.done)) {
      return GoalUi.dayColor(GoalDayState.done);
    }
    if (day.goals.any((g) => g.state == GoalDayState.missed)) {
      return GoalUi.dayColor(GoalDayState.missed);
    }
    return appColors.textSecondary.withValues(alpha: 0.5);
  }

  @override
  Widget build(BuildContext context) {
    final goalsDot = _goalsDot;
    final pendingReminders = day.reminders.where((r) => !r.done).toList();
    final reminderDot = day.reminders.isEmpty
        ? null
        : pendingReminders.isEmpty
        ? GoalUi.dayColor(GoalDayState.done)
        : pendingReminders.first.reminder.kind.color;
    final fg = selected
        ? Colors.white
        : isPast
        ? appColors.textSecondary
        : appColors.textPrimary;
    final parts = [
      if (day.goals.isNotEmpty)
        '${day.goals.where((g) => g.done).length} من ${day.goals.length} أهداف',
      if (day.reminders.isNotEmpty) '${day.reminders.length} تذكير',
    ];
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${date.day} ${parts.join('، ')}',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onTap(date),
          child: Container(
            decoration: BoxDecoration(
              color: selected ? appColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isToday && !selected
                    ? appColors.primary
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyles.font14BlackBold.copyWith(color: fg),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 6,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final c in [goalsDot, reminderDot])
                        if (c != null)
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                              color: selected ? Colors.white : c,
                              shape: BoxShape.circle,
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color c, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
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
      spacing: 14,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        item(GoalUi.dayColor(GoalDayState.done), 'خلصت'),
        item(GoalUi.dayColor(GoalDayState.missed), 'فاتك هدف'),
        item(appColors.textSecondary.withValues(alpha: 0.5), 'أهداف لسه'),
        item(appColors.blue, 'تذكير'),
      ],
    );
  }
}

/// Everything on the selected day, with a button to add a one-off.
class _DayAgenda extends StatelessWidget {
  final DateTime day;
  final DateTime today;
  final AgendaDay agenda;

  const _DayAgenda({
    required this.day,
    required this.today,
    required this.agenda,
  });

  @override
  Widget build(BuildContext context) {
    final key = GoalStreak.keyOf(day);
    final todayKey = GoalStreak.keyOf(today);
    final title = key == todayKey
        ? 'النهارده'
        : DateFormat('EEEE d MMMM', 'ar_EG').format(day);
    final canCheck = key.compareTo(todayKey) <= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title,
          actionLabel: 'ضيف حاجة',
          onAction: () => showOneTimeForm(context, day),
        ),
        if (agenda.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'مفيش حاجة في اليوم ده.\nضيف حاجة مرة واحدة وهنفكرك بيها في ميعادها.',
              textAlign: TextAlign.center,
              style: TextStyles.font14BlackRegular.copyWith(
                color: appColors.textSecondary,
                height: 1.6,
              ),
            ),
          ),
        for (final g in agenda.goals)
          _GoalRow(item: g, day: day, canCheck: canCheck),
        for (final r in agenda.reminders) _ReminderRow(item: r),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  final AgendaGoal item;
  final DateTime day;
  final bool canCheck;

  const _GoalRow({
    required this.item,
    required this.day,
    required this.canCheck,
  });

  @override
  Widget build(BuildContext context) {
    final g = item.goal;
    final checkable = canCheck && !g.isAuto;
    final color = item.done
        ? appColors.success
        : item.state == GoalDayState.missed
        ? GoalUi.dayColor(GoalDayState.missed)
        : appColors.textSecondary;
    final status = switch (item.state) {
      GoalDayState.done => 'عملتها ✅',
      GoalDayState.grace => 'يوم سماح',
      GoalDayState.missed => 'فاتك',
      GoalDayState.future => GoalUi.scheduleLabel(g),
      _ => g.isAuto ? 'بيتحسب من معاملاتك' : 'لسه',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => GoalDetailsScreen(goalId: g.id)),
        ),
        child: Row(
          children: [
            Text(g.emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    g.title,
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    status,
                    style: TextStyles.font12BlackLight.copyWith(color: color),
                  ),
                ],
              ),
            ),
            if (checkable)
              IconButton(
                tooltip: item.done ? 'شيل العلامة' : 'عملتها',
                onPressed: () => toggleGoalDay(context, g, day),
                icon: Icon(
                  item.done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: item.done
                      ? appColors.success
                      : appColors.textSecondary,
                  size: 28,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final AgendaReminder item;
  const _ReminderRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final r = item.reminder;
    final meta = [
      r.repeat.label,
      ReminderText.time(r.notifyMinutes),
      if (item.done) 'اتعمل ✅',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        onTap: () => showReminderDetails(context, r),
        child: Row(
          children: [
            IconBadge(r.kind.icon, r.kind.color, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.title,
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                      decoration: item.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta.join(' • '),
                    style: TextStyles.font12BlackLight.copyWith(
                      color: item.done
                          ? appColors.success
                          : appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
