import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/data/vault_exceptions.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/data/vault_unlock.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';

/// Asks for the master password. Returns a fresh [VaultUnlock] (the caller
/// must wipe it) or null when cancelled / locked out of the screen.
Future<VaultUnlock?> askVaultPassword(
  BuildContext context, {
  String title = 'اكتب الباسورد',
}) => showVaultSheet<VaultUnlock>(context, (_) => _PasswordSheet(title: title));

/// Asks for a new master password (with confirmation and strength meter).
Future<String?> askNewPassword(
  BuildContext context, {
  String title = 'باسورد جديد',
}) => showVaultSheet<String>(
  context,
  (ctx) => Padding(
    padding: EdgeInsets.fromLTRB(
      16,
      0,
      16,
      16 + MediaQuery.of(ctx).viewInsets.bottom,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          SheetHeader(title),
          const SizedBox(height: 12),
          NewPasswordForm(onSubmit: (pw) => Navigator.pop(ctx, pw)),
        ],
      ),
    ),
  ),
);

/// Asks for an entry's extra password. [attempt] does the real work (e.g.
/// decrypting) and throws [VaultWrongExtraPasswordException] when wrong; its
/// result is returned.
Future<T?> askExtraPassword<T>(
  BuildContext context, {
  String title = 'الباسورد الإضافي',
  required Future<T> Function(String password) attempt,
}) => showVaultSheet<T>(
  context,
  (_) => _ExtraPasswordSheet<T>(title: title, attempt: attempt),
);

class _SheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SheetFrame({required this.title, required this.children});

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
            SheetHeader(title),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

enum _Mode { password, recovery, newPassword }

class _PasswordSheet extends StatefulWidget {
  final String title;
  const _PasswordSheet({required this.title});

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _pw = TextEditingController();
  final _recovery = TextEditingController();
  final _vault = locator<VaultService>();
  _Mode _mode = _Mode.password;
  bool _busy = false;
  String? _error;
  Duration _wait = Duration.zero;
  Timer? _timer;
  VaultUnlock? _pending; // from recovery, until the new password is saved
  bool _delivered = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pw.clear();
    _recovery.clear();
    _pw.dispose();
    _recovery.dispose();
    if (!_delivered) _pending?.wipe();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _wait = _vault.retryAfter;
    if (_wait == Duration.zero) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = _vault.retryAfter;
      if (!mounted) return;
      setState(() => _wait = left);
      if (left == Duration.zero) t.cancel();
    });
  }

  String get _waitText {
    final m = _wait.inMinutes.toString().padLeft(2, '0');
    final s = (_wait.inSeconds % 60).toString().padLeft(2, '0');
    return 'استنى $m:$s';
  }

  void _deliver(VaultUnlock u) {
    _delivered = true;
    Navigator.pop(context, u);
  }

  Future<void> _run(Future<void> Function() job, String wrongMessage) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } on VaultLockedException {
      _startCountdown();
    } on VaultWrongPasswordException {
      _error = wrongMessage;
      _startCountdown();
    } on VaultWrongRecoveryKeyException {
      _error = wrongMessage;
      _startCountdown();
    } catch (_) {
      _error = 'حصلت مشكلة، حاول تاني';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _submit() async {
    final text = _pw.text;
    if (text.isEmpty || _busy || _wait > Duration.zero) return;
    await _run(() async {
      final u = await _vault.unlock(text);
      if (!mounted) {
        u.wipe();
        return;
      }
      _deliver(u);
    }, 'الباسورد غلط');
  }

  Future<void> _submitRecovery() async {
    final text = _recovery.text;
    if (text.trim().isEmpty || _busy || _wait > Duration.zero) return;
    await _run(() async {
      final u = await _vault.unlockWithRecovery(text);
      if (!mounted) {
        u.wipe();
        return;
      }
      _recovery.clear();
      setState(() {
        _pending = u;
        _mode = _Mode.newPassword;
      });
    }, 'مفتاح الاسترجاع غلط');
  }

  Future<void> _saveNew(String password) async {
    final u = _pending;
    if (u == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _vault.changePassword(u, password);
      if (!mounted) return;
      _pending = null;
      _deliver(u);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'حصلت مشكلة، حاول تاني';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_mode) {
      case _Mode.password:
        return _SheetFrame(
          title: widget.title,
          children: [
            VaultTextField(
              controller: _pw,
              label: 'الباسورد الرئيسي',
              secret: true,
              autofocus: true,
              action: TextInputAction.done,
              errorText: _error,
              onSubmitted: (_) => _submit(),
            ),
            if (_wait > Duration.zero) ...[
              const SizedBox(height: 8),
              Text(
                _waitText,
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy || _wait > Duration.zero ? null : _submit,
              child: _busy ? const _Spinner() : const Text('فتح'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _mode = _Mode.recovery;
                      _error = null;
                    }),
              child: const Text('نسيت الباسورد؟'),
            ),
          ],
        );
      case _Mode.recovery:
        return _SheetFrame(
          title: 'استرجاع بمفتاح الاسترجاع',
          children: [
            VaultTextField(
              controller: _recovery,
              label: 'مفتاح الاسترجاع',
              hint: 'XXXX-XXXX-…',
              secret: true,
              autofocus: true,
              textDirection: TextDirection.ltr,
              errorText: _error,
              onSubmitted: (_) => _submitRecovery(),
            ),
            if (_wait > Duration.zero) ...[
              const SizedBox(height: 8),
              Text(
                _waitText,
                style: TextStyles.font14BlackBold.copyWith(
                  color: appColors.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy || _wait > Duration.zero
                  ? null
                  : _submitRecovery,
              child: _busy ? const _Spinner() : const Text('تحقق'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _mode = _Mode.password;
                      _error = null;
                    }),
              child: const Text('رجوع'),
            ),
          ],
        );
      case _Mode.newPassword:
        return _SheetFrame(
          title: 'اختار باسورد جديد',
          children: [
            NewPasswordForm(
              submitLabel: 'حفظ وفتح',
              busy: _busy,
              onSubmit: _saveNew,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: appColors.error)),
            ],
          ],
        );
    }
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 20,
    height: 20,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

class _ExtraPasswordSheet<T> extends StatefulWidget {
  final String title;
  final Future<T> Function(String) attempt;
  const _ExtraPasswordSheet({required this.title, required this.attempt});

  @override
  State<_ExtraPasswordSheet<T>> createState() => _ExtraPasswordSheetState<T>();
}

class _ExtraPasswordSheetState<T> extends State<_ExtraPasswordSheet<T>> {
  final _pw = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pw.clear();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_pw.text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.attempt(_pw.text);
      if (!mounted) return;
      Navigator.pop(context, result);
      return;
    } on VaultWrongExtraPasswordException {
      _error = 'الباسورد الإضافي غلط';
    } catch (_) {
      _error = 'حصلت مشكلة، حاول تاني';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: widget.title,
      children: [
        VaultTextField(
          controller: _pw,
          label: 'الباسورد الإضافي',
          secret: true,
          autofocus: true,
          errorText: _error,
          action: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy ? const _Spinner() : const Text('فتح'),
        ),
      ],
    );
  }
}
