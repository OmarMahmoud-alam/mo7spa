import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/general/general_cubit.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import '../../core/extensions/all_extensions.dart';

class ButtonWidget extends StatelessWidget {
  final String title;
  final String? fontFamily;
  final double width, height, radius;
  final Widget? child;
  final Gradient? gradient;
  final double? fontSize;
  final FontWeight? fontweight;
  final Alignment? alignment;
  final Color? textColor, buttonColor, borderColor;
  final void Function()? onTap;
  final bool withBorder;
  final bool isEnable;

  const ButtonWidget({
    super.key,
    this.gradient,
    this.isEnable = true,
    this.title = "OK",
    this.width = double.infinity,
    this.height = 48.0,
    this.onTap,
    this.fontFamily,
    this.child,
    this.fontSize,
    this.fontweight,
    this.alignment,
    this.textColor = Colors.white,
    this.buttonColor,
    this.borderColor,
    this.withBorder = false,
    this.radius = 10.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ElevatedButton(
        onPressed: isEnable ? onTap : null,
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.all<Color>(
            isEnable
                ? (buttonColor ?? appColors.buttonPrimary)
                : appColors.primary200,
          ),
          overlayColor: WidgetStateProperty.all<Color>(Colors.transparent),
          shadowColor: WidgetStateProperty.all<Color>(Colors.white),
          shape: WidgetStateProperty.all<RoundedRectangleBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: withBorder
                  ? BorderSide(color: borderColor ?? context.secondaryColor)
                  : const BorderSide(color: Colors.transparent),
            ),
          ),
        ),
        child:
            child ??
            Text(
              title,
              style: TextStyles.font16BlackBold.copyWith(
                fontWeight: fontweight ?? FontWeight.w700,
                fontSize: fontSize ?? 16,
                fontFamily: fontFamily,
                color: textColor ?? Colors.white,
              ),
            ),
      ),
    );
  }
}

class TextButtonWidget extends StatelessWidget {
  const TextButtonWidget({
    super.key,
    required this.function,
    required this.text,
    this.fontweight,
    this.color,
    this.size,
    this.fontFamily,
  });
  final Function function;
  final String text;
  final double? size;
  final Color? color;
  final FontWeight? fontweight;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {
        function();
      },
      child: Text(
        text,
        style: TextStyles.buttonB.copyWith(
          fontWeight: fontweight,
          fontSize: size,
          fontFamily: fontFamily,
          color: color,
          //  style: TextStyle(color: AppColors.secondary),
        ),
      ),
      // style: TextButton.styleFrom(
      //   elevation: 0,
      //   textStyle: TextStyle(
      //     fontWeight: FontWeight.w600,
      //     fontSize: (width <= 550) ? 13 : 17,
      //   ),
      // ),
    );
  }
}

class ButtonWidgetWithNoFixWidth extends StatelessWidget {
  final String title;
  final String? fontFamily;
  final double? height, radius;
  final Widget? child;
  final Gradient? gradient;
  final double? fontSize;
  final FontWeight? fontweight;
  final Alignment? alignment;
  final Color? textColor, buttonColor, borderColor;
  final void Function()? onTap;
  final bool withBorder;

  const ButtonWidgetWithNoFixWidth({
    super.key,
    this.gradient,
    this.title = "OK",
    this.height = 48.0,
    this.onTap,
    this.fontFamily,
    this.child,
    this.fontSize,
    this.fontweight,
    this.alignment,
    this.textColor = Colors.white,
    this.buttonColor,
    this.borderColor,
    this.withBorder = false,
    this.radius = 10.0,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => GeneralCubit(),
      child: Material(
        color: Colors.transparent, // needed for InkWell ripple
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius!),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16), // space inside
            height: height,

            decoration: BoxDecoration(
              color: buttonColor ?? context.secondaryColor,
              gradient: gradient,
              borderRadius: BorderRadius.circular(radius!),
              border: withBorder
                  ? Border.all(color: borderColor ?? context.secondaryColor)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                child ??
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: fontweight ?? FontWeight.w700,
                        fontSize: fontSize ?? 16,
                        fontFamily: fontFamily,
                        color: textColor ?? Colors.white,
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
