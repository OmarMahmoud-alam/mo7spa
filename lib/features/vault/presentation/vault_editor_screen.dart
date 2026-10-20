import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/password_strength.dart';
import 'package:mo7spa/features/vault/data/smart_fill_parser.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/data/vault_templates.dart';
import 'package:mo7spa/features/vault/platform/text_scanner.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/features/vault/presentation/vault_session.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_change.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';

class _Row {
  final label = TextEditingController();
  final value = TextEditingController();
  bool secret;
  final key = UniqueKey();

  _Row(VaultField f) : secret = f.secret {
    label.text = f.label;
    value.text = f.value;
  }

  void dispose() {
    label.clear();
    value.clear();
    label.dispose();
    value.dispose();
  }
}

enum _LockChoice { keep, change }

enum _FillSource { camera, gallery, clipboard }

/// Create or edit an entry. Pops with a [VaultSaved] when saved.
///
/// Saves with the open [VaultSession]: no password prompt.
class VaultEditorScreen extends StatefulWidget {
  final VaultEntryType type;
  final VaultListItem? item;
  final VaultEntryBody? body;
  final String? extraPassword;
  final List<String> owners;

  const VaultEditorScreen.create({
    super.key,
    required this.type,
    this.owners = const [],
  }) : item = null,
       body = null,
       extraPassword = null;

  VaultEditorScreen.edit({
    super.key,
    required VaultListItem this.item,
    required VaultEntryBody this.body,
    this.extraPassword,
    this.owners = const [],
  }) : type = item.header.type;

  @override
  State<VaultEditorScreen> createState() => _VaultEditorScreenState();
}

class _VaultEditorScreenState extends State<VaultEditorScreen> {
  final _vault = locator<VaultService>();
  final _title = TextEditingController();
  final _owner = TextEditingController();
  final _notes = TextEditingController();
  final _lockPw = TextEditingController();
  final _lockConfirm = TextEditingController();
  final List<_Row> _rows = [];
  late VaultEntryType _type = widget.type;
  bool _dirty = false;
  bool _saving = false;
  bool _locked = false;
  bool _lockOn = false;
  bool _scanning = false;
  bool _fromGallery = false;
  _LockChoice _choice = _LockChoice.keep;
  String? _error;

  bool get _isEdit => widget.item != null;
  bool get _hadLock => widget.item?.hasExtraLock ?? false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) {
      _rows.addAll(VaultTemplates.fieldsFor(_type).map(_Row.new));
    } else {
      _title.text = item.header.title;
      _owner.text = item.header.owner ?? '';
      _notes.text = widget.body?.notes ?? '';
      _rows.addAll((widget.body?.fields ?? const []).map(_Row.new));
      _lockOn = _hadLock;
    }
  }

  @override
  void dispose() {
    _clear();
    _title.dispose();
    _owner.dispose();
    _notes.dispose();
    _lockPw.dispose();
    _lockConfirm.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _clear() {
    for (final c in [_title, _owner, _notes, _lockPw, _lockConfirm]) {
      c.clear();
    }
    for (final r in _rows) {
      r.label.clear();
      r.value.clear();
    }
  }

  void _lock() {
    if (_locked) return;
    _locked = true;
    _clear();
    popOutOfVault(context);
  }

  void _touch() => _dirty = true;

  void _changeType(VaultEntryType t) {
    setState(() {
      _touch();
      final untouched = _rows.every((r) => r.value.text.isEmpty);
      _type = t;
      if (!_isEdit && untouched) {
        for (final r in _rows) {
          r.dispose();
        }
        _rows
          ..clear()
          ..addAll(VaultTemplates.fieldsFor(t).map(_Row.new));
      }
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Reads text from the camera / a gallery image / the clipboard and fills
  /// the form. Nothing here logs or keeps the text.
  Future<void> _smartFill(_FillSource source) async {
    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      SmartFill fill;
      if (source == _FillSource.clipboard) {
        var text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
        if (text.isNotEmpty) {
          await Clipboard.setData(const ClipboardData(text: ''));
        }
        fill = SmartFillParser.parse(text);
        text = '';
      } else {
        // The picker takes the app out of the foreground: don't lock.
        final picked = await VaultGuard.external(
          () => ImagePicker().pickImage(
            source: source == _FillSource.camera
                ? ImageSource.camera
                : ImageSource.gallery,
            requestFullMetadata: false,
          ),
        );
        if (picked == null) return;
        try {
          fill = SmartFill.empty;
          for (final code in await TextScanner.scanCodes(picked.path)) {
            fill = SmartFillParser.parseQr(code);
            if (!fill.isEmpty) break;
          }
          if (fill.isEmpty) {
            fill = SmartFillParser.parseLines(
              await TextScanner.recognize(picked.path),
            );
          }
        } finally {
          try {
            await File(picked.path).delete();
          } catch (_) {}
        }
        if (source == _FillSource.gallery) _fromGallery = true;
      }
      if (!mounted) return;
      _applyFill(fill);
    } catch (_) {
      _snack('مقدرتش أقرأ البيانات، حاول تاني');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  void _applyFill(SmartFill fill) {
    if (fill.isEmpty) {
      _snack('مالقيتش بيانات أعرفها');
      return;
    }
    var filled = 0;
    setState(() {
      _touch();
      final untouched = _rows.every((r) => r.value.text.isEmpty);
      final t = fill.type;
      if (t != null && t != _type && untouched) {
        _type = t;
        for (final r in _rows) {
          r.dispose();
        }
        _rows
          ..clear()
          ..addAll(VaultTemplates.fieldsFor(t).map(_Row.new));
      }
      for (final f in fill.fields) {
        if (f.value.isEmpty) continue;
        _Row? row;
        for (final r in _rows) {
          if (r.label.text.trim() == f.label && r.value.text.isEmpty) {
            row = r;
            break;
          }
        }
        if (row != null) {
          row.value.text = f.value;
          row.secret = row.secret || f.secret;
        } else {
          _rows.add(_Row(f));
        }
        filled++;
      }
      if (fill.title != null && _title.text.trim().isEmpty) {
        _title.text = fill.title!;
      }
    });
    _snack(
      filled == 0
          ? 'مالقيتش بيانات أعرفها'
          : 'اتملا $filled حقل — راجعهم قبل الحفظ',
    );
  }

  Future<void> _remindGallery() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('امسح الصورة من المعرض'),
        content: const Text('امسح الصورة من المعرض — فيها بيانات سرية'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }

  bool get _lockPwOk =>
      PasswordStrength.evaluate(_lockPw.text).isAcceptable &&
      _lockPw.text == _lockConfirm.text;

  bool get _needsNewLockPw =>
      _lockOn && (!_hadLock || _choice == _LockChoice.change);

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'اكتب اسم للحاجة دي');
      return;
    }
    if (_needsNewLockPw && !_lockPwOk) {
      setState(() => _error = 'الباسورد الإضافي أقل من 6 حروف أو مش مطابق');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final now = DateTime.now();
      final ownerText = _owner.text.trim();
      final old = widget.item?.header;
      final header = VaultEntryHeader(
        type: _type,
        title: title,
        owner: ownerText.isEmpty || ownerText == 'أنا' ? null : ownerText,
        createdAt: old?.createdAt ?? now,
        updatedAt: now,
      );
      final body = VaultEntryBody(
        fields: [
          for (final r in _rows)
            if (r.label.text.trim().isNotEmpty || r.value.text.isNotEmpty)
              VaultField(
                label: r.label.text.trim(),
                value: r.value.text,
                secret: r.secret,
              ),
        ],
        notes: _notes.text.isEmpty ? null : _notes.text,
      );
      String? extra;
      var remove = false;
      if (_hadLock && !_lockOn) {
        remove = true;
      } else if (_lockOn) {
        extra = _needsNewLockPw ? _lockPw.text : widget.extraPassword;
      }
      final id = await _vault.save(
        VaultSession.instance.unlock,
        id: widget.item?.id,
        header: header,
        body: body,
        extraPassword: extra,
        removeExtraLock: remove,
      );
      if (!mounted) return;
      if (_fromGallery) {
        await _remindGallery();
        if (!mounted) return;
      }
      Navigator.pop(
        context,
        VaultSaved(
          VaultListItem(id: id, header: header, hasExtraLock: _lockOn),
          body,
          _lockOn ? extra : null,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'مقدرتش أحفظ، حاول تاني';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return VaultGuard(
      onLock: _lock,
      child: PopScope(
        canPop: !_dirty || _saving,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final nav = Navigator.of(context);
          final leave = await vaultConfirm(
            context,
            title: 'تتجاهل التغييرات؟',
            message: 'فيه تغييرات لسه متحفظتش.',
            confirmLabel: 'تجاهل',
            danger: true,
          );
          if (leave && mounted) nav.pop();
        },
        child: Scaffold(
          backgroundColor: appColors.scaffoldBackground,
          appBar: AppBar(
            title: Text(_isEdit ? 'تعديل' : 'حاجة جديدة'),
            actions: [
              TextButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('حفظ'),
              ),
            ],
          ),
          body: Form(
            onChanged: _touch,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: _children(),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _children() {
    final owners = widget.owners;
    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final t in VaultEntryType.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  avatar: Icon(t.icon, size: 16),
                  label: Text(t.arabicLabel),
                  selected: _type == t,
                  onSelected: (_) => _changeType(t),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _section(
        'تعبئة ذكية',
        AppCard(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              _fillButton(LucideIcons.camera, 'كاميرا', _FillSource.camera),
              const SizedBox(width: 8),
              _fillButton(LucideIcons.image, 'صورة', _FillSource.gallery),
              const SizedBox(width: 8),
              _fillButton(
                LucideIcons.clipboardPaste,
                'الصق',
                _FillSource.clipboard,
              ),
            ],
          ),
        ),
      ),
      _section(
        'الأساسيات',
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VaultTextField(
                controller: _title,
                label: 'الاسم',
                hint: 'مثلاً: فيسبوك، فيزا البنك الأهلي',
                action: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              VaultTextField(
                controller: _owner,
                label: 'بتاعة مين؟',
                hint: 'سيبها فاضية لو بتاعتك',
                action: TextInputAction.next,
              ),
              if (owners.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final o in owners)
                      ActionChip(
                        label: Text(o),
                        onPressed: () => setState(() {
                          _touch();
                          _owner.text = o;
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      _section(
        'البيانات',
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: (from, to) => setState(() {
                  _touch();
                  _rows.insert(to, _rows.removeAt(from));
                }),
                children: [
                  for (var i = 0; i < _rows.length; i++) _rowTile(i, _rows[i]),
                ],
              ),
              InkWell(
                onTap: () => setState(() {
                  _touch();
                  _rows.add(_Row(const VaultField(label: '')));
                }),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.plus,
                        size: 18,
                        color: appColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'إضافة حقل',
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      _section(
        'ملاحظات',
        AppCard(
          child: VaultTextField(
            controller: _notes,
            hint: 'أي حاجة تانية عايز تفتكرها',
            minLines: 3,
            maxLines: 8,
          ),
        ),
      ),
      _section(
        'الحماية',
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  LucideIcons.lockKeyhole,
                  color: appColors.purple,
                ),
                title: const Text('قفل إضافي بباسورد'),
                subtitle: const Text('باسورد خاص بالحاجة دي بس'),
                value: _lockOn,
                onChanged: (v) => setState(() {
                  _touch();
                  _lockOn = v;
                }),
              ),
              if (_lockOn && _hadLock)
                SegmentedButton<_LockChoice>(
                  segments: const [
                    ButtonSegment(
                      value: _LockChoice.keep,
                      label: Text('أبقيه'),
                    ),
                    ButtonSegment(
                      value: _LockChoice.change,
                      label: Text('غيّره'),
                    ),
                  ],
                  selected: {_choice},
                  onSelectionChanged: (s) => setState(() => _choice = s.first),
                ),
              if (_needsNewLockPw) ...[
                const SizedBox(height: 12),
                VaultTextField(
                  controller: _lockPw,
                  label: 'الباسورد الإضافي',
                  secret: true,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 6),
                StrengthMeter(password: _lockPw.text),
                const SizedBox(height: 12),
                VaultTextField(
                  controller: _lockConfirm,
                  label: 'أكّد الباسورد الإضافي',
                  secret: true,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ],
          ),
        ),
      ),
      if (_error != null)
        Text(_error!, style: TextStyle(color: appColors.error)),
      const SizedBox(height: 32),
    ];
  }

  Widget _fillButton(IconData icon, String label, _FillSource source) {
    return Expanded(
      child: FilledButton.tonalIcon(
        onPressed: _scanning || _saving ? null : () => _smartFill(source),
        icon: _scanning
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon, size: 18),
        label: Text(label),
        style: FilledButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text(
              title,
              style: TextStyles.font14BlackBold.copyWith(
                color: appColors.textSecondary,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }

  /// One field: an inline name, a menu (secret / delete), and the value.
  Widget _rowTile(int i, _Row r) {
    return Container(
      key: r.key,
      padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 14),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        border: Border(bottom: BorderSide(color: appColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    LucideIcons.gripVertical,
                    size: 18,
                    color: appColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: r.label,
                  onChanged: (_) {
                    VaultGuard.touch();
                    _touch();
                  },
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'اسم الحقل',
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              if (r.secret)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: appColors.purple.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.lock,
                          size: 12,
                          color: appColors.purple,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'سري',
                          style: TextStyles.font12BlackBold.copyWith(
                            color: appColors.purple,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              PopupMenuButton<String>(
                tooltip: 'خيارات الحقل',
                icon: Icon(
                  LucideIcons.ellipsisVertical,
                  size: 18,
                  color: appColors.textSecondary,
                ),
                onSelected: (v) => setState(() {
                  _touch();
                  if (v == 'secret') {
                    r.secret = !r.secret;
                  } else {
                    _rows.remove(r);
                    r.dispose();
                  }
                }),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'secret',
                    child: Row(
                      children: [
                        Icon(
                          r.secret ? LucideIcons.lockOpen : LucideIcons.lock,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Text(r.secret ? 'خليه عادي' : 'خليه سري'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.trash2,
                          size: 18,
                          color: appColors.error,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'حذف الحقل',
                          style: TextStyle(color: appColors.error),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
            child: VaultTextField(
              key: ValueKey(r.secret),
              controller: r.value,
              hint: 'اكتب هنا',
              secret: r.secret,
              minLines: 1,
              maxLines: 4,
            ),
          ),
        ],
      ),
    );
  }
}
