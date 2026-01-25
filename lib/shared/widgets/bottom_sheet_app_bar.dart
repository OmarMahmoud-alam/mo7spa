import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';

class BottomSheetAppBar extends StatelessWidget {
  const BottomSheetAppBar({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: CircleAvatar(
            radius: 12,
            backgroundColor: appColors.buttonPrimaryError,
            child: Icon(Icons.close, color: appColors.white),
          ),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: appColors.textTitle,
          ),
        ),
        const SizedBox(width: 24),
      ],
    );
  }
}
