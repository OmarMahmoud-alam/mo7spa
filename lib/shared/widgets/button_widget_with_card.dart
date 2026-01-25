import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/shared/widgets/button_widget.dart';

class ButtonWidgetWithCard extends StatelessWidget {
  const ButtonWidgetWithCard({
    super.key,
    required this.title,
    required this.onTap,
    this.buttonHeight = 48,
    this.textColor,
    this.cardHeight = 77,
    this.isEnable = true,
    this.marginBottom = true,
  });

  final String title;
  final VoidCallback onTap;
  final double buttonHeight, cardHeight;
  final Color? textColor;
  final bool isEnable;
  final bool marginBottom;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: cardHeight,
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom:
            12 + (marginBottom ? MediaQuery.of(context).viewInsets.bottom : 0),
      ),
      decoration: BoxDecoration(color: appColors.screenbasicMenu),
      child: ButtonWidget(
        title: title,
        onTap: onTap,
        height: buttonHeight,
        textColor: textColor,
        isEnable: isEnable,
      ),
    );
  }
}
