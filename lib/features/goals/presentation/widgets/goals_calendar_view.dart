import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/goals/data/goal_agenda.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/goal_actions.dart';
import 'package:mo7spa/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_actions.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_details_sheet.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_form_sheet.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_ui.dart';

/// Opens the reminder form as a one-off on [day] (today if [day] is past);
/// [listen] starts the microphone right away.
Future<void> showOneTimeForm(
  BuildContext context,
  DateTime day, {
  bool listen = false,
}) {
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  return showReminderForm(
    context,
    kind: ReminderKind.general,
    repeat: ReminderRepeat.once,
    date: day.isBefore(today) ? today : day,
    listen: listen,
  );
}

/// Moves a dragged reminder to [day] and offers undo.
Future<void> _moveReminder(
  BuildContext context,
  AgendaReminder item,
  DateTime day,
) async {
  if (GoalStreak.keyOf(item.date) == GoalStreak.keyOf(day)) return;
  HapticFeedback.mediumImpact();
  final cubit = context.read<ReminderCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final previous = await cubit.moveTo(item.reminder, day);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          item.reminder.repeat == ReminderRepeat.once
              ? 'اتنقلت "${item.reminder.title}" لـ ${ReminderText.date(day)}'
              : 'اتأجلت "${item.reminder.title}" المرة دي لـ ${ReminderText.date(day)}',
        ),
        persist: false,
        action: SnackBarAction(
          label: 'تراجع',
          onPressed: () => cubit.restore(previous),
        ),
      ),
    );
}

/// Saturday that starts [d]'s week.
DateTime _weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday + 1) % 7);

/// "أهدافي" as a calendar, by month or by week: goals, my (non-daily)
/// reminders, bills and gameya payments on their days. Reminders can be
/// dragged (long press) to another day.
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
  bool _week = false;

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

  void _go(int delta) {
    if (_week) {
      final s = widget.selected;
      widget.onSelect(DateTime(s.year, s.month, s.day + 7 * delta));
      return;
    }
    _controller.animateToPage(
      _page + delta,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _setMode(bool week) {
    setState(() => _week = week);
    if (!week) {
      // Back to the month of the day picked in the week view.
      final s = widget.selected;
      final page = ((s.year - _base.year) * 12 + s.month - _base.month).clamp(
        0,
        _back + _ahead,
      );
      _page = page;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller.hasClients) _controller.jumpToPage(page);
      });
    }
  }

  /// Gameya months paid / received, from the transactions.
  List<GameyaStatus> _gameyas(List<TransactionModel> txs) {
    if (!locator.isRegistered<GameyaRepository>()) return const [];
    return [
      for (final g in locator<GameyaRepository>().getAll())
        (
          gameya: g,
          paid: txs
              .where(
                (t) =>
                    t.gameyaId == g.id &&
                    t.type == TransactionType.gameyaPayment,
              )
              .length,
          received: txs.any(
            (t) => t.gameyaId == g.id && t.type == TransactionType.gameyaIncome,
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalCubit>();
    final reminders = context.watch<ReminderCubit>().state;
    final txState = context.watch<TransactionsBloc>().state;
    final txs = txState is TransactionsLoaded
        ? txState.transactions
        : const <TransactionModel>[];
    final today = goals.today;
    final month = _month(_page);
    final weekStart = _weekStart(widget.selected);
    final weekEnd = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 6,
    );

    // The shown month and its neighbours (seen while swiping), the week,
    // and the selected day.
    var from = DateTime(month.year, month.month - 1);
    var to = DateTime(month.year, month.month + 2, 0);
    if (weekStart.isBefore(from)) from = weekStart;
    if (weekEnd.isAfter(to)) to = weekEnd;
    final agenda = GoalAgenda.build(
      goals: [
        for (final g in goals.state)
          if (!g.archived) (g, goals.progressOf(g)),
      ],
      reminders: reminders,
      gameyas: _gameyas(txs),
      from: from,
      to: to,
    );
    AgendaDay dayOf(DateTime d) =>
        agenda[GoalStreak.keyOf(d)] ?? AgendaDay.empty;

    // Money of the shown month / week.
    var paid = 0, due = 0;
    final (rangeFrom, rangeTo) = _week
        ? (weekStart, weekEnd)
        : (month, DateTime(month.year, month.month + 1, 0));
    for (
      var d = rangeFrom;
      !d.isAfter(rangeTo);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final t = dayOf(d).toPay;
      paid += t.paid;
      due += t.due;
    }

    final title = _week
        ? '${DateFormat('d MMM', 'ar_EG').format(weekStart)} – '
              '${DateFormat('d MMM', 'ar_EG').format(weekEnd)}'
        : DateFormat('MMMM yyyy', 'ar_EG').format(month);
    final canBack = _week ? !weekStart.isBefore(_base) : _page > 0;
    final canNext = _week
        ? weekEnd.isBefore(DateTime(_base.year, _base.month + _back + _ahead))
        : _page < _back + _ahead;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(value: false, label: Text('شهر')),
                    ButtonSegment(value: true, label: Text('أسبوع')),
                  ],
                  selected: {_week},
                  onSelectionChanged: (s) => _setMode(s.first),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: _week ? 'الأسبوع اللي قبله' : 'الشهر اللي قبله',
                    onPressed: canBack ? () => _go(-1) : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyles.font16BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _week ? 'الأسبوع اللي بعده' : 'الشهر اللي بعده',
                    onPressed: canNext ? () => _go(1) : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                ],
              ),
              if (_week)
                for (var i = 0; i < 7; i++)
                  _WeekDay(
                    date: DateTime(
                      weekStart.year,
                      weekStart.month,
                      weekStart.day + i,
                    ),
                    day: dayOf(
                      DateTime(
                        weekStart.year,
                        weekStart.month,
                        weekStart.day + i,
                      ),
                    ),
                    today: today,
                  )
              else ...[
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
            ],
          ),
        ),
        if (paid + due > 0) ...[
          const SizedBox(height: 12),
          _MoneyTotal(week: _week, paid: paid, due: due),
        ],
        if (!_week) ...[
          const SizedBox(height: 16),
          _DayAgenda(
            day: widget.selected,
            today: today,
            agenda: dayOf(widget.selected),
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            'دوس مطوّل على أي تذكير واسحبه ليوم تاني',
            textAlign: TextAlign.center,
            style: TextStyles.font12BlackLight.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// "فلوس الشهر ده": what's left to pay and what's paid.
class _MoneyTotal extends StatelessWidget {
  final bool week;
  final int paid;
  final int due;

  const _MoneyTotal({
    required this.week,
    required this.paid,
    required this.due,
  });

  @override
  Widget build(BuildContext context) {
    final total = paid + due;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(Icons.payments_rounded, appColors.warning, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  week ? 'فلوس الأسبوع ده' : 'فلوس الشهر ده',
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  due > 0
                      ? 'فاضل ${MoneyFormat.decimal(due / 100)} ج.م'
                      : 'اتدفع كله ✅',
                  style: TextStyles.font16BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : paid / total,
                    minHeight: 6,
                    color: appColors.success,
                    backgroundColor: appColors.border,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'اتدفع ${MoneyFormat.decimal(paid / 100)} من '
                  '${MoneyFormat.decimal(total / 100)} ج.م (فواتير وجمعيات)',
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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

/// Green: every goal done; red: a past day with a missed goal; grey: open.
Color? _goalsDot(AgendaDay day) {
  if (day.goals.isEmpty) return null;
  if (day.goals.every((g) => g.done)) {
    return GoalUi.dayColor(GoalDayState.done);
  }
  if (day.goals.any((g) => g.state == GoalDayState.missed)) {
    return GoalUi.dayColor(GoalDayState.missed);
  }
  return appColors.textSecondary.withValues(alpha: 0.5);
}

/// Reminder kind color (green once all done).
Color? _remindersDot(AgendaDay day) {
  if (day.reminders.isEmpty) return null;
  final pending = day.reminders.where((r) => !r.done);
  return pending.isEmpty
      ? GoalUi.dayColor(GoalDayState.done)
      : pending.first.reminder.kind.color;
}

/// Gameya payment / receiving dot.
Color? _moneyDot(AgendaDay day) {
  if (day.money.isEmpty) return null;
  return day.money.every((m) => m.done)
      ? GoalUi.dayColor(GoalDayState.done)
      : appColors.orange;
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

  @override
  Widget build(BuildContext context) {
    final dots = [_goalsDot(day), _remindersDot(day), _moneyDot(day)];
    final parts = [
      if (day.goals.isNotEmpty)
        '${day.goals.where((g) => g.done).length} من ${day.goals.length} أهداف',
      if (day.reminders.isNotEmpty) '${day.reminders.length} تذكير',
      if (day.money.isNotEmpty) 'جمعية',
    ];
    return DragTarget<AgendaReminder>(
      onAcceptWithDetails: (d) {
        _moveReminder(context, d.data, date);
        onTap(date);
      },
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        final fg = selected
            ? Colors.white
            : isPast
            ? appColors.textSecondary
            : appColors.textPrimary;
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
                  color: selected
                      ? appColors.primary
                      : hovering
                      ? appColors.primary.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (isToday && !selected) || hovering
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
                      child: _Dots(colors: dots, white: selected),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Dots extends StatelessWidget {
  final List<Color?> colors;
  final bool white;
  const _Dots({required this.colors, this.white = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final c in colors)
          if (c != null)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: white ? Colors.white : c,
                shape: BoxShape.circle,
              ),
            ),
      ],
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
        item(appColors.orange, 'جمعية'),
      ],
    );
  }
}

/// One day of the week view: its items, a drop target, and "+".
class _WeekDay extends StatelessWidget {
  final DateTime date;
  final AgendaDay day;
  final DateTime today;

  const _WeekDay({required this.date, required this.day, required this.today});

  @override
  Widget build(BuildContext context) {
    final key = GoalStreak.keyOf(date);
    final todayKey = GoalStreak.keyOf(today);
    final isToday = key == todayKey;
    final canCheck = key.compareTo(todayKey) <= 0;
    return DragTarget<AgendaReminder>(
      onAcceptWithDetails: (d) => _moveReminder(context, d.data, date),
      builder: (context, candidates, _) => Container(
        margin: const EdgeInsets.fromLTRB(6, 4, 6, 4),
        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        decoration: BoxDecoration(
          color: candidates.isNotEmpty
              ? appColors.primary.withValues(alpha: 0.12)
              : isToday
              ? appColors.primaryLight
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: candidates.isNotEmpty ? appColors.primary : appColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  isToday
                      ? 'النهارده'
                      : DateFormat('EEEE', 'ar_EG').format(date),
                  style: TextStyles.font14BlackBold.copyWith(
                    color: isToday ? appColors.primary : appColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  DateFormat('d MMM', 'ar_EG').format(date),
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'ضيف حاجة',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showOneTimeForm(context, date),
                  icon: Icon(
                    Icons.add_circle_outline_rounded,
                    color: appColors.primary,
                    size: 22,
                  ),
                ),
              ],
            ),
            if (day.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'فاضي',
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ),
              ),
            for (final g in day.goals)
              _GoalRow(item: g, day: date, canCheck: canCheck, compact: true),
            for (final r in day.reminders) _ReminderRow(item: r, compact: true),
            for (final m in day.money) _MoneyRow(item: m, compact: true),
          ],
        ),
      ),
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
              'مفيش حاجة في اليوم ده.\nضيف حاجة مرة واحدة، بتنبيه أو من غيره.',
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
        for (final m in agenda.money) _MoneyRow(item: m),
      ],
    );
  }
}

/// Shared look of the rows: a card, or a flat line inside the week view.
class _Row extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final bool struck;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool compact;

  const _Row({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.subtitleColor,
    this.struck = false,
    this.trailing,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        leading,
        SizedBox(width: compact ? 8 : 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.textPrimary,
                  decoration: struck ? TextDecoration.lineThrough : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.font12BlackLight.copyWith(
                  color: subtitleColor,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
    if (compact) {
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: content,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: content,
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  final AgendaGoal item;
  final DateTime day;
  final bool canCheck;
  final bool compact;

  const _GoalRow({
    required this.item,
    required this.day,
    required this.canCheck,
    this.compact = false,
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
    return _Row(
      compact: compact,
      leading: Text(g.emoji, style: TextStyle(fontSize: compact ? 20 : 24)),
      title: g.title,
      subtitle: status,
      subtitleColor: color,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => GoalDetailsScreen(goalId: g.id)),
      ),
      trailing: checkable
          ? IconButton(
              tooltip: item.done ? 'شيل العلامة' : 'عملتها',
              onPressed: () => toggleGoalDay(context, g, day),
              icon: Icon(
                item.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: item.done ? appColors.success : appColors.textSecondary,
                size: 28,
              ),
            )
          : null,
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final AgendaReminder item;
  final bool compact;
  const _ReminderRow({required this.item, this.compact = false});

  /// The next pending occurrence: the one "done" and dragging act on.
  bool get _current =>
      !item.done &&
      item.reminder.isActive &&
      GoalStreak.keyOf(item.date) ==
          GoalStreak.keyOf(
            ReminderSchedule.dateOnly(item.reminder.effectiveDate),
          );

  @override
  Widget build(BuildContext context) {
    final r = item.reminder;
    final meta = [
      if (r.amount != null) '${MoneyFormat.decimal(r.amount! / 100)} ج.م',
      if (r.repeat != ReminderRepeat.once) r.repeat.label,
      r.notify ? ReminderText.time(r.notifyMinutes) : 'من غير تنبيه',
      if (item.done) '${r.kind.doneLabel} ✅',
    ];
    final row = _Row(
      compact: compact,
      leading: IconBadge(r.kind.icon, r.kind.color, size: compact ? 30 : 38),
      title: r.title,
      subtitle: meta.join(' • '),
      subtitleColor: item.done ? appColors.success : appColors.textSecondary,
      struck: item.done,
      onTap: () => showReminderDetails(context, r),
      trailing: item.done
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Icon(
                Icons.check_circle_rounded,
                color: appColors.success,
                size: 26,
              ),
            )
          : _current
          ? IconButton(
              tooltip: r.kind.doneLabel,
              onPressed: () => markReminderDone(context, r),
              icon: Icon(
                Icons.radio_button_unchecked_rounded,
                color: appColors.textSecondary,
                size: 28,
              ),
            )
          : null,
    );
    if (!_current) return row;
    return LongPressDraggable<AgendaReminder>(
      data: item,
      onDragStarted: HapticFeedback.selectionClick,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: appColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(blurRadius: 12, color: Color(0x33000000)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(r.kind.icon, color: r.kind.color, size: 20),
              const SizedBox(width: 8),
              Text(
                r.title,
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: row),
      child: row,
    );
  }
}

class _MoneyRow extends StatelessWidget {
  final AgendaMoney item;
  final bool compact;
  const _MoneyRow({required this.item, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final g = item.gameya;
    final status = item.income
        ? (item.done ? 'قبضتها ✅' : 'دورك تقبض')
        : (item.done ? 'اتدفع ✅' : 'قسط الشهر');
    return _Row(
      compact: compact,
      leading: IconBadge(
        item.income ? Icons.savings_rounded : Icons.event_repeat_rounded,
        item.income ? appColors.success : appColors.orange,
        size: compact ? 30 : 38,
      ),
      title: 'جمعية ${g.name}',
      subtitle:
          '${MoneyFormat.decimal(item.amount / 100)} ج.م • '
          'شهر ${item.month} من ${g.durationMonths} • $status',
      subtitleColor: item.done ? appColors.success : appColors.textSecondary,
      struck: item.done,
      onTap: () => AppNavigator.gameya(context),
    );
  }
}
