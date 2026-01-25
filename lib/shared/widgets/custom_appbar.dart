import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/shared/widgets/back_button_widget.dart';

class CustomAppbar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppbar({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: const BackButtonWidget(),
      backgroundColor: appColors.screenBasicsHeader,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: appColors.textTitle,
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class CustomAppbarWithline extends StatelessWidget
    implements PreferredSizeWidget {
  const CustomAppbarWithline({super.key, required this.title, this.actions});

  final String title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      // height: 80,
      // padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: appColors.screenBasicsHeader,

        //  color: appColors.green,
        boxShadow: [
          BoxShadow(
            color: Color(0x1E000000),
            blurRadius: 4,
            offset: Offset(0, 0),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: AppBar(
              toolbarHeight: 40,
              elevation: 0,
              leading: const BackButtonWidget(),
              backgroundColor: appColors.screenBasicsHeader,
              title: Text(title),
              actions: actions,
            ),
          ),
          //  SizedBox(height: 5),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
