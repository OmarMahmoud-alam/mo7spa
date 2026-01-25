import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mo7spa/core/style/app_theme.dart';

class CustomTextFormFiled extends StatefulWidget {
  const CustomTextFormFiled({
    required this.controller,
    this.hint = '',
    this.label = '',
    this.maxLines = 1,
    this.padding = 10.0,
    this.overallPadding = 8.0,
    this.width,
    this.textInputType = TextInputType.emailAddress,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    this.required = false,
    this.optional = false,
    this.isPassword = false,
    this.isPhone = false,
    this.textAlign = TextAlign.start,
    this.fillColor = Colors.grey,
    //this.fillColor = AppColors.fieldColor,
    this.prefixIcon,
    this.suffixIcon,
    this.onSaved,
    this.onFieldSubmitted,
    this.onTap,
    this.validator,
    this.inputFormatters,
    this.borderColor,
    super.key,
    this.minLine = 1,
    this.readOnly = false,
    this.errorMessage,
    this.onChange,
    this.borderRadius = 12.0,
  });

  final double borderRadius;

  final TextEditingController controller;
  final String hint;
  final String label;
  final String? errorMessage;
  final TextInputType textInputType;
  final TextInputAction textInputAction;
  final int minLine;
  final int maxLines;
  final double? width;
  final double padding;
  final bool enabled;
  final bool required;
  final bool optional;
  final bool readOnly;
  final bool isPhone;
  final bool isPassword;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final Function(String?)? onSaved;
  final Function(String?)? onChange;
  final Function(String?)? onFieldSubmitted;
  final String? Function(String?)? validator;
  final Function()? onTap;
  final double overallPadding;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final Color? fillColor;
  final Color? borderColor;

  @override
  State<CustomTextFormFiled> createState() => _CustomTextFormFiledState();
}

class _CustomTextFormFiledState extends State<CustomTextFormFiled> {
  bool obscured = true;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: widget.overallPadding),
      child: SizedBox(
        width: widget.width,
        child: InkWell(
          onTap: widget.onTap,
          child: TextFormField(
            onTapOutside: (event) =>
                FocusManager.instance.primaryFocus?.unfocus(),
            readOnly: widget.readOnly,

            /// CONTROLLER
            controller: widget.controller,

            /// VALIDATOR
            validator: widget.validator,
            autovalidateMode: AutovalidateMode.onUserInteraction,

            /// OBSCURE
            obscureText: widget.isPassword ? obscured : false,

            /// KEYBOARD TYPE ..
            keyboardType: widget.isPhone
                ? TextInputType.phone
                : widget.textInputType,

            textInputAction: widget.textInputAction,
            onChanged: widget.onChange,
            textAlignVertical: TextAlignVertical.center,
            textAlign: widget.textAlign,

            /// TEXT STYLE ..
            style: const TextStyle(
              fontSize: 16.0,
              // color: AppColors.black,
              height: 1.4,
            ),
            minLines: widget.minLine,

            /// CURSOR
            cursorHeight: 22.0,
            //  cursorColor: AppColors.primaryColor,

            /// MaxLines controlling
            maxLines: widget.maxLines,
            onSaved: widget.onSaved,
            onFieldSubmitted: widget.onFieldSubmitted,
            inputFormatters: widget.inputFormatters,

            ///DECORATION
            decoration: InputDecoration(
              /// Enabling using the text field
              enabled: widget.enabled,

              /// PADDING ..
              contentPadding: EdgeInsets.all(widget.padding),
              filled: widget.fillColor != null,

              fillColor: widget.fillColor,
              errorText: widget.errorMessage,

              /// HINT ..
              hintText: widget.hint,
              hintStyle: TextStyle(
                color: appColors.borderDefault,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              errorStyle: const TextStyle(
                //  color: AppColors.red,
                fontSize: 10.0,
                height: 1.0,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                borderSide: BorderSide(
                  color:
                      widget.borderColor ??
                      appColors.border, // Color when TextFormField is enabled
                  width: 1.0, // Border width
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                borderSide: BorderSide(
                  color:
                      widget.borderColor ??
                      appColors
                          .borderActive, // Color when TextFormField is enabled
                  width: 1.0, // Border width
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                borderSide: BorderSide(
                  color:
                      widget.borderColor ??
                      appColors.border, // Color when TextFormField is enabled
                  width: 1.0, // Border width
                ),
              ),

              /// PREFIX & SUFFIX ** if I don't want prefix will create another one ..
              prefixIcon: widget.prefixIcon,
              suffixIcon: widget.isPassword
                  ? IconButton(
                      icon: !obscured
                          ? const Icon(
                              Icons.visibility_outlined,
                              // color: AppColors.grey,
                            )
                          : const Icon(
                              Icons.visibility_off_outlined,
                              // color: AppColors.grey,
                            ),
                      onPressed: () {
                        setState(() {
                          obscured = !obscured;
                        });
                      },
                    )
                  : widget.suffixIcon,
            ),
          ),
        ),
      ),
    );
  }
}
