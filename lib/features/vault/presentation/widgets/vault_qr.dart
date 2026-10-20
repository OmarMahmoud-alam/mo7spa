import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Sheet with a large QR of [data]. With [hidden] the QR is not even built
/// until the user taps "إظهار" (the QR is the secret).
Future<void> showVaultQr(
  BuildContext context, {
  required String title,
  required String data,
  String? subtitle,
  String? hint,
  bool hidden = false,
}) => showVaultSheet<void>(
  context,
  (_) => _QrSheet(
    title: title,
    data: data,
    subtitle: subtitle,
    hint: hint,
    hidden: hidden,
  ),
);

class _QrSheet extends StatefulWidget {
  final String title;
  final String data;
  final String? subtitle;
  final String? hint;
  final bool hidden;

  const _QrSheet({
    required this.title,
    required this.data,
    required this.subtitle,
    required this.hint,
    required this.hidden,
  });

  @override
  State<_QrSheet> createState() => _QrSheetState();
}

class _QrSheetState extends State<_QrSheet> {
  late bool _hidden = widget.hidden;

  @override
  Widget build(BuildContext context) {
    final side = (MediaQuery.sizeOf(context).width - 96).clamp(180.0, 300.0);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: TextStyles.font18BlackBold,
            ),
            const SizedBox(height: 16),
            if (_hidden)
              Container(
                width: side + 32,
                height: side + 32,
                decoration: BoxDecoration(
                  color: appColors.border,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.eyeOff,
                      size: 40,
                      color: appColors.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => setState(() => _hidden = false),
                      child: const Text('إظهار'),
                    ),
                  ],
                ),
              )
            else
              VaultQrImage(data: widget.data, size: side),
            if (widget.subtitle != null) ...[
              const SizedBox(height: 12),
              Text(
                widget.subtitle!,
                textAlign: TextAlign.center,
                style: TextStyles.font16BlackSemiBold,
              ),
            ],
            if (widget.hint != null) ...[
              const SizedBox(height: 6),
              Text(
                widget.hint!,
                textAlign: TextAlign.center,
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The QR on a white quiet zone, so it scans in dark mode too.
class VaultQrImage extends StatelessWidget {
  final String data;
  final double size;
  const VaultQrImage({super.key, required this.data, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: QrImageView(
        data: data,
        size: size,
        backgroundColor: Colors.white,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: Colors.black,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: Colors.black,
        ),
        errorStateBuilder: (_, _) => SizedBox(
          width: size,
          height: size,
          child: const Center(child: Text('القيمة طويلة قوي على QR')),
        ),
      ),
    );
  }
}
