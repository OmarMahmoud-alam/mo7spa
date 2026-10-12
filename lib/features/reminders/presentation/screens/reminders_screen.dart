import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_card.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_form_sheet.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_ui.dart';

/// Person filter: everyone, me (null person), or a specific person id.
sealed class _Who {
  const _Who();
}

class _Everyone extends _Who {
  const _Everyone();
}

class _Me extends _Who {
  const _Me();
}

class _Person extends _Who {
  final String id;
  const _Person(this.id);
}

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  ReminderKind? _kind;
  _Who _who = const _Everyone();
  bool _showDone = false;

  bool _matches(ReminderModel r) {
    if (_kind != null && r.kind != _kind) return false;
    return switch (_who) {
      _Everyone() => true,
      _Me() => r.personId == null,
      _Person(:final id) => r.personId == id,
    };
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<ReminderCubit>().state;
    final people = context.watch<PeopleCubit>().state;
    final now = DateTime.now();

    final withReminders = {for (final r in all) r.personId};
    final peopleChips = people.where((p) => withReminders.contains(p.id));

    final filtered = all.where(_matches).toList();
    final groups = <ReminderStatus, List<ReminderModel>>{};
    for (final r in filtered) {
      groups.putIfAbsent(ReminderSchedule.status(r, now), () => []).add(r);
    }

    const titles = {
      ReminderStatus.overdue: 'متأخر',
      ReminderStatus.today: 'النهارده',
      ReminderStatus.thisWeek: 'الأسبوع ده',
      ReminderStatus.later: 'بعدين',
    };

    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('التذكيرات'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_reminder',
        onPressed: () => showReminderForm(
          context,
          personId: switch (_who) {
            _Person(:final id) => id,
            _ => null,
          },
          kind: _kind,
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('تذكير جديد'),
      ),
      body: all.isEmpty
          ? _EmptyReminders()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip('الكل', _kind == null, () => _kind = null),
                      for (final k in ReminderKind.values)
                        _chip(
                          k.pluralLabel,
                          _kind == k,
                          () => _kind = k,
                          icon: k.icon,
                          color: k.color,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip(
                        'الكل',
                        _who is _Everyone,
                        () => _who = const _Everyone(),
                        icon: Icons.groups_2_outlined,
                      ),
                      _chip(
                        'أنا',
                        _who is _Me,
                        () => _who = const _Me(),
                        icon: Icons.person_rounded,
                      ),
                      for (final p in peopleChips)
                        _chip(
                          p.name,
                          _who is _Person && (_who as _Person).id == p.id,
                          () => _who = _Person(p.id),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: EmptyState(
                      icon: Icons.filter_alt_off_outlined,
                      title: 'مفيش تذكيرات هنا',
                      message: 'غيّر الفلتر أو ضيف تذكير جديد',
                    ),
                  ),
                for (final entry in titles.entries)
                  if (groups[entry.key]?.isNotEmpty ?? false) ...[
                    _GroupTitle(
                      entry.value,
                      groups[entry.key]!.length,
                      color: entry.key == ReminderStatus.overdue
                          ? appColors.error
                          : null,
                    ),
                    for (final r in groups[entry.key]!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ReminderCard(reminder: r),
                      ),
                    const SizedBox(height: 8),
                  ],
                if (groups[ReminderStatus.inactive]?.isNotEmpty ?? false) ...[
                  TextButton.icon(
                    onPressed: () => setState(() => _showDone = !_showDone),
                    icon: Icon(
                      _showDone
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                    ),
                    label: Text(
                      'خلصت (${groups[ReminderStatus.inactive]!.length})',
                    ),
                  ),
                  if (_showDone)
                    for (final r in groups[ReminderStatus.inactive]!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ReminderCard(reminder: r),
                      ),
                ],
              ],
            ),
    );
  }

  Widget _chip(
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        showCheckmark: false,
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: 16,
                color: selected
                    ? appColors.primary
                    : (color ?? appColors.textSecondary),
              ),
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(onTap),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  final String title;
  final int count;
  final Color? color;

  const _GroupTitle(this.title, this.count, {this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyles.font14BlackBold.copyWith(
              color: color ?? appColors.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: (color ?? appColors.textSecondary).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: TextStyles.font12BlackBold.copyWith(
                color: color ?? appColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyReminders extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget starter(ReminderKind kind, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        onTap: () => showReminderForm(context, kind: kind),
        child: Row(
          children: [
            IconBadge(kind.icon, kind.color, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ),
            Icon(Icons.add_rounded, color: appColors.primary),
          ],
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
      children: [
        const EmptyState(
          icon: Icons.notifications_none_rounded,
          title: 'مفيش تذكيرات لسه',
          message:
              'فواتير شهرية أو أسبوعية، أعياد ميلاد، أو أي حاجة\nليك أو لأبوك وأمك وأخواتك',
        ),
        starter(ReminderKind.bill, 'فاتورة بتتدفع كل شهر'),
        starter(ReminderKind.birthday, 'عيد ميلاد حد بتحبه'),
        starter(ReminderKind.general, 'تذكير عام (دوا، كشف، زيارة…)'),
      ],
    );
  }
}
