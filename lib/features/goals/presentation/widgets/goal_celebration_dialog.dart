import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/goals/data/goal_text.dart';

/// Celebration overlay: bouncing emoji, floating confetti, varied copy.
Future<void> showGoalCelebration(
  BuildContext context,
  GoalCelebration celebration,
) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'إغلاق',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (_, _, _) => _CelebrationView(celebration: celebration),
  );
}

class _CelebrationView extends StatefulWidget {
  final GoalCelebration celebration;
  const _CelebrationView({required this.celebration});

  @override
  State<_CelebrationView> createState() => _CelebrationViewState();
}

class _CelebrationViewState extends State<_CelebrationView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();
  final _rng = Random();
  late final List<_Particle> _particles = [
    for (var i = 0; i < 22; i++)
      _Particle(
        x: _rng.nextDouble(),
        delay: _rng.nextDouble() * 0.5,
        size: 16 + _rng.nextDouble() * 14,
        emoji: const ['🎉', '✨', '🔥', '⭐', '💫'][_rng.nextInt(5)],
      ),
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cel = widget.celebration;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(
                  painter: _ConfettiPainter(_particles, _c.value),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 28),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
              decoration: BoxDecoration(
                color: appColors.cardBackground,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.2, end: 1),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.elasticOut,
                    builder: (_, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Text(
                      cel.emoji,
                      style: const TextStyle(fontSize: 76),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cel.title,
                    textAlign: TextAlign.center,
                    style: TextStyles.font22BlackBlack.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    cel.message,
                    textAlign: TextAlign.center,
                    style: TextStyles.font16BlackRegular.copyWith(
                      color: appColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('يلا نكمل 💪'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Particle {
  final double x, delay, size;
  final String emoji;
  const _Particle({
    required this.x,
    required this.delay,
    required this.size,
    required this.emoji,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double t;
  _ConfettiPainter(this.particles, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = size.height * (1.05 - 1.2 * Curves.easeOut.transform(local));
      final x = size.width * p.x + sin(local * 6 + p.x * 10) * 14;
      final tp = TextPainter(
        text: TextSpan(
          text: p.emoji,
          style: TextStyle(fontSize: p.size),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Colors.white.withValues(alpha: 1 - local * local),
      );
      tp.paint(canvas, Offset(x, y));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
