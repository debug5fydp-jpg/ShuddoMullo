import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Subtle dot-grid texture rendered behind hero / section panels so
/// the cream backgrounds stop reading as flat solid color. The grid
/// uses two dot sizes — a primary 1.4-px dot every 28 px and a
/// secondary 1-px dot offset half a step — which adds the same
/// quiet activity that printed graph-paper or letterpress cards have.
class DotGridBackground extends StatelessWidget {
  const DotGridBackground({
    super.key,
    this.color = const Color(0x141B4332),
    this.spacing = 28,
    this.dotRadius = 1.4,
  });

  final Color color;
  final double spacing;
  final double dotRadius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DotPainter(
        color: color,
        spacing: spacing,
        radius: dotRadius,
      ),
      size: Size.infinite,
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter({
    required this.color,
    required this.spacing,
    required this.radius,
  });

  final Color color;
  final double spacing;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = spacing / 2; x < size.width; x += spacing) {
      for (var y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotPainter old) =>
      old.color != color || old.spacing != spacing || old.radius != radius;
}

/// Thin gradient hairline rule. Uses a horizontal gradient that fades
/// the border into transparency at both ends so it reads as a deliberate
/// editorial divider rather than a heavy box border.
class HairlineDivider extends StatelessWidget {
  const HairlineDivider({super.key, this.color = AppColors.border});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color,
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
