import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';

class GameyaProgressBar extends StatelessWidget {
  final double progress;

  const GameyaProgressBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final color = appColors.primary;

    return Container(
      height: 8,
      width: double.infinity,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0, 1).toDouble(),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [color, color.withOpacity(0.7)]),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}
