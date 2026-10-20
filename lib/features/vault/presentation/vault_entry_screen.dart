import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/data/vault_unlock.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/features/vault/presentation/vault_editor_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_list_screen.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_change.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_password_sheet.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';

/// One entry. Asks the password (and the entry's extra one) on open and holds
/// the unlock only while this screen is open.
class VaultEntryScreen extends StatefulWidget {
  final VaultListItem item;
  final List<String> owners;
  final ValueChanged<VaultChange> onChange;

  const VaultEntryScreen({
    super.key,
    required this.item,
    required this.owners,
    required this.onChange,
  });

  @override
  State<VaultEntryScreen> createState() => _VaultEntryScreenState();
}

class _VaultEntryScreenState extends State<VaultEntryScreen> {
  final _vault = locator<VaultService>();
  late VaultListItem _item = widget.item;
  VaultUnlock? _unlock;
  String? _extra;
  VaultEntryBody? _body;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    _wipe();
    super.dispose();
  }

  void _wipe() {
    _unlock?.wipe();
    _unlock = null;
    _extra = null;
    _body = null;
  }

  void _lock() {
    if (_locked) return;
    _locked = true;
    _wipe();
    popOutOfVault(context);
  }

  Future<void> _open() async {
    final u = await askVaultPassword(
      context,
      title: 'افتح "${_item.header.title}"',
    );
    if (!mounted) {
      u?.wipe();
      return;
    }
    if (u == null) {
      Navigator.of(context).maybePop();
      return;
    }
    try {
      if (_item.hasExtraLock) {
        final r = await askExtraPassword<(String, VaultEntryBody)>(
          context,
          attempt: (pw) async =>
              (pw, await _vault.readBody(u, _item.id, extraPassword: pw)),
        );
        if (!mounted || r == null) {
          u.wipe();
          if (mounted) Navigator.of(context).maybePop();
          return;
        }
        setState(() {
          _unlock = u;
          _extra = r.$1;
          _body = r.$2;
        });
      } else {
        final body = await _vault.readBody(u, _item.id);
        if (!mounted) {
          u.wipe();
          return;
        }
        setState(() {
          _unlock = u;
          _body = body;
        });
      }
    } catch (_) {
      u.wipe();
      if (!mounted) return;
      vaultSnack(context, 'مقدرتش أفتح الحاجة دي');
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _edit() async {
    final u = _unlock, body = _body;
    if (u == null || body == null) return;
    final saved = await Navigator.push<VaultSaved>(
      context,
      vaultRoute(
        'vault/editor',
        (_) => VaultEditorScreen.edit(
          item: _item,
          body: body,
          unlock: u,
          extraPassword: _extra,
          owners: widget.owners,
        ),
      ),
    );
    if (saved == null || !mounted) return;
    setState(() {
      _item = saved.item;
      _body = saved.body;
      _extra = saved.extraPassword;
    });
    widget.onChange(VaultChange.updated(saved.item));
  }

  Future<void> _delete() async {
    final u = _unlock;
    if (u == null) return;
    final ok = await vaultConfirm(
      context,
      title: 'مسح "${_item.header.title}"؟',
      message: 'مش هتقدر ترجعها تاني.',
      confirmLabel: 'امسح',
      danger: true,
    );
    if (!ok || !mounted) return;
    final nav = Navigator.of(context);
    try {
      await _vault.delete(u, _item.id);
      widget.onChange(VaultChange.deleted(_item.id));
      if (mounted) nav.pop();
    } catch (_) {
      if (mounted) vaultSnack(context, 'حصلت مشكلة');
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = _body;
    final h = _item.header;
    return VaultGuard(
      onLock: _lock,
      child: Scaffold(
        backgroundColor: appColors.scaffoldBackground,
        appBar: AppBar(
          title: Text(h.title),
          actions: body == null
              ? null
              : [
                  IconButton(
                    tooltip: 'تعديل',
                    icon: const Icon(LucideIcons.pencil),
                    onPressed: _edit,
                  ),
                  IconButton(
                    tooltip: 'مسح',
                    icon: Icon(LucideIcons.trash2, color: appColors.error),
                    onPressed: _delete,
                  ),
                ],
        ),
        body: body == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      IconBadge(h.type.icon, appColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.title, style: TextStyles.font18BlackBold),
                            Text(
                              '${h.type.arabicLabel} • ${ownerOf(h)}',
                              style: TextStyles.font12BlackLight.copyWith(
                                color: appColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final f in body.fields) _FieldTile(field: f),
                  if ((body.notes ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          8,
                          8,
                          8,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ملاحظات',
                                    style: TextStyles.font12BlackLight.copyWith(
                                      color: appColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    body.notes!,
                                    style: TextStyles.font14BlackMedium,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'نسخ',
                              icon: const Icon(LucideIcons.copy, size: 18),
                              onPressed: () => copySecret(context, body.notes!),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'هتتقفل لوحدها بعد دقيقة من غير استخدام',
                    textAlign: TextAlign.center,
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FieldTile extends StatefulWidget {
  final VaultField field;
  const _FieldTile({required this.field});

  @override
  State<_FieldTile> createState() => _FieldTileState();
}

class _FieldTileState extends State<_FieldTile> {
  bool _reveal = false;

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    final shown = !f.secret || _reveal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.label,
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    shown ? f.value : '••••••',
                    style: TextStyles.font16BlackSemiBold,
                  ),
                ],
              ),
            ),
            if (f.secret)
              IconButton(
                tooltip: shown ? 'إخفاء' : 'إظهار',
                icon: Icon(
                  shown
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _reveal = !_reveal),
              ),
            IconButton(
              tooltip: 'نسخ',
              icon: const Icon(LucideIcons.copy, size: 18),
              onPressed: () => copySecret(context, f.value),
            ),
          ],
        ),
      ),
    );
  }
}
