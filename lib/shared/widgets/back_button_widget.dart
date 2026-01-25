import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';

class BackButtonWidget extends StatelessWidget {
  const BackButtonWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      },
      child: Container(
        // margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appColors.screenBasicsHeader,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 4,
              offset: Offset(0, 2),
              spreadRadius: 0,
            ),
          ],
        ),
        child: CircleAvatar(
          //transform: Matrix4.identity()..rotateZ(3.14),
          radius: 17,
          backgroundColor: appColors.overlayIconBack,
          child: Icon(Icons.keyboard_arrow_right, color: appColors.black),
        ),
      ),
    );
  }
}
