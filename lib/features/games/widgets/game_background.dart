// lib/features/games/widgets/game_background.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A cartoon-style, 3D-inspired background for the Alphabet Adventure game.
///
/// The background is drawn entirely with Flutter's built-in painting APIs,
/// so it works with no image assets and no extra dependencies. The [child]
/// widget (the actual game content) is stacked on top of the landscape.
///
/// The drawing is responsive: every coordinate is expressed as a fraction
/// of the incoming `Size`, so the same widget renders cleanly on small
/// phones, standard phones, large phones, and tablets.
class GameBackground extends StatelessWidget {
  const GameBackground({super.key, this.child});

  /// Game content displayed above the landscape.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // The landscape is painted once per size change and never needs to
        // repaint in response to animation above it, so it is wrapped in a
        // RepaintBoundary.
        RepaintBoundary(child: CustomPaint(painter: const _LandscapePainter())),
        // Null-aware element: when [child] is null it is simply omitted.
        ?child,
      ],
    );
  }
}

/// Draws the full cartoon landscape:
/// - Smooth blue sky gradient.
/// - Soft distant hills.
/// - Green foreground.
/// - Curved golden walking path.
/// - Decorative clouds.
/// - A cartoon tree.
/// - Small bushes and colorful flowers.
///
/// All coordinates are fractions of [size], so the scene is fully
/// responsive and does not depend on hard-coded pixel values.
class _LandscapePainter extends CustomPainter {
  const _LandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final double w = size.width;
    final double h = size.height;

    _paintSky(canvas, w, h);
    _paintSun(canvas, w, h);
    _paintClouds(canvas, w, h);
    _paintHills(canvas, w, h);
    _paintForegroundGrass(canvas, w, h);
    _paintPath(canvas, w, h);
    _paintTree(canvas, w, h);
    _paintBushes(canvas, w, h);
    _paintFlowers(canvas, w, h);
  }

  // ---------------------------------------------------------------------------
  // Sky
  // ---------------------------------------------------------------------------
  void _paintSky(Canvas canvas, double w, double h) {
    final Rect rect = Rect.fromLTWH(0, 0, w, h);
    final Paint sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Color(0xFF8ED6FF), // soft sky blue
          Color(0xFFBEE9FF), // pale blue
          Color(0xFFE9F8FF), // near-white at the horizon
        ],
        stops: <double>[0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, sky);
  }

  // ---------------------------------------------------------------------------
  // Sun (soft, friendly, not a bright spot)
  // ---------------------------------------------------------------------------
  void _paintSun(Canvas canvas, double w, double h) {
    final Offset center = Offset(w * 0.82, h * 0.16);
    final double radius = math.min(w, h) * 0.09;

    final Paint glow = Paint()
      ..color = const Color(0xFFFFF3B0).withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24);
    canvas.drawCircle(center, radius * 1.7, glow);

    final Paint sun = Paint()..color = const Color(0xFFFFF1A8);
    canvas.drawCircle(center, radius, sun);
  }

  // ---------------------------------------------------------------------------
  // Clouds
  // ---------------------------------------------------------------------------
  void _paintClouds(Canvas canvas, double w, double h) {
    _drawCloud(canvas, Offset(w * 0.20, h * 0.14), w * 0.20);
    _drawCloud(canvas, Offset(w * 0.60, h * 0.08), w * 0.14);
    _drawCloud(canvas, Offset(w * 0.42, h * 0.24), w * 0.12);
  }

  void _drawCloud(Canvas canvas, Offset center, double width) {
    final Paint cloud = Paint()..color = Colors.white;
    final double unit = width / 4.0;
    canvas.drawCircle(center.translate(-unit, 0), unit * 1.05, cloud);
    canvas.drawCircle(
      center.translate(unit * 0.1, -unit * 0.5),
      unit * 1.2,
      cloud,
    );
    canvas.drawCircle(center.translate(unit * 1.4, 0), unit * 0.95, cloud);
    canvas.drawRect(
      Rect.fromLTWH(center.dx - unit * 1.5, center.dy, unit * 3.0, unit * 1.0),
      cloud,
    );
  }

  // ---------------------------------------------------------------------------
  // Distant hills
  // ---------------------------------------------------------------------------
  void _paintHills(Canvas canvas, double w, double h) {
    // Back hill (softest, most distant).
    final Path back = Path()
      ..moveTo(0, h * 0.60)
      ..quadraticBezierTo(w * 0.30, h * 0.42, w * 0.62, h * 0.56)
      ..quadraticBezierTo(w * 0.85, h * 0.66, w, h * 0.55)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFBEE8A8));

    // Front hill.
    final Path front = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.25, h * 0.58, w * 0.55, h * 0.68)
      ..quadraticBezierTo(w * 0.80, h * 0.78, w, h * 0.70)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0xFF9EDB7C));
  }

  // ---------------------------------------------------------------------------
  // Foreground grass
  // ---------------------------------------------------------------------------
  void _paintForegroundGrass(Canvas canvas, double w, double h) {
    final Path grass = Path()
      ..moveTo(0, h * 0.82)
      ..quadraticBezierTo(w * 0.35, h * 0.76, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(grass, Paint()..color = const Color(0xFF7CCB5B));

    // A slightly darker ribbon at the bottom for depth.
    final Path bottom = Path()
      ..moveTo(0, h * 0.94)
      ..quadraticBezierTo(w * 0.5, h * 0.90, w, h * 0.94)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottom, Paint()..color = const Color(0xFF69B94A));
  }

  // ---------------------------------------------------------------------------
  // Curved golden walking path
  // ---------------------------------------------------------------------------
  void _paintPath(Canvas canvas, double w, double h) {
    final Path path = Path()
      ..moveTo(w * 0.32, h)
      ..cubicTo(w * 0.45, h * 0.90, w * 0.30, h * 0.80, w * 0.52, h * 0.72)
      ..cubicTo(w * 0.72, h * 0.65, w * 0.60, h * 0.58, w * 0.78, h * 0.52);

    // Soft outer edge for a 3D feel.
    final Paint edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(18.0, w * 0.055)
      ..color = const Color(0xFFD9A94A);
    canvas.drawPath(path, edge);

    // Golden fill.
    final Paint fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(12.0, w * 0.040)
      ..color = const Color(0xFFFFD66B);
    canvas.drawPath(path, fill);

    // Inner highlight.
    final Paint highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(3.0, w * 0.010)
      ..color = const Color(0xFFFFF0B8).withValues(alpha: 0.85);
    canvas.drawPath(path, highlight);
  }

  // ---------------------------------------------------------------------------
  // Cartoon tree
  // ---------------------------------------------------------------------------
  void _paintTree(Canvas canvas, double w, double h) {
    final Offset base = Offset(w * 0.14, h * 0.86);
    final double trunkWidth = w * 0.045;
    final double trunkHeight = h * 0.22;

    // Trunk.
    final Paint trunk = Paint()..color = const Color(0xFF8B5A2B);
    final Rect trunkRect = Rect.fromLTWH(
      base.dx - trunkWidth / 2,
      base.dy - trunkHeight,
      trunkWidth,
      trunkHeight,
    );
    final RRect trunkRRect = RRect.fromRectAndRadius(
      trunkRect,
      Radius.circular(trunkWidth / 2),
    );
    canvas.drawRRect(trunkRRect, trunk);

    // Foliage: three overlapping circles for a friendly 3D canopy.
    final double canopyRadius = w * 0.11;
    final Offset canopyCenter = Offset(base.dx, base.dy - trunkHeight);

    final Paint foliageDark = Paint()..color = const Color(0xFF4FA83C);
    final Paint foliageMid = Paint()..color = const Color(0xFF66C34F);
    final Paint foliageLight = Paint()..color = const Color(0xFF8ED96F);

    canvas.drawCircle(
      canopyCenter.translate(-canopyRadius * 0.55, canopyRadius * 0.30),
      canopyRadius * 0.85,
      foliageDark,
    );
    canvas.drawCircle(
      canopyCenter.translate(canopyRadius * 0.55, canopyRadius * 0.30),
      canopyRadius * 0.85,
      foliageDark,
    );
    canvas.drawCircle(canopyCenter, canopyRadius, foliageMid);
    canvas.drawCircle(
      canopyCenter.translate(-canopyRadius * 0.25, -canopyRadius * 0.30),
      canopyRadius * 0.55,
      foliageLight,
    );
    canvas.drawCircle(
      canopyCenter.translate(canopyRadius * 0.30, -canopyRadius * 0.15),
      canopyRadius * 0.40,
      foliageLight,
    );
  }

  // ---------------------------------------------------------------------------
  // Bushes
  // ---------------------------------------------------------------------------
  void _paintBushes(Canvas canvas, double w, double h) {
    _drawBush(canvas, Offset(w * 0.78, h * 0.90), w * 0.10);
    _drawBush(canvas, Offset(w * 0.55, h * 0.94), w * 0.07);
    _drawBush(canvas, Offset(w * 0.30, h * 0.92), w * 0.06);
  }

  void _drawBush(Canvas canvas, Offset center, double radius) {
    final Paint dark = Paint()..color = const Color(0xFF3E8E2E);
    final Paint mid = Paint()..color = const Color(0xFF5BAF45);
    canvas.drawCircle(center.translate(-radius * 0.6, 0), radius * 0.8, dark);
    canvas.drawCircle(center.translate(radius * 0.6, 0), radius * 0.8, dark);
    canvas.drawCircle(center, radius, mid);
  }

  // ---------------------------------------------------------------------------
  // Flowers
  // ---------------------------------------------------------------------------
  void _paintFlowers(Canvas canvas, double w, double h) {
    // Fixed, deterministic positions so the scene never "shimmers".
    _drawFlower(
      canvas,
      Offset(w * 0.06, h * 0.95),
      w * 0.014,
      const Color(0xFFFF7FA8),
    );
    _drawFlower(
      canvas,
      Offset(w * 0.22, h * 0.97),
      w * 0.012,
      const Color(0xFFFFE36B),
    );
    _drawFlower(
      canvas,
      Offset(w * 0.40, h * 0.96),
      w * 0.013,
      const Color(0xFF9B7BFF),
    );
    _drawFlower(
      canvas,
      Offset(w * 0.63, h * 0.97),
      w * 0.013,
      const Color(0xFFFF9A5A),
    );
    _drawFlower(
      canvas,
      Offset(w * 0.90, h * 0.94),
      w * 0.014,
      const Color(0xFFFF7FA8),
    );
  }

  void _drawFlower(Canvas canvas, Offset center, double radius, Color color) {
    // Stem.
    final Paint stem = Paint()
      ..color = const Color(0xFF3E8E2E)
      ..strokeWidth = math.max(1.5, radius * 0.5)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center.translate(0, radius * 1.2),
      center.translate(0, radius * 3.0),
      stem,
    );

    // Petals.
    final Paint petal = Paint()..color = color;
    for (int i = 0; i < 5; i++) {
      final double angle = (math.pi * 2 / 5) * i;
      final Offset offset = Offset(
        math.cos(angle) * radius,
        math.sin(angle) * radius,
      );
      canvas.drawCircle(center.translate(offset.dx, offset.dy), radius, petal);
    }

    // Center.
    final Paint middle = Paint()..color = const Color(0xFFFFD54A);
    canvas.drawCircle(center, radius * 0.7, middle);
  }

  @override
  bool shouldRepaint(covariant _LandscapePainter oldDelegate) {
    // The painting is a pure function of `Size`, and `Size` changes are
    // handled by CustomPaint re-invoking `paint`. No other input affects
    // the output, so the painter itself never needs a repaint call.
    return false;
  }
}
