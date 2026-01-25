import 'dart:ui';

import 'package:flutter/material.dart';

class DottedBorder extends StatelessWidget {
  final Widget child;
  final Color color;
  final List<double> dashPattern;
  final double strokeWidth;
  final Radius radius;

  const DottedBorder({
    super.key,
    required this.child,
    required this.color,
    this.dashPattern = const [5, 5],
    this.strokeWidth = 2.0,
    this.radius = Radius.zero,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.all(radius),
      child: CustomPaint(
        painter: DottedBorderPainter(
          color: color,
          dashPattern: dashPattern,
          strokeWidth: strokeWidth,
        ),
        child: child,
      ),
    );
  }
}

class DottedBorderPainter extends CustomPainter {
  final Color color;
  final List<double> dashPattern;
  final double strokeWidth;

  DottedBorderPainter({
    required this.color,
    required this.dashPattern,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      );

    final Path dashPath = Path();
    double distance = 0.0;

    for (PathMetric pathMetric in path.computeMetrics()) {
      while (distance < pathMetric.length) {
        final double dashLength = dashPattern[0];
        final double spaceLength = dashPattern[1];

        final Path extractedPath = pathMetric.extractPath(
          distance,
          distance + dashLength,
        );
        dashPath.addPath(extractedPath, Offset.zero);

        distance += dashLength + spaceLength;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
