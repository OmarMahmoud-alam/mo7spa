import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/services/voice_transaction_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_picker_field.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:mo7spa/features/reminders/data/reminder_voice_parser.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/reminder_ui.dart';

/// Add (when [reminder] is null) or edit a reminder.
Future<void> showReminderForm(
  BuildContext context, {
  ReminderModel? reminder,
  String? personId,
  ReminderKind? kind,
  DateTime? date,
  ReminderRepeat? repeat,
  bool listen = false,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: context.read<ReminderCubit>()),
        BlocProvider.value(value: context.read<PeopleCubit>()),
      ],
      child: _ReminderForm(
        reminder: reminder,
        initialPersonId: personId,
        initialKind: kind,
        initialDate: date,
        initialRepeat: repeat,
        listenOnOpen: listen,
      ),
    ),
  );
}

class _ReminderForm extends StatefulWidget {
  final ReminderModel? reminder;
  final String? initialPersonId;
  final ReminderKind? initialKind;
  final DateTime? initialDate;
  final ReminderRepeat? initialRepeat;

  /// Starts the microphone as soon as the sheet opens.
  final bool listenOnOpen;

  const _ReminderForm({
    this.reminder,
    this.initialPersonId,
    this.initialKind,
    this.initialDate,
    this.initialRepeat,
    this.listenOnOpen = false,
  });

  @override
  State<_ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends State<_ReminderForm> {
  late ReminderKind _kind;
  late ReminderRepeat _repeat;
  late DateTime _date;
  late int _minutes;
  String? _personId;
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;
  bool _notify = true;
  final _voice = VoiceTransactionService();
  VoiceInputStatus _voiceStatus = VoiceInputStatus.idle;
  String _heard = '';
  String? _voiceError;

  bool get _isEdit => widget.reminder != null;

  @override
  void initState() {
    super.initState();
    final r = widget.reminder;
    _kind = r?.kind ?? widget.initialKind ?? ReminderKind.bill;
    _repeat = r?.repeat ?? widget.initialRepeat ?? ReminderRepeat.monthly;
    _date =
        r?.dueDate ??
        ReminderSchedule.dateOnly(widget.initialDate ?? DateTime.now());
    _minutes = r?.notifyMinutes ?? 9 * 60;
    _personId = r?.personId ?? widget.initialPersonId;
    _title.text = r?.title ?? '';
    _amount.text = r?.amount == null ? '' : (r!.amount! / 100).toString();
    _notes.text = r?.notes ?? '';
    _notify = r?.notify ?? true;
    if (widget.listenOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toggleVoice());
    }
  }

  Future<void> _toggleVoice() async {
    if (_voiceStatus == VoiceInputStatus.listening) {
      await _voice.stopListening();
      return;
    }
    setState(() {
      _heard = '';
      _voiceError = null;
    });
    await _voice.startListening(
      onResult: (text, isFinal) {
        if (!mounted) return;
        setState(() => _heard = text);
        if (isFinal && text.trim().isNotEmpty) _applyVoice(text);
      },
      onStatusChange: (s) {
        if (!mounted) return;
        // Shown in the bar: a snackbar would sit behind this sheet.
        setState(() {
          _voiceStatus = s;
          if (s == VoiceInputStatus.error) _voiceError = _voice.errorText;
        });
      },
    );
  }

  void _applyVoice(String text) {
    final v = ReminderVoiceParser.parse(text, DateTime.now());
    setState(() {
      if (v.kind != null && v.kind != ReminderKind.birthday) _kind = v.kind!;
      if (v.title != null) _title.text = v.title!;
      if (v.date != null) _date = v.date!;
      if (v.minutes != null) _minutes = v.minutes!;
      if (v.repeat != null && _kind != ReminderKind.birthday) {
        _repeat = v.repeat!;
      }
      if (v.amount != null && _kind == ReminderKind.bill) {
        _amount.text = (v.amount! / 100).toStringAsFixed(0);
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _notes.dispose();
    _voice.dispose();
    super.dispose();
  }

  /// Birthday picked with any year → its next upcoming date.
  DateTime _nextBirthday(DateTime birth) {
    final today = ReminderSchedule.dateOnly(DateTime.now());
    var d = DateTime(today.year, birth.month, birth.day);
    if (d.month != birth.month) d = DateTime(today.year, birth.month + 1, 0);
    if (d.isBefore(today)) {
      d =
          ReminderSchedule.nextOccurrence(
            d,
            ReminderRepeat.yearly,
            anchorDay: birth.day,
          ) ??
          d;
    }
    return d;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final birthday = _kind == ReminderKind.birthday;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: birthday ? DateTime(1920) : DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: birthday ? 'تاريخ الميلاد' : 'الميعاد',
    );
    if (picked == null) return;
    setState(() => _date = birthday ? _nextBirthday(picked) : picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _minutes ~/ 60, minute: _minutes % 60),
    );
    if (picked != null) {
      setState(() => _minutes = picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _pickOtherPerson() async {
    final result = await showPersonPicker(context, _personId);
    if (result != null) setState(() => _personId = result.person?.id);
  }

  int? get _amountPiasters {
    final v = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    return v == null || v <= 0 ? null : (v * 100).round();
  }

  Future<void> _save() async {
    var title = _title.text.trim();
    if (title.isEmpty && _kind == ReminderKind.birthday) {
      final name = context.read<PeopleCubit>().byId(_personId)?.name;
      title = name == null ? 'عيد ميلادي' : 'عيد ميلاد $name';
    }
    if (title.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('اكتب اسم التذكير')));
      return;
    }
    setState(() => _saving = true);
    final cubit = context.read<ReminderCubit>();
    final repeat = _kind == ReminderKind.birthday
        ? ReminderRepeat.yearly
        : _repeat;
    final amount = _kind == ReminderKind.bill ? _amountPiasters : null;
    final existing = widget.reminder;
    if (existing == null) {
      await cubit.add(
        title: title,
        kind: _kind,
        repeat: repeat,
        dueDate: _date,
        notifyMinutes: _minutes,
        personId: _personId,
        amount: amount,
        notes: _notes.text,
        notify: _notify,
      );
    } else {
      await cubit.update(
        existing.copyWith(
          title: title,
          kind: _kind,
          repeat: repeat,
          dueDate: ReminderSchedule.dateOnly(_date),
          notifyMinutes: _minutes,
          personId: _personId,
          clearPersonId: _personId == null,
          amount: amount,
          clearAmount: amount == null,
          notes: _notes.text.trim(),
          isActive: true,
          notify: _notify,
          clearSnooze: !ReminderSchedule.dateOnly(
            _date,
          ).isAtSameMomentAs(existing.dueDate),
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final people = context.watch<PeopleCubit>().state;
    final selectedPerson = people.where((p) => p.id == _personId).firstOrNull;
    // Keep the chosen person visible even if not in the quick list.
    final quick = <PersonModel>[
      ...people.take(6),
      if (selectedPerson != null && !people.take(6).contains(selectedPerson))
        selectedPerson,
    ];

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
            SheetHeader(_isEdit ? 'تعديل التذكير' : 'تذكير جديد'),
            const SizedBox(height: 12),
            _VoiceBar(
              listening: _voiceStatus == VoiceInputStatus.listening,
              heard: _heard,
              error: _voiceError,
              onTap: _toggleVoice,
            ),
            const SizedBox(height: 16),
            SegmentedButton<ReminderKind>(
              showSelectedIcon: false,
              segments: [
                for (final k in ReminderKind.values)
                  ButtonSegment(
                    value: k,
                    icon: Icon(k.icon, size: 18),
                    label: Text(k.label),
                  ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.first;
                if (_kind == ReminderKind.birthday) {
                  _repeat = ReminderRepeat.yearly;
                } else if (_repeat == ReminderRepeat.yearly) {
                  _repeat = ReminderRepeat.monthly;
                }
              }),
            ),
            const SizedBox(height: 18),
            _Label('لمين؟'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('أنا'),
                  avatar: const Icon(Icons.person_rounded, size: 18),
                  selected: _personId == null,
                  onSelected: (_) => setState(() => _personId = null),
                ),
                for (final p in quick)
                  ChoiceChip(
                    label: Text(p.name),
                    selected: _personId == p.id,
                    onSelected: (_) => setState(() => _personId = p.id),
                  ),
                ActionChip(
                  avatar: Icon(
                    Icons.person_add_alt_1_rounded,
                    size: 18,
                    color: appColors.primary,
                  ),
                  label: Text(people.isEmpty ? 'أضف شخص' : 'شخص تاني'),
                  onPressed: _pickOtherPerson,
                ),
              ],
            ),
            const SizedBox(height: 18),
            _Label(_kind == ReminderKind.birthday ? 'الاسم (اختياري)' : 'إيه؟'),
            TextField(
              controller: _title,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: _kind == ReminderKind.birthday
                    ? 'عيد ميلاد …'
                    : 'مثلاً: ${_kind.titleSuggestions.first}',
              ),
            ),
            if (_kind != ReminderKind.birthday) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in _kind.titleSuggestions)
                    ActionChip(
                      label: Text(s),
                      onPressed: () => setState(() => _title.text = s),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _PickerTile(
                    icon: Icons.event_rounded,
                    label: _kind == ReminderKind.birthday
                        ? 'عيد الميلاد الجاي'
                        : 'الميعاد الجاي',
                    value: ReminderText.dateWithYear(_date),
                    onTap: _pickDate,
                  ),
                ),
                if (_notify) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.schedule_rounded,
                      label: 'وقت التنبيه',
                      value: ReminderText.time(_minutes),
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _notify,
              onChanged: (v) => setState(() => _notify = v),
              title: Text(
                'نبهني في الميعاد',
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
              subtitle: Text(
                _notify
                    ? 'هيجيلك إشعار في الوقت ده'
                    : 'مهمة من غير إشعار، بتظهر في التقويم بس',
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ),
            if (_kind != ReminderKind.birthday) ...[
              const SizedBox(height: 18),
              _Label('بيتكرر'),
              Wrap(
                spacing: 8,
                children: [
                  for (final rep in const [
                    ReminderRepeat.once,
                    ReminderRepeat.daily,
                    ReminderRepeat.weekly,
                    ReminderRepeat.monthly,
                    ReminderRepeat.yearly,
                  ])
                    ChoiceChip(
                      label: Text(rep.label),
                      selected: _repeat == rep,
                      onSelected: (_) => setState(() => _repeat = rep),
                    ),
                ],
              ),
            ],
            if (_kind == ReminderKind.bill) ...[
              const SizedBox(height: 18),
              _Label('المبلغ (اختياري) — لما تدفعها تقدر تسجلها مصروف'),
              TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  hintText: '0',
                  suffixText: 'ج.م',
                ),
              ),
            ],
            const SizedBox(height: 18),
            _Label('ملاحظات'),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'رقم العداد، الهدية، أي حاجة…',
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_isEdit ? 'حفظ' : 'إضافة التذكير'),
            ),
          ],
        ),
      ),
    );
  }
}

/// "قول اللي عايزه" microphone row; shows what was heard while listening.
class _VoiceBar extends StatelessWidget {
  final bool listening;
  final String heard;
  final String? error;
  final VoidCallback onTap;

  const _VoiceBar({
    required this.listening,
    required this.heard,
    required this.onTap,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final color = listening ? appColors.error : appColors.primary;
    return AppCard(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            listening ? Icons.stop_circle_rounded : Icons.mic_rounded,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              error ??
                  (heard.isNotEmpty
                      ? heard
                      : listening
                      ? 'سامعك…'
                      : 'قول اللي عايزه: "فكرني بكشف الدكتور الخميس الساعة 5"'),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.font12BlackLight.copyWith(
                color: error != null
                    ? appColors.error
                    : heard.isNotEmpty
                    ? appColors.textPrimary
                    : appColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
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

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 14,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: appColors.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: appColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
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
