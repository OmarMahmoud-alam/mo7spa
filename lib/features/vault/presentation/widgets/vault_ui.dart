import 'package:flutter/material.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/vault/data/password_strength.dart';
import 'package:mo7spa/features/vault/platform/secure_clipboard.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';

/// Text input with the keyboard learning/autocorrect features turned off.
/// [secret] fields are obscured with a reveal toggle.
class VaultTextField extends StatefulWidget {
  final TextEditingController controller;
  final String? label;
  final String? hint;
  final bool secret;
  final String? errorText;
  final bool autofocus;
  final int maxLines;

  /// Grows from [minLines] up to [maxLines]; null keeps a fixed height.
  final int? minLines;
  final TextInputAction? action;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextDirection? textDirection;

  const VaultTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.secret = false,
    this.errorText,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.action,
    this.onChanged,
    this.onSubmitted,
    this.textDirection,
  });

  @override
  State<VaultTextField> createState() => _VaultTextFieldState();
}

class _VaultTextFieldState extends State<VaultTextField> {
  bool _reveal = false;

  @override
  Widget build(BuildContext context) {
    final obscure = widget.secret && !_reveal;
    return TextField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      obscureText: obscure,
      maxLines: obscure ? 1 : widget.maxLines,
      minLines: obscure ? null : widget.minLines,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      keyboardType: widget.secret
          ? TextInputType.visiblePassword
          : (widget.maxLines > 1
                ? TextInputType.multiline
                : TextInputType.text),
      textInputAction: widget.action,
      textDirection: widget.textDirection,
      onChanged: (v) {
        VaultGuard.touch();
        widget.onChanged?.call(v);
      },
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        errorText: widget.errorText,
        suffixIcon: widget.secret
            ? IconButton(
                tooltip: _reveal ? 'إخفاء' : 'إظهار',
                icon: Icon(
                  _reveal
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => _reveal = !_reveal),
              )
            : null,
      ),
    );
  }
}

Future<void> copySecret(BuildContext context, String text) async {
  await SecureClipboard.copy(text);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('اتنسخ — هيتمسح من الحافظة بعد 30 ثانية')),
    );
}

void vaultSnack(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> vaultConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'تأكيد',
  bool danger = false,
}) async {
  final ok = await showVaultDialog<bool>(
    context,
    (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: danger
              ? TextButton.styleFrom(foregroundColor: appColors.error)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Four-segment strength bar plus the hint from [PasswordStrength].
class StrengthMeter extends StatelessWidget {
  final String password;
  const StrengthMeter({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    final s = PasswordStrength.evaluate(password);
    final color = switch (s.score) {
      0 || 1 => appColors.error,
      2 => appColors.warning,
      _ => appColors.success,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Container(
                  height: 5,
                  margin: const EdgeInsetsDirectional.only(end: 4),
                  decoration: BoxDecoration(
                    color: i < s.score ? color : appColors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(s.hint, style: TextStyles.font12BlackBold.copyWith(color: color)),
      ],
    );
  }
}

/// New password + confirmation with live strength meter.
class NewPasswordForm extends StatefulWidget {
  final String submitLabel;
  final bool busy;
  final ValueChanged<String> onSubmit;

  const NewPasswordForm({
    super.key,
    required this.onSubmit,
    this.submitLabel = 'حفظ',
    this.busy = false,
  });

  @override
  State<NewPasswordForm> createState() => _NewPasswordFormState();
}

class _NewPasswordFormState extends State<NewPasswordForm> {
  final _pw = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _pw.clear();
    _confirm.clear();
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _ok =>
      PasswordStrength.evaluate(_pw.text).isAcceptable &&
      _pw.text == _confirm.text;

  @override
  Widget build(BuildContext context) {
    final mismatch = _confirm.text.isNotEmpty && _pw.text != _confirm.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VaultTextField(
          controller: _pw,
          label: 'الباسورد الجديد',
          secret: true,
          action: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        StrengthMeter(password: _pw.text),
        const SizedBox(height: 12),
        VaultTextField(
          controller: _confirm,
          label: 'أكّد الباسورد',
          secret: true,
          errorText: mismatch ? 'مش مطابق' : null,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _ok && !widget.busy
              ? () => widget.onSubmit(_pw.text)
              : null,
          child: widget.busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.submitLabel),
        ),
      ],
    );
  }
}
