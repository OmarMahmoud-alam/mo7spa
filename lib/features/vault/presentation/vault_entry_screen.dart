import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/qr_payloads.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/features/vault/presentation/vault_editor_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_list_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_session.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_change.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_password_sheet.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_qr.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';

/// One entry. Reads it with the open [VaultSession]; entries with an extra
/// lock still ask that extra password.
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
    try {
      final u = VaultSession.instance.unlock;
      if (_item.hasExtraLock) {
        final r = await askExtraPassword<(String, VaultEntryBody)>(
          context,
          attempt: (pw) async =>
              (pw, await _vault.readBody(u, _item.id, extraPassword: pw)),
        );
        if (!mounted) return;
        if (r == null) {
          Navigator.of(context).maybePop();
          return;
        }
        setState(() {
          _extra = r.$1;
          _body = r.$2;
        });
      } else {
        final body = await _vault.readBody(u, _item.id);
        if (!mounted) return;
        setState(() => _body = body);
      }
    } catch (_) {
      if (!mounted) return;
      vaultSnack(context, 'مقدرتش أفتح الحاجة دي');
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _edit() async {
    final body = _body;
    if (body == null) return;
    final saved = await Navigator.push<VaultSaved>(
      context,
      vaultRoute(
        'vault/editor',
        (_) => VaultEditorScreen.edit(
          item: _item,
          body: body,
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
    final ok = await vaultConfirm(
      context,
      title: 'مسح "${_item.header.title}"؟',
      message: 'مش هتقدر ترجعها تاني.',
      confirmLabel: 'امسح',
      danger: true,
    );
    if (!ok || !mounted) return;
    // Deleting asks the master password again; the temp unlock is only proof.
    final proof = await askVaultPassword(context, title: 'أكّد الباسورد للمسح');
    if (proof == null) return;
    proof.wipe();
    if (!mounted) return;
    final nav = Navigator.of(context);
    try {
      await _vault.delete(VaultSession.instance.unlock, _item.id);
      widget.onChange(VaultChange.deleted(_item.id));
      if (mounted) nav.pop();
    } catch (_) {
      if (mounted) vaultSnack(context, 'حصلت مشكلة');
    }
  }

  /// Always visible for Wi-Fi: a guest scans it to join. Tap to enlarge.
  Widget _wifiQr(VaultEntryBody body) {
    final payload = QrPayloads.wifiFromFields(body.fields);
    if (payload == null) return const SizedBox.shrink();
    final ssid = body.fields
        .where((f) => f.label.trim() == 'اسم الشبكة')
        .map((f) => f.value)
        .firstWhere((v) => v.isNotEmpty, orElse: () => _item.header.title);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: () => showVaultQr(
          context,
          title: 'QR الواي فاي',
          data: payload,
          subtitle: ssid,
          hint: 'خلي الضيف يصوّره بالكاميرا عشان يتوصل',
        ),
        child: Column(
          children: [
            VaultQrImage(data: payload, size: 200),
            const SizedBox(height: 10),
            Text(
              'خلي الضيف يصوّره بالكاميرا عشان يتوصل',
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
                  if (h.type == VaultEntryType.wifi) _wifiQr(body),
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
                    'هتتقفل لوحدها بعد 5 دقايق من غير استخدام',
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
            if (f.value.isNotEmpty)
              IconButton(
                tooltip: 'اعرضه QR',
                icon: const Icon(LucideIcons.qrCode, size: 18),
                onPressed: () => showVaultQr(
                  context,
                  title: f.label,
                  data: f.value,
                  hidden: f.secret,
                ),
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
