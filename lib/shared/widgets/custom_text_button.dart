import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';

import 'super_loader.dart';

class CustomTextButton extends StatelessWidget {
  const CustomTextButton({
    required this.buttonText,
    this.fontSize = 16.0,
    this.height = 1.0,
    this.buttonColor,
    this.onTap,
    this.isUnderLine = false,
    this.isDisabled = false,
    this.loading = false,
    super.key,
    this.disablecolor,
  });

  final String buttonText;
  final double fontSize;
  final double height;
  final Color? buttonColor;
  final Color? disablecolor;
  final Function()? onTap;
  final bool isUnderLine;
  final bool isDisabled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) return const SuperLoader();

    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: isDisabled ? null : onTap,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: Text(
          buttonText,
          //    key: ValueKey<String>(buttonText),
          textScaler: const TextScaler.linear(1),
          style: TextStyle(
            height: height,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: isDisabled
                ? disablecolor ?? appColors.disablegray
                : buttonColor ?? Theme.of(context).primaryColor,
            decoration: isUnderLine
                ? TextDecoration.underline
                : TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
