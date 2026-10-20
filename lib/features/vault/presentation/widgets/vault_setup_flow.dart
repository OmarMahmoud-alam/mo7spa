import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/presentation/vault_session.dart';
import 'package:mo7spa/features/vault/presentation/widgets/recovery_key_step.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum _Step { intro, phrase, password, recovery }

/// First-run setup: explanation, secret phrase, master password, recovery key.
class VaultSetupFlow extends StatefulWidget {
  final VoidCallback onDone;
  const VaultSetupFlow({super.key, required this.onDone});

  @override
  State<VaultSetupFlow> createState() => _VaultSetupFlowState();
}

class _VaultSetupFlowState extends State<VaultSetupFlow> {
  _Step _step = _Step.intro;
  final _phrase = TextEditingController();
  final _phraseConfirm = TextEditingController();
  String? _recoveryKey;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phrase.clear();
    _phraseConfirm.clear();
    _phrase.dispose();
    _phraseConfirm.dispose();
    _recoveryKey = null;
    super.dispose();
  }

  bool get _phraseOk =>
      ArabicText.key(_phrase.text).length >= 3 &&
      _phrase.text.trim() == _phraseConfirm.text.trim();

  Future<void> _create(String password) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final vault = locator<VaultService>();
      final key = await vault.setup(
        password,
        secretPhrase: _phrase.text.trim(),
      );
      // The new vault is open right away: no second password prompt.
      VaultSession.instance.open(await vault.unlock(password));
      if (!mounted) return;
      _phrase.clear();
      _phraseConfirm.clear();
      setState(() {
        _recoveryKey = key;
        _step = _Step.recovery;
        _busy = false;
      });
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
    return PopScope(
      canPop: _step != _Step.recovery,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        final leave = await vaultConfirm(
          context,
          title: 'لسه متكتبش المفتاح',
          message:
              'لو خرجت دلوقتي مش هتشوف مفتاح الاسترجاع تاني. تقدر تعمل واحد '
              'جديد من الإعدادات. تخرج؟',
          confirmLabel: 'اخرج',
          danger: true,
        );
        if (leave && mounted) nav.pop();
      },
      child: Scaffold(
        backgroundColor: appColors.scaffoldBackground,
        appBar: AppBar(title: const Text('إعداد الخزنة')),
        body: SafeArea(child: _body()),
      ),
    );
  }

  Widget _body() {
    switch (_step) {
      case _Step.intro:
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 12),
            Center(
              child: IconBadge(LucideIcons.vault, appColors.primary, size: 72),
            ),
            const SizedBox(height: 16),
            Text(
              'الخزنة',
              textAlign: TextAlign.center,
              style: TextStyles.font18BlackBold,
            ),
            const SizedBox(height: 12),
            Text(
              'مكان مشفّر لباسوردات وأرقام كروتك ووثائقك. كل حاجة بتتشفّر على '
              'موبايلك بس.\n\n'
              'الباسورد الرئيسي مش بيتسترجع من أي حد، ولا حتى مني. لو نسيته، '
              'الطريقة الوحيدة هي مفتاح الاسترجاع اللي هتكتبه على ورقة. لو '
              'ضاع الاتنين، البيانات مش هتترجع.',
              style: TextStyles.font14BlackRegular.copyWith(
                color: appColors.textSecondary,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => setState(() => _step = _Step.phrase),
              child: const Text('فهمت، كمّل'),
            ),
          ],
        );
      case _Step.phrase:
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('الجملة السرية', style: TextStyles.font18BlackBold),
            const SizedBox(height: 8),
            Text(
              'الخزنة مخفية. هتفتحها بإنك تكتب الجملة دي في شات "حاجاتي فين؟". '
              'اختار جملة مش هتكتبها بالغلط. الجملة الافتراضية "افتح الخزنة" '
              'هتبطل تشتغل بعد كده.',
              style: TextStyles.font14BlackRegular.copyWith(
                color: appColors.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 16),
            VaultTextField(
              controller: _phrase,
              label: 'الجملة السرية',
              secret: true,
              action: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            VaultTextField(
              controller: _phraseConfirm,
              label: 'أكّد الجملة',
              secret: true,
              errorText:
                  _phraseConfirm.text.isNotEmpty &&
                      _phrase.text.trim() != _phraseConfirm.text.trim()
                  ? 'مش مطابقة'
                  : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _phraseOk
                  ? () => setState(() => _step = _Step.password)
                  : null,
              child: const Text('كمّل'),
            ),
          ],
        );
      case _Step.password:
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('الباسورد الرئيسي', style: TextStyles.font18BlackBold),
            const SizedBox(height: 8),
            Text(
              '6 حروف على الأقل. مش هيتسجل في أي مكان.',
              style: TextStyles.font14BlackRegular.copyWith(
                color: appColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            NewPasswordForm(
              submitLabel: 'إنشاء الخزنة',
              busy: _busy,
              onSubmit: _create,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: appColors.error)),
            ],
          ],
        );
      case _Step.recovery:
        return RecoveryKeyStep(
          recoveryKey: _recoveryKey!,
          onDone: widget.onDone,
        );
    }
  }
}
