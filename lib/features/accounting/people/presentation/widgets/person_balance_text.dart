import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';

/// "عليه لك X" / "ليه عندك X" / "خالص" for a net balance in cents.
class PersonBalanceText extends StatelessWidget {
  final int net;
  final TextStyle? style;

  const PersonBalanceText({super.key, required this.net, this.style});

  static String label(int net) {
    if (net > 0) return "عليه لك ${MoneyFormat.decimal(net / 100)}";
    if (net < 0) return "ليه عندك ${MoneyFormat.decimal(-net / 100)}";
    return "خالص";
  }

  static Color color(int net) => net > 0
      ? appColors.success
      : net < 0
      ? appColors.error
      : appColors.textSecondary;

  @override
  Widget build(BuildContext context) {
    return Text(
      label(net),
      style: (style ?? TextStyles.font14BlackBold).copyWith(color: color(net)),
    );
  }
}
