// lib/features/games/widgets/game_mascot.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The expression the mascot should display.
///
/// Each expression maps to a distinct animation and facial expression.
enum MascotExpression {
  /// Gentle floating / breathing animation. Used when the mascot is idle.
  idle,

  /// Joyful bounce animation. Used when the child answers correctly.
  happy,

  /// Friendly encouraging movement. Used when the child needs another attempt.
  encouraging,
}

/// A reusable, animated cartoon mascot for the Alphabet Adventure game.
///
/// The mascot is drawn entirely with Flutter's built-in painting APIs — no
/// image assets, no external packages. It scales responsively to the
/// [size] it is given, and it exposes a small, clean public API:
///
/// * [expression] — controls the animation and facial expression.
/// * [message]    — optional speech bubble text shown beside the mascot.
/// * [size]       — the diameter of the mascot body area.
///
/// The widget manages its own [AnimationController] and disposes it when
/// removed from the tree. When the platform requests reduced motion via
/// [MediaQuery.disableAnimationsOf], the controller is stopped and a static
/// pose is rendered; when reduced motion is turned off again, the controller
/// resumes.
class GameMascot extends StatefulWidget {
  const GameMascot({
    super.key,
    this.expression = MascotExpression.idle,
    this.message,
    this.size = 160.0,
    this.showSpeechBubble = true,
  });

  /// The expression/animation the mascot should display.
  final MascotExpression expression;

  /// Optional text shown inside the speech bubble.
  ///
  /// When null or empty, no bubble content is drawn (though the bubble
  /// itself is still rendered if [showSpeechBubble] is true, to keep the
  /// layout stable).
  final String? message;

  /// The diameter of the mascot body area, in logical pixels.
  ///
  /// The speech bubble is rendered separately and does not affect this
  /// value. The mascot is scaled to fit inside this diameter.
  final double size;

  /// Whether the speech bubble should be rendered at all.
  final bool showSpeechBubble;

  @override
  State<GameMascot> createState() => _GameMascotState();
}

class _GameMascotState extends State<GameMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  /// Tracks the last observed reduced-motion preference so we only stop or
  /// resume the controller when the preference actually changes.
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationFor(widget.expression),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MediaQuery.disableAnimationsOf returns a non-null bool and rebuilds
    // this widget only when that specific aspect changes.
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;

    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _controller.stop();
    } else {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant GameMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expression != widget.expression) {
      _controller
        ..stop()
        ..duration = _durationFor(widget.expression)
        ..reset();
      // Only restart if animations are currently enabled.
      if (_reduceMotion == false) {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static Duration _durationFor(MascotExpression expression) {
    switch (expression) {
      case MascotExpression.idle:
        return const Duration(milliseconds: 2600);
      case MascotExpression.happy:
        return const Duration(milliseconds: 900);
      case MascotExpression.encouraging:
        return const Duration(milliseconds: 1500);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = _reduceMotion ?? false;

    final Widget mascot = reduceMotion
        ? _StaticMascot(expression: widget.expression, size: widget.size)
        : AnimatedBuilder(
            animation: _animation,
            builder: (BuildContext context, Widget? child) {
              return _AnimatedMascot(
                expression: widget.expression,
                size: widget.size,
                progress: _animation.value,
              );
            },
          );

    if (!widget.showSpeechBubble) {
      return SizedBox(width: widget.size, height: widget.size, child: mascot);
    }

    final String message = (widget.message ?? '').trim();

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        SizedBox(width: widget.size, height: widget.size, child: mascot),
        const SizedBox(width: 10),
        Flexible(
          child: _SpeechBubble(
            text: message,
            maxWidth: math.max(120.0, widget.size * 1.4),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Animated mascot body
// =============================================================================

/// An animated mascot for the [MascotExpression.idle], [MascotExpression.happy]
/// and [MascotExpression.encouraging] states.
///
/// The visual is drawn with a [CustomPaint] so we get crisp, scalable
/// cartoon shapes without any image assets.
class _AnimatedMascot extends StatelessWidget {
  const _AnimatedMascot({
    required this.expression,
    required this.size,
    required this.progress,
  });

  final MascotExpression expression;
  final double size;
  final double progress;

  @override
  Widget build(BuildContext context) {
    // Map progress (0..1) to a small vertical offset and tilt per expression.
    final _MascotMotion motion = _motionFor(expression, progress);

    return Transform.translate(
      offset: Offset(0, motion.verticalOffset),
      child: Transform.rotate(
        angle: motion.rotation,
        child: CustomPaint(
          painter: _MascotPainter(
            expression: expression,
            bodyScale: motion.bodyScale,
            armAngle: motion.armAngle,
            eyeOpenFactor: motion.eyeOpenFactor,
            mouthOpenFactor: motion.mouthOpenFactor,
          ),
          size: Size(size, size),
        ),
      ),
    );
  }

  static _MascotMotion _motionFor(
    MascotExpression expression,
    double progress,
  ) {
    // progress in [0, 1]. We use sine waves so the motion is smooth and
    // loops seamlessly.
    final double wave = math.sin(progress * 2 * math.pi);

    switch (expression) {
      case MascotExpression.idle:
        return _MascotMotion(
          verticalOffset: wave * 2.0,
          rotation: wave * 0.01,
          bodyScale: 1.0 + wave * 0.015,
          armAngle: wave * 0.05,
          eyeOpenFactor: 1.0,
          mouthOpenFactor: 0.25,
        );
      case MascotExpression.happy:
        final double bounce = (wave + 1) / 2; // 0..1
        return _MascotMotion(
          verticalOffset: -bounce * 10.0,
          rotation: wave * 0.03,
          bodyScale: 1.0 + bounce * 0.05,
          armAngle: 0.4 + bounce * 0.5,
          eyeOpenFactor: 1.0,
          mouthOpenFactor: 0.9,
        );
      case MascotExpression.encouraging:
        return _MascotMotion(
          verticalOffset: wave * 3.0,
          rotation: wave * 0.02,
          bodyScale: 1.0,
          armAngle: 0.15 + (wave + 1) * 0.15,
          eyeOpenFactor: 0.8,
          mouthOpenFactor: 0.5,
        );
    }
  }
}

class _MascotMotion {
  const _MascotMotion({
    required this.verticalOffset,
    required this.rotation,
    required this.bodyScale,
    required this.armAngle,
    required this.eyeOpenFactor,
    required this.mouthOpenFactor,
  });

  final double verticalOffset;
  final double rotation;
  final double bodyScale;
  final double armAngle;
  final double eyeOpenFactor;
  final double mouthOpenFactor;
}

// =============================================================================
// Static mascot (used when the platform asks to reduce motion)
// =============================================================================

class _StaticMascot extends StatelessWidget {
  const _StaticMascot({required this.expression, required this.size});

  final MascotExpression expression;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MascotPainter(
        expression: expression,
        bodyScale: 1.0,
        armAngle: expression == MascotExpression.happy ? 0.6 : 0.2,
        eyeOpenFactor: 1.0,
        mouthOpenFactor: expression == MascotExpression.happy ? 0.9 : 0.4,
      ),
      size: Size(size, size),
    );
  }
}

// =============================================================================
// Mascot painter
// =============================================================================

/// Draws a cute, friendly cartoon fox-like explorer mascot with:
///
/// * A rounded body in a warm orange coat.
/// * A lighter cream chest and muzzle.
/// * A pointed explorer hat in a deep green with a small leaf pin.
/// * A tiny round backpack strap across the chest.
/// * Large expressive eyes with highlights.
/// * Soft cheeks and a smiling mouth.
/// * Short rounded arms and legs.
/// * A soft ground shadow beneath.
///
/// Everything is expressed as fractions of `size.shortestSide`, so the
/// mascot is fully responsive.
class _MascotPainter extends CustomPainter {
  const _MascotPainter({
    required this.expression,
    required this.bodyScale,
    required this.armAngle,
    required this.eyeOpenFactor,
    required this.mouthOpenFactor,
  });

  final MascotExpression expression;
  final double bodyScale;
  final double armAngle;
  final double eyeOpenFactor;
  final double mouthOpenFactor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final double s = size.shortestSide;
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Scale origin is the vertical center of the mascot so the body
    // squashes/stretches around the middle rather than the bottom.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(bodyScale);
    canvas.translate(-center.dx, -center.dy);

    _paintGroundShadow(canvas, center, s);
    _paintBackpack(canvas, center, s);
    _paintBody(canvas, center, s);
    _paintLeftArm(canvas, center, s);
    _paintRightArm(canvas, center, s);
    _paintLegs(canvas, center, s);
    _paintHead(canvas, center, s);
    _paintFace(canvas, center, s);
    _paintHat(canvas, center, s);

    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // Ground shadow
  // ---------------------------------------------------------------------------
  void _paintGroundShadow(Canvas canvas, Offset center, double s) {
    final Paint shadow = Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + s * 0.42),
        width: s * 0.55,
        height: s * 0.10,
      ),
      shadow,
    );
  }

  // ---------------------------------------------------------------------------
  // Backpack (drawn behind the body so it peeks out at the sides)
  // ---------------------------------------------------------------------------
  void _paintBackpack(Canvas canvas, Offset center, double s) {
    final Paint backpack = Paint()..color = const Color(0xFF3F6D8F);
    final Paint strap = Paint()
      ..color = const Color(0xFF2E526B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.014
      ..strokeCap = StrokeCap.round;

    // Left lobe of the backpack.
    canvas.drawCircle(
      center.translate(-s * 0.20, s * 0.02),
      s * 0.10,
      backpack,
    );
    // Right lobe of the backpack.
    canvas.drawCircle(center.translate(s * 0.20, s * 0.02), s * 0.10, backpack);

    // Two straps across the chest.
    canvas.drawLine(
      center.translate(-s * 0.16, -s * 0.06),
      center.translate(-s * 0.14, s * 0.16),
      strap,
    );
    canvas.drawLine(
      center.translate(s * 0.16, -s * 0.06),
      center.translate(s * 0.14, s * 0.16),
      strap,
    );
  }

  // ---------------------------------------------------------------------------
  // Body
  // ---------------------------------------------------------------------------
  void _paintBody(Canvas canvas, Offset center, double s) {
    final Paint body = Paint()..color = const Color(0xFFFF9F43);
    final Paint bodyHighlight = Paint()
      ..color = const Color(0xFFFFB86B).withValues(alpha: 0.9);

    // Main body: a rounded pear-ish oval.
    final Rect bodyRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + s * 0.15),
      width: s * 0.52,
      height: s * 0.46,
    );
    canvas.drawOval(bodyRect, body);

    // Chest cream patch.
    final Paint cream = Paint()..color = const Color(0xFFFFF2D9);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + s * 0.18),
        width: s * 0.28,
        height: s * 0.30,
      ),
      cream,
    );

    // Soft highlight on the upper-left of the body.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - s * 0.14, center.dy + s * 0.02),
        width: s * 0.14,
        height: s * 0.10,
      ),
      bodyHighlight,
    );
  }

  // ---------------------------------------------------------------------------
  // Arms
  // ---------------------------------------------------------------------------
  void _paintLeftArm(Canvas canvas, Offset center, double s) {
    _paintArm(canvas, center, s, side: -1);
  }

  void _paintRightArm(Canvas canvas, Offset center, double s) {
    _paintArm(canvas, center, s, side: 1);
  }

  void _paintArm(Canvas canvas, Offset center, double s, {required int side}) {
    final Paint arm = Paint()..color = const Color(0xFFF58C33);
    final Paint paw = Paint()..color = const Color(0xFFFFE0B2);

    // Arm pivots from the shoulder. `armAngle` raises the arm upward.
    canvas.save();
    final Offset shoulder = Offset(
      center.dx + side * s * 0.24,
      center.dy + s * 0.05,
    );
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(-side * armAngle);

    // Arm capsule.
    final Rect armRect = Rect.fromLTWH(
      side < 0 ? -s * 0.10 : 0.0,
      -s * 0.02,
      s * 0.10,
      s * 0.22,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(armRect, Radius.circular(s * 0.05)),
      arm,
    );

    // Paw (small rounded circle at the end).
    canvas.drawCircle(
      Offset(side < 0 ? -s * 0.05 : s * 0.05, s * 0.22),
      s * 0.055,
      paw,
    );

    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // Legs
  // ---------------------------------------------------------------------------
  void _paintLegs(Canvas canvas, Offset center, double s) {
    final Paint leg = Paint()..color = const Color(0xFFF58C33);
    final Paint foot = Paint()..color = const Color(0xFFFFE0B2);

    // Left leg.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx - s * 0.12, center.dy + s * 0.36),
          width: s * 0.10,
          height: s * 0.14,
        ),
        Radius.circular(s * 0.05),
      ),
      leg,
    );
    canvas.drawCircle(
      Offset(center.dx - s * 0.12, center.dy + s * 0.44),
      s * 0.055,
      foot,
    );

    // Right leg.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + s * 0.12, center.dy + s * 0.36),
          width: s * 0.10,
          height: s * 0.14,
        ),
        Radius.circular(s * 0.05),
      ),
      leg,
    );
    canvas.drawCircle(
      Offset(center.dx + s * 0.12, center.dy + s * 0.44),
      s * 0.055,
      foot,
    );
  }

  // ---------------------------------------------------------------------------
  // Head
  // ---------------------------------------------------------------------------
  void _paintHead(Canvas canvas, Offset center, double s) {
    final Paint head = Paint()..color = const Color(0xFFFF9F43);
    final Paint cheek = Paint()..color = const Color(0xFFFFC2A6);
    final Paint muzzle = Paint()..color = const Color(0xFFFFF2D9);

    final Offset headCenter = Offset(center.dx, center.dy - s * 0.14);
    final double headRadius = s * 0.26;

    // Left and right ears (rounded triangles pointing up).
    _paintEar(
      canvas,
      headCenter.translate(-headRadius * 0.65, -headRadius * 0.55),
      headRadius * 0.55,
      side: -1,
    );
    _paintEar(
      canvas,
      headCenter.translate(headRadius * 0.65, -headRadius * 0.55),
      headRadius * 0.55,
      side: 1,
    );

    // Head circle.
    canvas.drawCircle(headCenter, headRadius, head);

    // Soft cheeks.
    canvas.drawCircle(
      headCenter.translate(-headRadius * 0.55, headRadius * 0.20),
      headRadius * 0.22,
      cheek,
    );
    canvas.drawCircle(
      headCenter.translate(headRadius * 0.55, headRadius * 0.20),
      headRadius * 0.22,
      cheek,
    );

    // Muzzle (rounded oval for the snout).
    canvas.drawOval(
      Rect.fromCenter(
        center: headCenter.translate(0, headRadius * 0.28),
        width: headRadius * 0.75,
        height: headRadius * 0.55,
      ),
      muzzle,
    );
  }

  void _paintEar(
    Canvas canvas,
    Offset base,
    double radius, {
    required int side,
  }) {
    final Paint earOuter = Paint()..color = const Color(0xFFF58C33);
    final Paint earInner = Paint()..color = const Color(0xFFFFD1B3);

    // Outer ear: a soft diamond shape.
    final Path outer = Path()
      ..moveTo(base.dx, base.dy - radius * 1.2)
      ..quadraticBezierTo(
        base.dx + side * radius * 0.9,
        base.dy - radius * 0.2,
        base.dx,
        base.dy + radius * 0.6,
      )
      ..quadraticBezierTo(
        base.dx - side * radius * 0.4,
        base.dy - radius * 0.2,
        base.dx,
        base.dy - radius * 1.2,
      )
      ..close();
    canvas.drawPath(outer, earOuter);

    // Inner ear.
    final Path inner = Path()
      ..moveTo(base.dx, base.dy - radius * 0.8)
      ..quadraticBezierTo(
        base.dx + side * radius * 0.5,
        base.dy - radius * 0.1,
        base.dx,
        base.dy + radius * 0.2,
      )
      ..quadraticBezierTo(
        base.dx - side * radius * 0.2,
        base.dy - radius * 0.1,
        base.dx,
        base.dy - radius * 0.8,
      )
      ..close();
    canvas.drawPath(inner, earInner);
  }

  // ---------------------------------------------------------------------------
  // Face (eyes, nose, mouth)
  // ---------------------------------------------------------------------------
  void _paintFace(Canvas canvas, Offset center, double s) {
    final Offset headCenter = Offset(center.dx, center.dy - s * 0.14);
    final double headRadius = s * 0.26;

    final Paint eyeWhite = Paint()..color = Colors.white;
    final Paint eyePupil = Paint()..color = const Color(0xFF2B2D42);
    final Paint eyeHighlight = Paint()..color = Colors.white;

    // Eyes: slightly wide apart, big and round for the cute look.
    final double eyeRadius = headRadius * 0.18;
    final double eyeY = headCenter.dy - headRadius * 0.05;
    final double eyeDX = headRadius * 0.32;
    final double eyeHeightFactor = 0.7 + 0.3 * eyeOpenFactor;

    _paintEye(
      canvas,
      Offset(headCenter.dx - eyeDX, eyeY),
      eyeRadius,
      eyeHeightFactor,
      eyeWhite,
      eyePupil,
      eyeHighlight,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + eyeDX, eyeY),
      eyeRadius,
      eyeHeightFactor,
      eyeWhite,
      eyePupil,
      eyeHighlight,
    );

    // Nose (small dark rounded triangle at the top of the muzzle).
    final Path nose = Path()
      ..moveTo(headCenter.dx, headCenter.dy + headRadius * 0.20)
      ..quadraticBezierTo(
        headCenter.dx - headRadius * 0.08,
        headCenter.dy + headRadius * 0.30,
        headCenter.dx,
        headCenter.dy + headRadius * 0.34,
      )
      ..quadraticBezierTo(
        headCenter.dx + headRadius * 0.08,
        headCenter.dy + headRadius * 0.30,
        headCenter.dx,
        headCenter.dy + headRadius * 0.20,
      )
      ..close();
    canvas.drawPath(nose, Paint()..color = const Color(0xFF2B2D42));

    // Mouth: a curved smile whose openness depends on `mouthOpenFactor`.
    final Paint mouth = Paint()
      ..color = const Color(0xFF2B2D42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = headRadius * 0.045
      ..strokeCap = StrokeCap.round;

    final Rect mouthRect = Rect.fromCenter(
      center: Offset(headCenter.dx, headCenter.dy + headRadius * 0.44),
      width: headRadius * 0.30,
      height: headRadius * 0.10 + headRadius * 0.22 * mouthOpenFactor,
    );
    canvas.drawArc(mouthRect, 0.15 * math.pi, 0.70 * math.pi, false, mouth);
  }

  void _paintEye(
    Canvas canvas,
    Offset center,
    double radius,
    double heightFactor,
    Paint white,
    Paint pupil,
    Paint highlight,
  ) {
    final Rect eyeRect = Rect.fromCenter(
      center: center,
      width: radius * 2,
      height: radius * 2 * heightFactor,
    );
    canvas.drawOval(eyeRect, white);

    final double pupilRadius = radius * 0.55;
    canvas.drawCircle(center, pupilRadius, pupil);

    // Two small highlights for the "sparkly" look.
    canvas.drawCircle(
      center.translate(-pupilRadius * 0.35, -pupilRadius * 0.35),
      pupilRadius * 0.35,
      highlight,
    );
    canvas.drawCircle(
      center.translate(pupilRadius * 0.35, pupilRadius * 0.10),
      pupilRadius * 0.18,
      highlight,
    );
  }

  // ---------------------------------------------------------------------------
  // Hat
  // ---------------------------------------------------------------------------
  void _paintHat(Canvas canvas, Offset center, double s) {
    final Offset headCenter = Offset(center.dx, center.dy - s * 0.14);
    final double headRadius = s * 0.26;

    final Paint hatCrown = Paint()..color = const Color(0xFF4B8C5A);
    final Paint hatBrim = Paint()..color = const Color(0xFF3A6D47);
    final Paint hatBand = Paint()..color = const Color(0xFF2E526B);
    final Paint leaf = Paint()..color = const Color(0xFF9EDB7C);

    // Crown (slightly tilted rounded rectangle behind the brim).
    canvas.save();
    canvas.translate(headCenter.dx, headCenter.dy - headRadius * 0.95);
    canvas.rotate(-0.08);

    final RRect crown = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: headRadius * 1.1,
        height: headRadius * 0.9,
      ),
      Radius.circular(headRadius * 0.18),
    );
    canvas.drawRRect(crown, hatCrown);

    // Band across the crown.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(0, headRadius * 0.30),
        width: headRadius * 1.1,
        height: headRadius * 0.18,
      ),
      hatBand,
    );

    // Leaf pin near the band.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(headRadius * 0.32, headRadius * 0.28),
        width: headRadius * 0.16,
        height: headRadius * 0.10,
      ),
      leaf,
    );

    canvas.restore();

    // Brim: a wide, slightly curved band across the front of the head.
    final Path brim = Path()
      ..moveTo(
        headCenter.dx - headRadius * 0.95,
        headCenter.dy - headRadius * 0.55,
      )
      ..quadraticBezierTo(
        headCenter.dx,
        headCenter.dy - headRadius * 0.35,
        headCenter.dx + headRadius * 0.95,
        headCenter.dy - headRadius * 0.55,
      )
      ..lineTo(
        headCenter.dx + headRadius * 0.90,
        headCenter.dy - headRadius * 0.42,
      )
      ..quadraticBezierTo(
        headCenter.dx,
        headCenter.dy - headRadius * 0.22,
        headCenter.dx - headRadius * 0.90,
        headCenter.dy - headRadius * 0.42,
      )
      ..close();
    canvas.drawPath(brim, hatBrim);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) {
    return oldDelegate.expression != expression ||
        oldDelegate.bodyScale != bodyScale ||
        oldDelegate.armAngle != armAngle ||
        oldDelegate.eyeOpenFactor != eyeOpenFactor ||
        oldDelegate.mouthOpenFactor != mouthOpenFactor;
  }
}

// =============================================================================
// Speech bubble
// =============================================================================

/// A soft, rounded speech bubble with a small tail pointing left towards
/// the mascot.
///
/// The bubble grows with its text and never exceeds [maxWidth].
class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text, required this.maxWidth});

  final String text;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isEmpty = text.isEmpty;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          // Tail pointing towards the mascot.
          Positioned(
            left: -8,
            top: 22,
            child: CustomPaint(
              painter: _BubbleTailPainter(),
              size: const Size(12, 16),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDADAE6), width: 1),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: isEmpty
                // Keep the bubble shape stable when there is no text yet.
                ? const SizedBox(height: 18, width: 40)
                : Text(
                    text,
                    style: textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF2B2D42),
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  const _BubbleTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint fill = Paint()..color = Colors.white;
    final Paint stroke = Paint()
      ..color = const Color(0xFFDADAE6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final Path tail = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(tail, fill);
    canvas.drawPath(tail, stroke);
  }

  @override
  bool shouldRepaint(covariant _BubbleTailPainter oldDelegate) => false;
}
