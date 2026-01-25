import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:mo7spa/core/generated/images.dart';
import 'package:mo7spa/core/style/app_theme.dart';

class NextButton extends StatelessWidget {
  final VoidCallback onTap;
  final double progress; // 0.0 -> 1.0

  const NextButton({super.key, required this.onTap, required this.progress});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 90,
        height: 90,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // outer progress circle
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                strokeWidth: 4,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(
                  appColors.buttonPrimary,
                ),
              ),
            ),

            // inner button
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                color: Colors.green, // replace with appColors.buttonPrimary
                shape: BoxShape.circle,
              ),
              child: Center(child: Icon(Icons.arrow_forward_ios)),
            ),
          ],
        ),
      ),
    );
  }
}
