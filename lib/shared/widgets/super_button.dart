/* import 'package:flutter/material.dart';
import 'package:mo7spa/core/theme/light_theme.dart';

import 'super_loader.dart';
import 'super_text.dart';

class SuperButton extends StatelessWidget {
  const SuperButton({
    required this.buttonText,
    this.buttonColor,
    this.textColor = AppColors.white,
    this.borderColor,
    this.fontWeight = FontWeight.bold,
    this.width = double.infinity,
    this.height = 56.0,
    this.borderRadius = 8.0,
    this.fontSize = 16.0,
    this.isOutLine = false,
    this.isDisabled = false,
    this.loading = false,
    this.withoutDecoration = false,
    this.withoutShadow = false,
    this.onTap,
    super.key,
    this.disablecolor,
    this.disabletextcolor,
  });

  final String buttonText;
  final Color textColor;
  final Color? buttonColor;
  final Color? borderColor;
  final Color? disablecolor;
  final Color? disabletextcolor;
  final FontWeight fontWeight;
  final double width;
  final double height;
  final double borderRadius;
  final double fontSize;
  final bool isOutLine;
  final bool isDisabled;
  final bool loading;
  final Function()? onTap;
  final bool withoutDecoration;
  final bool withoutShadow;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: (isDisabled || loading) ? null : onTap,
      child: AnimatedContainer(
        alignment: Alignment.center,
        duration: const Duration(milliseconds: 350),
        padding: const EdgeInsets.symmetric(
          horizontal: 5.0,
        ),
        decoration: withoutDecoration
            ? null
            : BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius),
                color: isOutLine
                    ? null
                    : isDisabled
                        ? (disablecolor ?? LightThemeColors.primarySwatch[100])
                        : buttonColor ?? Theme.of(context).primaryColor,
                border: isOutLine
                    ? Border.all(
                        color: borderColor ?? Theme.of(context).primaryColor,
                        width: 2.0,
                      )
                    : null,
              ),
        constraints: BoxConstraints(
          maxWidth: width,
          maxHeight: height,
        ),
        child: loading
            ? const SuperLoader(
                color: AppColors.white,
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: SuperText(
                  buttonText,
                  style: TextThemes.medium16.copyWith(
                    fontSize: fontSize,
                    fontWeight: fontWeight,
                    color: isDisabled
                        ? disabletextcolor ?? AppColors.white
                        : textColor,
                    height: 1.5,
                  ),
                ),
              ),
      ),
    );
  }
}
 */
