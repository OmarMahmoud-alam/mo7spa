import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';

/// Shows the recovery key once, asks the user to write it on paper, then
/// verifies one random group. Copying goes through the self-clearing
/// clipboard.
class RecoveryKeyStep extends StatefulWidget {
  final String recoveryKey;
  final VoidCallback onDone;
  const RecoveryKeyStep({
    super.key,
    required this.recoveryKey,
    required this.onDone,
  });

  @override
  State<RecoveryKeyStep> createState() => _RecoveryKeyStepState();
}

class _RecoveryKeyStepState extends State<RecoveryKeyStep> {
  final _check = TextEditingController();
  bool _written = false;
  late final int _group = Random.secure().nextInt(
    widget.recoveryKey.split('-').length,
  );

  List<String> get _groups => widget.recoveryKey.split('-');

  bool get _verified =>
      _check.text.trim().toUpperCase() == _groups[_group].toUpperCase();

  @override
  void dispose() {
    _check.clear();
    _check.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('مفتاح الاسترجاع', style: TextStyles.font18BlackBold),
        const SizedBox(height: 8),
        Text(
          'ده الطريقة الوحيدة لفتح الخزنة لو نسيت الباسورد. اكتبه على ورقة '
          'واحفظها في مكان آمن بعيد عن الموبايل. مش هيظهر تاني.',
          style: TextStyles.font14BlackRegular.copyWith(
            color: appColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                for (final g in _groups)
                  Text(
                    g,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                      color: appColors.textPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => copySecret(context, widget.recoveryKey),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('نسخ المفتاح'),
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _written,
          onChanged: (v) => setState(() => _written = v ?? false),
          title: const Text('كتبته على ورقة'),
        ),
        if (_written) ...[
          const SizedBox(height: 8),
          Text(
            'للتأكد: اكتب المجموعة رقم ${_group + 1} من المفتاح',
            style: TextStyles.font14BlackMedium,
          ),
          const SizedBox(height: 8),
          VaultTextField(
            controller: _check,
            label: 'المجموعة ${_group + 1}',
            textDirection: TextDirection.ltr,
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _written && _verified ? widget.onDone : null,
          child: const Text('تمام، حفظته'),
        ),
      ],
    );
  }
}
