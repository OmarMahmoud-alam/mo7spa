import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/data/repositories/pool_repository.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';
import 'package:mo7spa/features/goals/data/goal_streak.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/goals/presentation/widgets/goal_ui.dart';

/// Add (when [goal] is null) or edit a goal.
Future<void> showGoalForm(BuildContext context, {GoalModel? goal}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BlocProvider.value(
      value: context.read<GoalCubit>(),
      child: GoalForm(goal: goal),
    ),
  );
}

class GoalForm extends StatefulWidget {
  final GoalModel? goal;
  const GoalForm({super.key, this.goal});

  @override
  State<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<GoalForm> {
  final _title = TextEditingController();
  final _why = TextEditingController();
  late String _emoji;
  late GoalScheduleKind _kind;
  late Set<int> _weekdays;
  late int _times;
  int? _reminder;
  late bool _grace;
  String? _end;
  bool _saving = false;
  late GoalMoneyKind _money;
  late GoalPeriod _period;
  String? _categoryId;
  String? _poolId;
  final _amount = TextEditingController();
  List<CategoryModel> _categories = const [];
  List<PoolModel> _pools = const [];

  bool get _isEdit => widget.goal != null;

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    _title.text = g?.title ?? '';
    _why.text = g?.why ?? '';
    _emoji = g?.emoji ?? GoalUi.emojis.first;
    _kind = g?.kind ?? GoalScheduleKind.daily;
    _weekdays = {...?g?.weekdays};
    _times = g?.timesPerWeek ?? 3;
    _reminder = g?.reminderMinutes;
    _grace = g?.grace ?? true;
    _end = g?.endDate;
    _money = g?.money ?? GoalMoneyKind.none;
    _period = g?.period ?? GoalPeriod.week;
    _categoryId = g?.categoryId;
    _poolId = g?.poolId;
    if (g != null && g.amountCents > 0) {
      _amount.text = (g.amountCents / 100).toString().replaceFirst(
        RegExp(r'\.0$'),
        '',
      );
    }
    try {
      _categories = locator<CategoryRepository>()
          .getAll()
          .where((c) => c.isActive || c.id == _categoryId)
          .toList();
      _pools = locator<PoolRepository>()
          .getAll()
          .where((p) => !p.isFinished || p.id == _poolId)
          .toList();
    } catch (_) {
      // Repositories not available (e.g. in widget tests).
    }
  }

  bool get _periodMoney =>
      _money == GoalMoneyKind.spendLimit || _money == GoalMoneyKind.saveAmount;

  int get _cents {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    var t = _amount.text.trim().replaceAll(',', '').replaceAll('٫', '.');
    for (var i = 0; i < 10; i++) {
      t = t.replaceAll(arabic[i], '$i');
    }
    final v = double.tryParse(t);
    return v == null || v <= 0 ? 0 : (v * 100).round();
  }

  String? _categoryName() {
    for (final c in _categories) {
      if (c.id == _categoryId) return c.name;
    }
    return null;
  }

  String? _poolName() {
    for (final p in _pools) {
      if (p.id == _poolId) return p.name;
    }
    return null;
  }

  @override
  void dispose() {
    _title.dispose();
    _why.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickTime() async {
    final m = _reminder ?? 9 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    );
    if (picked != null) {
      setState(() => _reminder = picked.hour * 60 + picked.minute);
    }
  }

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _pickEnd() async {
    final start = _end == null ? null : GoalStreak.parseKey(_end!);
    final picked = await showDatePicker(
      context: context,
      initialDate: start != null && !start.isBefore(_today) ? start : _today,
      firstDate: _today,
      lastDate: DateTime(_today.year + 5),
      helpText: 'لحد امتى؟',
    );
    if (picked != null) setState(() => _end = GoalStreak.keyOf(picked));
  }

  void _endInDays(int n) {
    final t = _today;
    setState(
      () => _end = GoalStreak.keyOf(DateTime(t.year, t.month, t.day + n - 1)),
    );
  }

  Future<void> _save() async {
    final auto = _money != GoalMoneyKind.none;
    final needsCategory =
        _money == GoalMoneyKind.avoidSpending ||
        _money == GoalMoneyKind.spendLimit;
    if (needsCategory && _categoryId == null) {
      _snack('اختار التصنيف');
      return;
    }
    if (_periodMoney && _cents <= 0) {
      _snack('اكتب المبلغ');
      return;
    }
    final catName = needsCategory ? _categoryName() : null;
    final poolName = _money == GoalMoneyKind.saveAmount && _poolId != null
        ? _poolName()
        : null;
    var title = _title.text.trim();
    if (title.isEmpty && auto) {
      title = GoalText.moneyTitle(
        GoalModel(
          id: '',
          title: '',
          createdAt: DateTime.now(),
          money: _money,
          categoryName: catName,
          amountCents: _cents,
          period: _period,
          poolName: poolName,
        ),
      );
    }
    if (title.isEmpty) {
      _snack('اكتب اسم الهدف');
      return;
    }
    if (!_periodMoney &&
        _kind == GoalScheduleKind.weekdays &&
        _weekdays.isEmpty) {
      _snack('اختار يوم واحد على الأقل');
      return;
    }
    setState(() => _saving = true);
    final cubit = context.read<GoalCubit>();
    final days = _weekdays.toList()..sort();
    final kind = _periodMoney ? GoalScheduleKind.daily : _kind;
    final existing = widget.goal;
    if (existing == null) {
      await cubit.add(
        title: title,
        emoji: _emoji,
        why: _why.text,
        kind: kind,
        weekdays: kind == GoalScheduleKind.weekdays ? days : const [],
        timesPerWeek: _times,
        reminderMinutes: _reminder,
        grace: _grace,
        endDate: _end,
        money: _money,
        categoryId: needsCategory ? _categoryId : null,
        categoryName: catName,
        amountCents: _periodMoney ? _cents : 0,
        period: _period,
        poolId: _money == GoalMoneyKind.saveAmount ? _poolId : null,
        poolName: poolName,
      );
    } else {
      final why = _why.text.trim();
      await cubit.update(
        existing.copyWith(
          title: title,
          emoji: _emoji,
          why: why,
          clearWhy: why.isEmpty,
          kind: kind,
          weekdays: kind == GoalScheduleKind.weekdays ? days : const [],
          timesPerWeek: _times,
          reminderMinutes: _reminder,
          clearReminder: _reminder == null,
          grace: _grace,
          endDate: _end,
          clearEndDate: _end == null,
          finishCelebrated: _end != existing.endDate
              ? false
              : existing.finishCelebrated,
          money: _money,
          categoryId: needsCategory ? _categoryId : null,
          categoryName: catName,
          clearCategory: !needsCategory,
          amountCents: _periodMoney ? _cents : 0,
          period: _period,
          poolId: _money == GoalMoneyKind.saveAmount ? _poolId : null,
          poolName: poolName,
          clearPool: _money != GoalMoneyKind.saveAmount || _poolId == null,
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final endDate = _end == null ? null : GoalStreak.parseKey(_end!);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            SheetHeader(_isEdit ? 'تعديل الهدف' : 'هدف جديد'),
            const SizedBox(height: 16),
            const _Label('إيه العادة؟'),
            TextField(
              controller: _title,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'مثلاً: أمشي ٣٠ دقيقة',
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in GoalUi.emojis)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(e, style: const TextStyle(fontSize: 20)),
                    selected: _emoji == e,
                    onSelected: (_) => setState(() => _emoji = e),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: ValueKey(_isEdit),
                initiallyExpanded: _isEdit,
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                title: Text(
                  'خيارات إضافية',
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
                subtitle: const Text('كل يوم • من غير نهاية • من غير تنبيه'),
                children: [
                  const SizedBox(height: 18),
                  const _Label('ليه عايزها؟ (اختياري)'),
                  TextField(
                    controller: _why,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'جملة تفتكرها في الأيام الصعبة…',
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _Label('مربوط بالفلوس؟'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (m, label) in const [
                        (GoalMoneyKind.none, 'عادي'),
                        (GoalMoneyKind.avoidSpending, 'ماصرفش على…'),
                        (GoalMoneyKind.spendLimit, 'أصرف أقل من…'),
                        (GoalMoneyKind.saveAmount, 'أحوش…'),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _money == m,
                          onSelected: (_) => setState(() => _money = m),
                        ),
                    ],
                  ),
                  if (_money != GoalMoneyKind.none) ...[
                    const SizedBox(height: 6),
                    Text(
                      _money == GoalMoneyKind.avoidSpending
                          ? 'اليوم بيتحسب تمام لوحده لو مفيش مصروف على التصنيف'
                          : _money == GoalMoneyKind.spendLimit
                          ? 'الفترة بتتحسب تمام لو صرفك على التصنيف ما عداش الحد'
                          : 'الفترة بتتحسب تمام لو حوّشت المبلغ',
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                  if (_money == GoalMoneyKind.avoidSpending ||
                      _money == GoalMoneyKind.spendLimit) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _categories.any((c) => c.id == _categoryId)
                          ? _categoryId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        hintText: 'اختار التصنيف',
                      ),
                      items: [
                        for (final c in _categories)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                  ],
                  if (_periodMoney) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: _money == GoalMoneyKind.spendLimit
                            ? 'الحد الأقصى (ج.م)'
                            : 'المبلغ اللي هتحوشه (ج.م)',
                        suffixText: 'ج.م',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<GoalPeriod>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: GoalPeriod.week,
                          label: Text('كل أسبوع'),
                        ),
                        ButtonSegment(
                          value: GoalPeriod.month,
                          label: Text('كل شهر'),
                        ),
                      ],
                      selected: {_period},
                      onSelectionChanged: (s) =>
                          setState(() => _period = s.first),
                    ),
                  ],
                  if (_money == GoalMoneyKind.saveAmount) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: _pools.any((p) => p.id == _poolId)
                          ? _poolId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('الصافي (دخل − مصروف)'),
                        ),
                        for (final p in _pools)
                          DropdownMenuItem<String?>(
                            value: p.id,
                            child: Text('إيداع في ${p.name}'),
                          ),
                      ],
                      onChanged: (v) => setState(() => _poolId = v),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (!_periodMoney) ...[
                    const _Label('بتعملها امتى؟'),
                    SegmentedButton<GoalScheduleKind>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: GoalScheduleKind.daily,
                          label: Text('كل يوم'),
                        ),
                        ButtonSegment(
                          value: GoalScheduleKind.weekdays,
                          label: Text('أيام معينة'),
                        ),
                        ButtonSegment(
                          value: GoalScheduleKind.timesPerWeek,
                          label: Text('مرات في الأسبوع'),
                        ),
                      ],
                      selected: {_kind},
                      onSelectionChanged: (s) =>
                          setState(() => _kind = s.first),
                    ),
                    if (_kind == GoalScheduleKind.weekdays) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (d, name) in GoalUi.weekdaysSatFirst)
                            FilterChip(
                              label: Text(name),
                              selected: _weekdays.contains(d),
                              onSelected: (v) => setState(
                                () =>
                                    v ? _weekdays.add(d) : _weekdays.remove(d),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (_kind == GoalScheduleKind.timesPerWeek) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'كام مرة في الأسبوع (على أي أيام)؟',
                              style: TextStyles.font14BlackMedium.copyWith(
                                color: appColors.textPrimary,
                              ),
                            ),
                          ),
                          IconButton.outlined(
                            tooltip: 'أقل',
                            onPressed: _times > 1
                                ? () => setState(() => _times--)
                                : null,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          SizedBox(
                            width: 36,
                            child: Text(
                              '$_times',
                              textAlign: TextAlign.center,
                              style: TextStyles.font18BlackBold.copyWith(
                                color: appColors.textPrimary,
                              ),
                            ),
                          ),
                          IconButton.outlined(
                            tooltip: 'أكتر',
                            onPressed: _times < 6
                                ? () => setState(() => _times++)
                                : null,
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                    ],
                  ],
                  const SizedBox(height: 18),
                  const _Label('تنبيه (اختياري)'),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.schedule_rounded),
                          label: Text(
                            _reminder == null
                                ? 'من غير تنبيه'
                                : 'كل يوم ${GoalUi.time(_reminder!)}',
                          ),
                        ),
                      ),
                      if (_reminder != null)
                        IconButton(
                          tooltip: 'شيل التنبيه',
                          onPressed: () => setState(() => _reminder = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                  if (!_periodMoney &&
                      _kind != GoalScheduleKind.timesPerWeek) ...[
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _grace,
                      onChanged: (v) => setState(() => _grace = v),
                      title: const Text('يوم سماح'),
                      subtitle: const Text(
                        'لو فاتك يوم واحد في الأسبوع، السلسلة ماتقطعش',
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const _Label('لحد امتى؟ (اختياري)'),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickEnd,
                          icon: const Icon(Icons.event_rounded),
                          label: Text(
                            endDate == null
                                ? 'مفتوح من غير نهاية'
                                : DateFormat(
                                    'd MMMM yyyy',
                                    'ar_EG',
                                  ).format(endDate),
                          ),
                        ),
                      ),
                      if (_end != null)
                        IconButton(
                          tooltip: 'شيل النهاية',
                          onPressed: () => setState(() => _end = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('أسبوعين'),
                        onPressed: () => _endInDays(14),
                      ),
                      ActionChip(
                        label: const Text('شهر'),
                        onPressed: () => _endInDays(30),
                      ),
                      ActionChip(
                        label: const Text('40 يوم'),
                        onPressed: () => _endInDays(40),
                      ),
                      ActionChip(
                        label: const Text('3 شهور'),
                        onPressed: () => _endInDays(90),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_isEdit ? 'حفظ' : 'إضافة الهدف'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyles.font14BlackBold.copyWith(
          color: appColors.textSecondary,
        ),
      ),
    );
  }
}
