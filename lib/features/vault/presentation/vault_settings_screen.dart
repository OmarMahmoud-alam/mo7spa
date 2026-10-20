import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/data/vault_unlock.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/features/vault/presentation/vault_session.dart';
import 'package:mo7spa/features/vault/presentation/widgets/recovery_key_step.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_password_sheet.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';

class VaultSettingsScreen extends StatefulWidget {
  const VaultSettingsScreen({super.key});

  @override
  State<VaultSettingsScreen> createState() => _VaultSettingsScreenState();
}

class _VaultSettingsScreenState extends State<VaultSettingsScreen> {
  final _vault = locator<VaultService>();
  VaultUnlock? _held;
  bool _busy = false;
  bool _locked = false;

  @override
  void dispose() {
    _held?.wipe();
    _held = null;
    super.dispose();
  }

  void _lock() {
    if (_locked) return;
    _locked = true;
    _held?.wipe();
    _held = null;
    popOutOfVault(context);
  }

  /// Asks the password, runs [job] with the unlock, then wipes it.
  Future<void> _withUnlock(
    String title,
    Future<void> Function(VaultUnlock u) job,
  ) async {
    final u = await askVaultPassword(context, title: title);
    if (!mounted) {
      u?.wipe();
      return;
    }
    if (u == null) return;
    _held = u;
    try {
      await job(u);
    } catch (_) {
      if (mounted) vaultSnack(context, 'حصلت مشكلة، حاول تاني');
    } finally {
      u.wipe();
      _held = null;
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changePassword() => _withUnlock('الباسورد الحالي', (u) async {
    final pw = await askNewPassword(context);
    if (pw == null || !mounted) return;
    setState(() => _busy = true);
    await _vault.changePassword(u, pw);
    if (mounted) vaultSnack(context, 'اتغير الباسورد');
  });

  /// Runs [job] with the session unlock: no password prompt.
  Future<void> _withSession(Future<void> Function(VaultUnlock u) job) async {
    try {
      await job(VaultSession.instance.unlock);
    } catch (_) {
      if (mounted) vaultSnack(context, 'حصلت مشكلة، حاول تاني');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newRecoveryKey() => _withSession((u) async {
    setState(() => _busy = true);
    final key = await _vault.regenerateRecoveryKey(u);
    if (!mounted) return;
    setState(() => _busy = false);
    await Navigator.push(
      context,
      vaultRoute<void>(
        'vault/recovery',
        (_) => _RecoveryScreen(recoveryKey: key),
      ),
    );
  });

  Future<void> _changePhrase() => _withSession((u) async {
    final phrase = await showVaultSheet<String>(
      context,
      (_) => const _PhraseSheet(),
    );
    if (phrase == null || !mounted) return;
    setState(() => _busy = true);
    await _vault.setSecretPhrase(u, phrase);
    if (mounted) vaultSnack(context, 'اتغيرت الجملة السرية');
  });

  Future<void> _wipe() async {
    final typed = await showVaultDialog<bool>(
      context,
      (_) => const _WipeDialog(),
    );
    if (typed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await _withUnlock('امسح الخزنة', (u) async {
      setState(() => _busy = true);
      await _vault.wipeVault(u);
      if (mounted) popOutOfVault(context);
      messenger.showSnackBar(const SnackBar(content: Text('اتمسحت الخزنة')));
    });
  }

  @override
  Widget build(BuildContext context) {
    return VaultGuard(
      onLock: _lock,
      child: Scaffold(
        backgroundColor: appColors.scaffoldBackground,
        appBar: AppBar(title: const Text('إعدادات الخزنة')),
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _tile(
                  LucideIcons.keyRound,
                  'تغيير الباسورد الرئيسي',
                  _changePassword,
                ),
                _tile(
                  LucideIcons.fileKey,
                  'مفتاح استرجاع جديد',
                  _newRecoveryKey,
                ),
                _tile(
                  LucideIcons.messageSquareLock,
                  'تغيير الجملة السرية',
                  _changePhrase,
                ),
                _tile(
                  LucideIcons.trash2,
                  'مسح الخزنة بالكامل',
                  _wipe,
                  color: appColors.error,
                ),
              ],
            ),
            if (_busy)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black26,
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: AppCard(
      onTap: onTap,
      child: Row(
        children: [
          IconBadge(icon, color ?? appColors.primary, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyles.font16BlackBold)),
        ],
      ),
    ),
  );
}

class _RecoveryScreen extends StatefulWidget {
  final String recoveryKey;
  const _RecoveryScreen({required this.recoveryKey});

  @override
  State<_RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<_RecoveryScreen> {
  bool _locked = false;
  late String? _key = widget.recoveryKey;

  @override
  Widget build(BuildContext context) {
    return VaultGuard(
      onLock: () {
        if (_locked) return;
        _locked = true;
        setState(() => _key = null);
        popOutOfVault(context);
      },
      child: Scaffold(
        backgroundColor: appColors.scaffoldBackground,
        appBar: AppBar(title: const Text('مفتاح الاسترجاع')),
        body: _key == null
            ? const SizedBox.shrink()
            : SafeArea(
                child: RecoveryKeyStep(
                  recoveryKey: _key!,
                  onDone: () => Navigator.of(context).pop(),
                ),
              ),
      ),
    );
  }
}

class _PhraseSheet extends StatefulWidget {
  const _PhraseSheet();

  @override
  State<_PhraseSheet> createState() => _PhraseSheetState();
}

class _PhraseSheetState extends State<_PhraseSheet> {
  final _a = TextEditingController();
  final _b = TextEditingController();

  @override
  void dispose() {
    _a.clear();
    _b.clear();
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  bool get _ok =>
      ArabicText.key(_a.text).length >= 3 && _a.text.trim() == _b.text.trim();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SheetHeader('الجملة السرية الجديدة'),
            const SizedBox(height: 8),
            Text(
              'هتكتبها في شات "حاجاتي فين؟" عشان تفتح الخزنة. الجملة القديمة '
              'هتبطل تشتغل.',
              style: TextStyles.font14BlackRegular.copyWith(
                color: appColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            VaultTextField(
              controller: _a,
              label: 'الجملة',
              secret: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            VaultTextField(
              controller: _b,
              label: 'أكّد الجملة',
              secret: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _ok
                  ? () => Navigator.pop(context, _a.text.trim())
                  : null,
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WipeDialog extends StatefulWidget {
  const _WipeDialog();

  @override
  State<_WipeDialog> createState() => _WipeDialogState();
}

class _WipeDialogState extends State<_WipeDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('مسح الخزنة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'هيتمسح كل اللي في الخزنة نهائياً ومش هيتسترجع. اكتب "امسح" '
            'للتأكيد.',
          ),
          const SizedBox(height: 12),
          VaultTextField(controller: _c, onChanged: (_) => setState(() {})),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: _c.text.trim() == 'امسح'
              ? () => Navigator.pop(context, true)
              : null,
          style: TextButton.styleFrom(foregroundColor: appColors.error),
          child: const Text('كمّل'),
        ),
      ],
    );
  }
}
