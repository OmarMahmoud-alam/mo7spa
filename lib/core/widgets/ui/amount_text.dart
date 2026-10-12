import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as ui;
import 'package:mo7spa/core/style/app_theme.dart';

/// Money amount on one line: bold whole part, small decimals (hidden when
/// .00) and a small "ج.م" to its left. Laid out LTR so the sign stays
/// glued to the front of the number.
class AmountText extends StatelessWidget {
  /// Amount in piasters.
  final int piasters;
  final String sign;
  final Color? color;
  final double size;
  final Color? currencyColor;

  const AmountText(
    this.piasters, {
    super.key,
    this.sign = '',
    this.color,
    this.size = 15,
    this.currencyColor,
  });

  static final _whole = ui.NumberFormat('#,##0', 'en');

  @override
  Widget build(BuildContext context) {
    final abs = piasters.abs();
    final whole = _whole.format(abs ~/ 100);
    final cents = abs % 100;
    final c = color ?? appColors.textPrimary;
    final base = TextStyle(
      fontFamily: 'Tajawal',
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: c,
      height: 1.1,
    );
    return Text.rich(
      TextSpan(
        children: [
          // Visually left of the number, i.e. after it when read RTL.
          TextSpan(
            text: 'ج.م ',
            style: base.copyWith(
              fontSize: size * 0.68,
              fontWeight: FontWeight.w500,
              color: currencyColor ?? c.withValues(alpha: 0.6),
            ),
          ),
          // LRM keeps the sign in front of the digits after the Arabic span.
          TextSpan(text: '\u200E$sign$whole', style: base),
          if (cents != 0)
            TextSpan(
              text: '.${cents.toString().padLeft(2, '0')}',
              style: base.copyWith(
                fontSize: size * 0.72,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );
  }
}
