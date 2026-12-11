// lib/features/learning/tracing/widgets/letter_tracing_canvas.dart

import 'package:flutter/material.dart';

import '../engine/letter_tracing_controller.dart';
import '../engine/tracing_evaluator.dart';
import '../models/letter_stroke.dart';

/// A reusable canvas that renders a single uppercase letter for finger
/// tracing, using a [LetterTracingController] for gesture state and
/// evaluation.
///
/// The canvas is intentionally **presentation-only**: it paints the guide
/// geometry from [letter], forwards finger positions to [controller], and
/// renders the controller's current evaluation and user traces. It does not
/// score, save, speak, navigate, or own the controller.
///
/// ## Caller responsibility
///
/// [letter] and [controller] must describe the **same** letter. The canvas
/// cannot verify this — the controller snapshots its own copy internally
/// and does not expose it. The canonical wiring is:
///
/// ```dart
/// final LetterDefinition def = kLetterDefinitions['A']!;
/// final LetterTracingController controller =
///     LetterTracingController(letter: def);
/// return LetterTracingCanvas(letter: def, controller: controller);
/// ```
///
/// ## Gesture handling
///
/// Finger input is captured via a raw [Listener], **not** a
/// `GestureDetector` pan recognizer. A pan recognizer participates in
/// Flutter's gesture arena and loses to an ancestor `Scrollable`'s vertical
/// drag recognizer on diagonal/vertical movements — which was the root
/// cause of unreliable tracing in this app. A [Listener] observes
/// [PointerDownEvent] / [PointerMoveEvent] / [PointerUpEvent] /
/// [PointerCancelEvent] directly, with no arena participation, so the
/// canvas receives every pointer event regardless of what an ancestor
/// scroll view does.
///
/// One active pointer is tracked at a time, identified by
/// [PointerEvent.pointer]. Events from other pointers are ignored. This
/// prevents a second finger (or a system-triggered second pointer) from
/// corrupting an in-progress stroke.
///
/// The canvas does **not** prevent the ancestor scroll view from moving
/// while a stroke is being traced. That is a screen-level concern — see
/// the note in `letter_tracing_screen.dart` about disabling scroll
/// physics while `controller.isStrokeInProgress` is `true`.
///
/// ## Visual layers (bottom to top)
///
/// 1. Refined pastel garden tracing surface: soft sky gradient, gentle
///    sun glow, distant meadow band, and a faint horizon accent.
/// 2. Incomplete non-active strokes: thin, rounded, muted slate path.
/// 3. Active stroke: soft slate path with a subtle inner white highlight,
///    a premium green 3D start dot with a pulsing halo, and a filled
///    blue chevron indicating the direction of motion.
/// 4. Completed strokes: no guide (the green ink is the guide).
/// 5. User traces: solid green for completed strokes, a controlled
///    three-layer green ink with a subtle highlight for the active
///    stroke, muted defensive ink for any stray points.
/// 6. "Not ready" overlay if [LetterDefinition.validate] reports any error
///    or the controller reports the letter invalid.
///
/// ## Lifecycle
///
/// The widget attaches a listener to [controller] in [initState] and
/// detaches it in [dispose]. It **never** disposes [controller] — that is
/// the caller's responsibility. If a different controller is supplied via
/// [didUpdateWidget], the old listener is detached and the new one attached.
class LetterTracingCanvas extends StatefulWidget {
  /// Creates a tracing canvas.
  const LetterTracingCanvas({
    super.key,
    required this.letter,
    required this.controller,
    this.backgroundColor = const Color(0xFFE8F4FF),
  });

  /// The geometry of the letter to render. Must match [controller]'s
  /// snapshotted letter.
  final LetterDefinition letter;

  /// The externally-owned controller that owns gesture state and evaluation.
  final LetterTracingController controller;

  /// The base color used as the top of the canvas's vertical sky gradient.
  ///
  /// The bottom of the gradient is a warm cream tone derived from this
  /// color, and the decorative sun-glow is tinted from it too. The default
  /// value `#E8F4FF` reproduces the Toddl-AR pastel garden look. Supplying
  /// a different color shifts the entire background palette while
  /// preserving the depth layering.
  final Color backgroundColor;

  @override
  State<LetterTracingCanvas> createState() => _LetterTracingCanvasState();
}

class _LetterTracingCanvasState extends State<LetterTracingCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Animation<double> _pulseScale;

  /// Tracks the last observed reduced-motion preference so
  /// [didChangeDependencies] only toggles the controller when the
  /// preference actually changes.
  bool? _reduceMotion;

  /// The `pointer` value of the single finger currently tracing, or `null`
  /// when no pointer is down. Events from other pointers are ignored.
  int? _activePointerId;

  /// The canvas size captured at [PointerDownEvent] time. Reused for every
  /// move of the same gesture so a mid-gesture re-layout cannot corrupt
  /// the normalized coordinates.
  Size? _activePointerCanvasSize;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
    _pulseScale = Tween<double>(
      begin: 1.0,
      end: 1.10,
    ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    widget.controller.addListener(_onControllerChanged);
    // NOTE: The pulse is intentionally NOT started in initState. Whether
    // animations are enabled depends on the ambient MediaQuery, which is
    // only available from `didChangeDependencies` onward. That method runs
    // before the first build and starts the pulse when reduced motion is
    // disabled, keeping the first rendered frame consistent with the
    // preference.
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _pulse.stop();
      _pulse.value = 0.0;
    } else {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LetterTracingCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    // The controller is externally owned. Do NOT dispose it here.
    widget.controller.removeListener(_onControllerChanged);
    _pulse.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(() {
      // The state object intentionally has no per-tick fields; setState
      // just forces the build method to run so the painter picks up the
      // controller's latest values.
    });
  }

  // ---------------------------------------------------------------------------
  // Pointer handling
  // ---------------------------------------------------------------------------

  void _handlePointerDown(PointerDownEvent event, Size size) {
    // Only track the first pointer. A second pointer while one is already
    // tracing is ignored — the child's active stroke stays intact.
    if (_activePointerId != null) return;

    _activePointerId = event.pointer;
    _activePointerCanvasSize = size;

    widget.controller.startStroke(
      localDx: event.localPosition.dx,
      localDy: event.localPosition.dy,
      canvasWidth: size.width,
      canvasHeight: size.height,
    );
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (_activePointerId != event.pointer) return;
    final Size? size = _activePointerCanvasSize;
    if (size == null) return;

    widget.controller.updateStroke(
      localDx: event.localPosition.dx,
      localDy: event.localPosition.dy,
      canvasWidth: size.width,
      canvasHeight: size.height,
    );
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (_activePointerId != event.pointer) return;
    _activePointerId = null;
    _activePointerCanvasSize = null;
    widget.controller.endStroke();
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (_activePointerId != event.pointer) return;
    _activePointerId = null;
    _activePointerCanvasSize = null;
    // The controller's public API exposes only `endStroke()` for closing
    // a gesture — there is no separate `cancelStroke()`. `endStroke()` is
    // idempotent and, per the controller's contract, safely closes the
    // current gesture without recording further points. Points already
    // accepted before the cancel remain in the controller's state so the
    // child does not lose progress, and the next touch starts a fresh
    // gesture. This is the closest available behavior to a "cancelled"
    // stroke without inventing controller methods.
    widget.controller.endStroke();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = constraints.biggest;
        final bool hasUsableSize =
            size.width.isFinite &&
                size.height.isFinite &&
                size.width > 0 &&
                size.height > 0;

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: hasUsableSize
              ? (PointerDownEvent event) => _handlePointerDown(event, size)
              : null,
          onPointerMove: hasUsableSize ? _handlePointerMove : null,
          onPointerUp: hasUsableSize ? _handlePointerUp : null,
          onPointerCancel: hasUsableSize ? _handlePointerCancel : null,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _pulseScale,
              builder: (BuildContext context, Widget? child) {
                return CustomPaint(
                  painter: _LetterTracingPainter(
                    letter: widget.letter,
                    evaluation: widget.controller.evaluation,
                    activeStrokeIndex: widget.controller.activeStrokeIndex,
                    completedStrokes: widget.controller.completedStrokes,
                    isStrokeInProgress: widget.controller.isStrokeInProgress,
                    letterIsValid:
                    widget.controller.isLetterValid &&
                        widget.letter.validate().isEmpty,
                    completedStrokeUserPoints: <List<NormalizedPoint>>[
                      for (int i = 0; i < widget.letter.strokes.length; i++)
                        widget.controller.userPointsForStroke(i),
                    ],
                    backgroundColor: widget.backgroundColor,
                    startDotPulse: _pulseScale.value,
                  ),
                  child: const SizedBox.expand(),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// Painter
// =============================================================================

/// Paints the tracing surface: refined pastel garden sky, smooth path
/// guides, a single pulsing green start dot, a filled blue chevron, and
/// layered green user-trace ink.
///
/// All geometry is expressed in the letter's normalized `[0, 1]²` space and
/// converted to canvas pixels using the incoming `Size`.
class _LetterTracingPainter extends CustomPainter {
  _LetterTracingPainter({
    required this.letter,
    required this.evaluation,
    required this.activeStrokeIndex,
    required this.completedStrokes,
    required this.isStrokeInProgress,
    required this.letterIsValid,
    required this.completedStrokeUserPoints,
    required this.backgroundColor,
    required this.startDotPulse,
  });

  final LetterDefinition letter;
  final LetterEvaluation evaluation;
  final int activeStrokeIndex;
  final int completedStrokes;
  final bool isStrokeInProgress;
  final bool letterIsValid;
  final List<List<NormalizedPoint>> completedStrokeUserPoints;

  /// The base color supplied by the caller. Used as the top of the vertical
  /// sky gradient and as the tint for the sun-glow. A warm cream endpoint
  /// for the gradient is derived from it so custom base colors still
  /// produce a matching two-tone background.
  final Color backgroundColor;

  /// Scale multiplier for the green start dot, driven by a lightweight
  /// pulsing animation. Values are typically in `[1.0, 1.10]`. When motion
  /// is disabled (accessibility), the value is `1.0`.
  final double startDotPulse;

  // ---------------------------------------------------------------------------
  // Palette — refined pastel garden.
  //
  // The base/background color is supplied by the caller (see
  // [backgroundColor]). The remaining colors are decorative layers over the
  // base: a warm cream gradient end, a golden sun glow, a soft green
  // meadow, and a gently deeper horizon accent. Guides, ink, and the start
  // dot are color-stable so the tracing cues stay legible against any
  // supplied base color.
  // ---------------------------------------------------------------------------
  static const Color _defaultBase = Color(0xFFE8F4FF);
  static const Color _gradientEndWarm = Color(0xFFFFF4E6);
  static const Color _sunGlowWarm = Color(0xFFFFF3C4);
  static const Color _meadowGreenSoft = Color(0xFFE4F3DF);
  static const Color _horizonGreen = Color(0xFFD9EEDB);
  static const Color _horizonGreenDeep = Color(0xFFC7E3CC);

  // Guides — cooler, slightly darker slate so both active and inactive
  // paths read cleanly against the pastel sky.
  static const Color _guideSlateInactive = Color(0xFFC4CDDD);
  static const Color _guideSlateActive = Color(0xFFA6B2C4);
  static const Color _guideActiveHighlight = Color(0x66FFFFFF);

  // Start dot — a deeper, more saturated leaf green for the main disk so it
  // pops against the pastel surface, with a lighter rim highlight.
  static const Color _startDotHalo = Color(0x3D4CAF50);
  static const Color _startDotRim = Color(0xFF81C784);
  static const Color _startDotOuter = Color(0xFF4CAF50);
  static const Color _startDotInner = Color(0xFF388E3C);

  // Chevron — a friendly blue with a subtle darker rim.
  static const Color _chevron = Color(0xFF5C9CF5);
  static const Color _chevronShadow = Color(0x335C9CF5);

  // Tracing ink — a coherent green scale for the active / completed /
  // defensive states, with a soft highlight layer on the active stroke.
  static const Color _inkShadow = Color(0xFF2F7D35);
  static const Color _inkCore = Color(0xFF4CAF50);
  static const Color _inkHighlight = Color(0x44FFFFFF);
  static const Color _inkCompleted = Color(0xFF5FBF6E);
  static const Color _inkDefensive = Color(0xFF2B3A55);

  static const Color _invalidText = Color(0xFF7A879C);

  /// Bottom stop of the sky gradient. When the caller has left
  /// [backgroundColor] at the default sky tone, this returns the original
  /// warm cream. Otherwise it blends the supplied color toward that same
  /// warm cream so the gradient remains "sky above → soft ground below"
  /// while still carrying the caller's tint through the whole background.
  Color get _gradientEnd {
    if (backgroundColor == _defaultBase) return _gradientEndWarm;
    return Color.lerp(backgroundColor, _gradientEndWarm, 0.55)!;
  }

  /// Sun-glow tint. When the caller uses the default base color, the glow
  /// matches the original warm golden tone. Otherwise it is the caller's
  /// color brightened toward white so the glow reads as light from the
  /// same palette as the sky, rather than a fixed golden blob.
  Color get _sunGlow {
    if (backgroundColor == _defaultBase) return _sunGlowWarm;
    return Color.lerp(backgroundColor, Colors.white, 0.55)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackground(canvas, size);

    if (size.width <= 0 || size.height <= 0) return;

    if (!letterIsValid) {
      _paintInvalidOverlay(canvas, size);
      return;
    }

    _paintGuides(canvas, size);
    _paintUserTraces(canvas, size);
  }

  // ---------------------------------------------------------------------------
  // Background
  //
  // Layered depth: sky gradient, sun glow, distant meadow band, and a soft
  // horizon arc. All elements are behind the letter and are drawn with
  // low-opacity colors so the letter remains the visual focus.
  // ---------------------------------------------------------------------------
  void _paintBackground(Canvas canvas, Size size) {
    // Vertical sky gradient: caller's base color at the top, tinted warm
    // cream at the bottom.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[backgroundColor, _gradientEnd],
        ).createShader(Offset.zero & size),
    );

    if (size.width <= 0 || size.height <= 0) return;

    // Soft sun-glow orb in the top-right corner, tinted from the caller's
    // base color.
    final Offset sunCenter = Offset(size.width * 0.85, size.height * 0.12);
    final double sunRadius = size.shortestSide * 0.42;
    final Color glow = _sunGlow;
    canvas.drawCircle(
      sunCenter,
      sunRadius,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            glow.withValues(alpha: 0.55),
            glow.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius)),
    );

    // Distant meadow band — a soft green strip near the bottom, suggesting
    // grass in the far distance. Kept low-contrast so it never competes
    // with the letter.
    final Path meadow = Path()
      ..moveTo(0, size.height * 0.80)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.76,
        size.width,
        size.height * 0.80,
      )
      ..lineTo(size.width, size.height * 0.88)
      ..lineTo(0, size.height * 0.88)
      ..close();
    canvas.drawPath(
      meadow,
      Paint()..color = _meadowGreenSoft.withValues(alpha: 0.55),
    );

    // Foreground horizon band at the bottom of the canvas.
    final Path horizon = Path()
      ..moveTo(0, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.84,
        size.width,
        size.height * 0.88,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      horizon,
      Paint()..color = _horizonGreen.withValues(alpha: 0.65),
    );

    // Very thin deeper horizon accent — a single soft arc that adds a
    // suggestion of depth without becoming a distracting decoration.
    final Path horizonAccent = Path()
      ..moveTo(size.width * 0.10, size.height * 0.93)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.895,
        size.width * 0.90,
        size.height * 0.93,
      );
    canvas.drawPath(
      horizonAccent,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = _horizonGreenDeep.withValues(alpha: 0.45),
    );
  }

  // ---------------------------------------------------------------------------
  // Guides
  // ---------------------------------------------------------------------------
  void _paintGuides(Canvas canvas, Size size) {
    for (int i = 0; i < letter.strokes.length; i++) {
      final LetterStroke stroke = letter.strokes[i];
      final bool isCompleted = i < completedStrokes;
      final bool isActive = !isCompleted && i == activeStrokeIndex;

      if (isCompleted) {
        // Completed strokes do not get a guide.
        continue;
      }

      final Path path = _pathForStroke(stroke, size);

      if (isActive) {
        // Active guide: a soft slate path with a subtle inner white
        // highlight to give a gentle dimensional feel. Slightly reduced
        // width compared to the previous version so the child's ink does
        // not get buried underneath a heavy guide.
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _guideSlateActive,
          strokeWidth: 10.0,
        );
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _guideActiveHighlight,
          strokeWidth: 3.5,
        );

        // Prominent pulsing green start dot at the true start point.
        final Offset start = _toOffset(stroke.startPoint, size);
        _paintStartDot(canvas, start, startDotPulse);

        // Filled blue chevron near the start, oriented by firstDirection.
        _paintDirectionArrow(canvas, stroke, start, size);
      } else {
        // Inactive guide: thin, smooth, muted slate.
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _guideSlateInactive,
          strokeWidth: 5.0,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // User traces
  // ---------------------------------------------------------------------------
  void _paintUserTraces(Canvas canvas, Size size) {
    for (int i = 0; i < completedStrokeUserPoints.length; i++) {
      final List<NormalizedPoint> points = completedStrokeUserPoints[i];
      if (points.isEmpty) continue;

      final bool isCompleted = i < completedStrokes;
      final bool isActive = !isCompleted && i == activeStrokeIndex;

      final Path path = _pathForPoints(points, size);

      if (isCompleted) {
        // Completed stroke: single solid green, clean. Width matches the
        // active stroke's core ink so the trace reads as a continuation,
        // not a thinner or thicker sibling.
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _inkCompleted,
          strokeWidth: 11.0,
        );
      } else if (isActive) {
        // Active in-progress: a controlled three-layer ink that reads as
        // smooth and deliberate rather than over-thick or messy. The
        // total footprint is slightly narrower than the previous version
        // so it does not visually overwhelm the guide path.
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _inkShadow,
          strokeWidth: 13.0,
        );
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _inkCore,
          strokeWidth: 10.0,
        );
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _inkHighlight,
          strokeWidth: 3.0,
        );
      } else {
        // Defensive: inactive-incomplete strokes with leftover points.
        _paintSmoothPath(
          canvas: canvas,
          path: path,
          color: _inkDefensive.withValues(alpha: 0.35),
          strokeWidth: 7.0,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Invalid overlay
  // ---------------------------------------------------------------------------
  void _paintInvalidOverlay(Canvas canvas, Size size) {
    final TextPainter tp = TextPainter(
      text: const TextSpan(
        text: 'This letter isn’t ready yet.',
        style: TextStyle(
          color: _invalidText,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: size.width * 0.8);

    final Offset origin = Offset(
      (size.width - tp.width) / 2,
      size.height - tp.height - 16,
    );
    tp.paint(canvas, origin);
  }

  // ---------------------------------------------------------------------------
  // Geometry helpers
  // ---------------------------------------------------------------------------
  Offset _toOffset(NormalizedPoint p, Size size) {
    return Offset(p.x * size.width, p.y * size.height);
  }

  Path _pathForPoints(List<NormalizedPoint> points, Size size) {
    final Path path = Path();
    if (points.isEmpty) return path;
    final Offset first = _toOffset(points.first, size);
    path.moveTo(first.dx, first.dy);
    for (int i = 1; i < points.length; i++) {
      final Offset next = _toOffset(points[i], size);
      path.lineTo(next.dx, next.dy);
    }
    return path;
  }

  Path _pathForStroke(LetterStroke stroke, Size size) {
    return _pathForPoints(stroke.points, size);
  }

  // ---------------------------------------------------------------------------
  // Smooth path helper
  // ---------------------------------------------------------------------------
  void _paintSmoothPath({
    required Canvas canvas,
    required Path path,
    required Color color,
    required double strokeWidth,
  }) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color
        ..strokeWidth = strokeWidth,
    );
  }

  // ---------------------------------------------------------------------------
  // Start dot, arrow
  // ---------------------------------------------------------------------------

  /// Draws the pulsing green start dot.
  ///
  /// Layers (outside-in):
  /// - Soft halo (scales with the pulse),
  /// - Light rim for extra contrast against the pastel sky,
  /// - Saturated outer disk,
  /// - Deeper inner disk,
  /// - Small white highlight up-left for a gentle 3D sheen.
  ///
  /// A [pulse] value of `1.0` disables the pulse (used for reduced motion).
  void _paintStartDot(Canvas canvas, Offset center, double pulse) {
    final double scale = pulse.clamp(1.0, 1.10);

    // Outer soft halo.
    canvas.drawCircle(center, 30.0 * scale, Paint()..color = _startDotHalo);
    // Light rim — lifts the dot off the pastel background.
    canvas.drawCircle(
      center,
      17.0 * scale,
      Paint()..color = _startDotRim.withValues(alpha: 0.9),
    );
    // Main saturated green dot.
    canvas.drawCircle(center, 15.0 * scale, Paint()..color = _startDotOuter);
    // Deeper inner disk for depth.
    canvas.drawCircle(center, 9.0 * scale, Paint()..color = _startDotInner);
    // Small white highlight offset up-left for a 3D sheen.
    canvas.drawCircle(
      center.translate(-4.0 * scale, -4.0 * scale),
      4.0 * scale,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  void _paintDirectionArrow(
      Canvas canvas,
      LetterStroke stroke,
      Offset start,
      Size size,
      ) {
    final NormalizedPoint dir = stroke.firstDirection;
    final double dx = dir.x * size.width;
    final double dy = dir.y * size.height;
    final double mag = _sqrt(dx * dx + dy * dy);
    if (mag <= 0) return;
    final Offset unit = Offset(dx / mag, dy / mag);

    // Place the chevron just past the start dot so it doesn't visually
    // collide with the pulsing green circle.
    const double chevronDistance = 48.0;
    final Offset chevronCenter = start + unit * chevronDistance;

    final Offset perpendicular = Offset(-unit.dy, unit.dx);
    const double chevronSize = 15.0;

    // Filled chevron: tip at the front, two wings trailing behind, with a
    // small notch cut into the back so the arrow reads as a clean arrow
    // shape at toddler-friendly sizes.
    final Offset tip = chevronCenter + unit * chevronSize;
    final Offset backMid = chevronCenter - unit * chevronSize * 0.15;
    final Offset wingLeft = backMid + perpendicular * chevronSize;
    final Offset wingRight = backMid - perpendicular * chevronSize;

    final Path chevron = Path();

    chevron.moveTo(tip.dx, tip.dy);
    chevron.lineTo(wingLeft.dx, wingLeft.dy);

    chevron.lineTo(
      backMid.dx + unit.dx * chevronSize * 0.35,
      backMid.dy + unit.dy * chevronSize * 0.35,
    );

    chevron.lineTo(
      backMid.dx - unit.dx * chevronSize * 0.35,
      backMid.dy - unit.dy * chevronSize * 0.35,
    );

    chevron.lineTo(wingRight.dx, wingRight.dy);
    chevron.close();

    // Soft drop shadow under the chevron for a subtle 3D lift.
    canvas.save();
    canvas.translate(0, 1.5);
    canvas.drawPath(chevron, Paint()..color = _chevronShadow);
    canvas.restore();

    // Solid chevron fill.
    canvas.drawPath(chevron, Paint()..color = _chevron);
  }

  static double _sqrt(double v) {
    if (v <= 0) return 0;
    double guess = v;
    for (int i = 0; i < 24; i++) {
      guess = 0.5 * (guess + v / guess);
    }
    return guess;
  }

  // ---------------------------------------------------------------------------
  // shouldRepaint
  //
  // Value-based comparison of the completed-stroke user points. The
  // controller hands the painter fresh `List.unmodifiable` wrappers on every
  // rebuild, so identity comparison would be unreliable for deciding
  // "repaint or not". Comparing list lengths first (cheap) and then the
  // element contents (NormalizedPoint overrides ==) is the correct and
  // still-cheap approach: it detects any new point the child has added and
  // will not skip a needed repaint.
  // ---------------------------------------------------------------------------
  @override
  bool shouldRepaint(covariant _LetterTracingPainter oldDelegate) {
    return !identical(oldDelegate.letter, letter) ||
        !identical(oldDelegate.evaluation, evaluation) ||
        oldDelegate.activeStrokeIndex != activeStrokeIndex ||
        oldDelegate.completedStrokes != completedStrokes ||
        oldDelegate.isStrokeInProgress != isStrokeInProgress ||
        oldDelegate.letterIsValid != letterIsValid ||
        !_completedUserPointsEqual(
          oldDelegate.completedStrokeUserPoints,
          completedStrokeUserPoints,
        ) ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.startDotPulse != startDotPulse;
  }

  bool _completedUserPointsEqual(
      List<List<NormalizedPoint>> a,
      List<List<NormalizedPoint>> b,
      ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!_pointsListEqual(a[i], b[i])) return false;
    }
    return true;
  }

  bool _pointsListEqual(List<NormalizedPoint> a, List<NormalizedPoint> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}