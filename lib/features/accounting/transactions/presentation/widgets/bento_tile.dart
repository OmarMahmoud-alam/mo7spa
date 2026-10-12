import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// Colours for the bento transaction form: true black with a neon accent in
/// dark mode, warm off-white with the brand green in light mode.
class Bento {
  Bento._();

  static bool get _dark => AppThemes().isDark;

  static Color get page =>
      _dark ? const Color(0xFF000000) : const Color(0xFFF2F1EC);
  static Color get tile =>
      _dark ? const Color(0xFF121212) : const Color(0xFFFFFFFF);
  static Color get border =>
      _dark ? const Color(0xFF262626) : const Color(0xFFE6E4DD);
  static Color get accent =>
      _dark ? const Color(0xFF3DDBB0) : const Color(0xFF0E7C66);

  /// Text/icons drawn on [accent].
  static Color get onAccent =>
      _dark ? const Color(0xFF00261C) : const Color(0xFFFFFFFF);
  static Color get text =>
      _dark ? const Color(0xFFF2F2F2) : const Color(0xFF151513);
  static Color get muted =>
      _dark ? const Color(0xFF8A8A8A) : const Color(0xFF77736A);

  static const double radius = 22;
}

/// One bento cell. [filled] paints it in the accent (used for the chosen
/// category so it stands out from the grid).
class BentoTile extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool filled;
  final double? height;

  const BentoTile({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.filled = false,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? Bento.accent : Bento.tile,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Bento.radius),
        side: filled ? BorderSide.none : BorderSide(color: Bento.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Icon on top, small label and bold value at the bottom: the compact cell
/// used for category, date and similar pickers.
class BentoPickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool filled;
  final bool placeholder;
  final VoidCallback onTap;

  const BentoPickerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.filled = false,
    this.placeholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Bento.onAccent : Bento.text;
    final sub = filled ? Bento.onAccent.withValues(alpha: 0.7) : Bento.muted;
    return BentoTile(
      onTap: onTap,
      filled: filled,
      height: 104,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: filled ? fg : Bento.accent),
          const Spacer(),
          Text(label, style: TextStyles.font12BlackLight.copyWith(color: sub)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.font14BlackBold.copyWith(
              color: placeholder ? sub : fg,
            ),
          ),
        ],
      ),
    );
  }
}
