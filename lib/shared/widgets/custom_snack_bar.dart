/* import 'package:FitHelp/core/configs/svg_mangement.dart';
import 'package:FitHelp/core/extensions/extension/extensions_export.dart';
import 'package:flutter/material.dart';
import 'package:FitHelp/core/services/navigator_mangment/route_helper.dart';
import 'package:flutter_svg/svg.dart';
import 'package:gap/gap.dart';
import '../../core/themes/app_colors.dart';

void showSnackBar(
  String message, {
  Color snackBarColor = AppColors.successColor,
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(RouteHelper.context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: MediaQuery.of(RouteHelper.context).size.width > 600
          ? null
          : EdgeInsets.only(
              right: 10,
              left: 10,
              bottom: RouteHelper.context.height -
                  MediaQuery.of(RouteHelper.context).padding.top -
                  130,
            ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      backgroundColor: snackBarColor,
      width: MediaQuery.of(RouteHelper.context).size.width > 600 ? 500 : null,
      content: Row(
        children: [
          SvgPicture.asset(SvgMangement.whiteCheckCircle),
          const Gap(20),
          SizedBox(
            width: MediaQuery.of(RouteHelper.context).size.width > 600
                ? 500
                : RouteHelper.context.width - 100,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16.0,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      action: action,
    ),
  );
}

void showErroeSnackBar(
  String message, {
  Color snackBarColor = AppColors.red,
  SnackBarAction? action,
}) {
  print(" media padding top ${MediaQuery.of(RouteHelper.context).padding.top}");
  print(
      " media padding heightop ${MediaQuery.of(RouteHelper.context).size.height}");
  ScaffoldMessenger.of(RouteHelper.context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.only(
        right: 10,
        left: 10,
        bottom: RouteHelper.context.height -
            MediaQuery.of(RouteHelper.context).padding.top -
            130,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      backgroundColor: snackBarColor,
      width: MediaQuery.of(RouteHelper.context).size.width > 600 ? 500 : null,
      content: Row(
        children: [
          SvgPicture.asset(SvgMangement.whiteCheckCircle),
          const Gap(20),
          SizedBox(
            width: MediaQuery.of(RouteHelper.context).size.width > 600
                ? 500
                : RouteHelper.context.width - 100,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16.0,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      action: action,
    ),
  );
}
 */
