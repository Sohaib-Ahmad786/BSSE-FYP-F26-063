// lib/features/learning/tracing/screens/letter_tracing_screen.dart

import 'package:flutter/material.dart';

import '../../models/child_profile.dart';
import '../engine/letter_tracing_controller.dart';
import '../engine/tracing_evaluator.dart';
import '../models/letter_stroke.dart';
import '../widgets/letter_tracing_canvas.dart';

/// Toddl-AR letter tracing screen for a single uppercase letter.
///
/// Owns one [LetterTracingController] for its entire lifetime, wires it to
/// a [LetterTracingCanvas], and displays:
/// - A personalized header (name, age, level) in a rounded card.
/// - A hint card (apple for A, generic instruction for other letters).
/// - The 1:1 tracing canvas inside a white rounded card.
/// - A feedback banner with stroke progress, plus a compact progress strip.
/// - A Reset button below the canvas.
///
/// ## Gesture coordination with the parent scroll view
///
/// [LetterTracingCanvas] uses a raw [Listener] to observe pointer events
/// directly. A [Listener] does **not** participate in Flutter's gesture
/// arena, so the canvas always receives every pointer event regardless of
/// what an ancestor recognizer does. This is what makes tracing reliable
/// and independent of the surrounding widget tree.
///
/// However, because the canvas does not claim the vertical drag in the
/// gesture arena, an ancestor [SingleChildScrollView] **will** still scroll
/// the page while the child's finger moves vertically during a stroke —
/// producing the confusing effect of tracing and scrolling at the same
/// time.
///
/// The correct fix is to disable scroll physics **while a stroke is in
/// progress**:
///
/// ```dart
/// physics: _controller.isStrokeInProgress
///     ? const NeverScrollableScrollPhysics()
///     : const BouncingScrollPhysics(),
/// ```
///
/// Because [_onControllerChanged] calls `setState` on every accepted point
/// and on `startStroke` / `endStroke` notifications, the scroll view's
/// physics are re-evaluated on the frame the gesture begins and on the
/// frame it ends. While the child is tracing, the page cannot scroll at
/// all; the pointer events are exclusively consumed by the canvas's
/// [Listener]. When the finger lifts, physics return to normal and the
/// child (or their parent) can scroll the rest of the screen.
///
/// Gestures that begin *outside* the canvas (on the header, banner, or
/// controls) are unaffected: `isStrokeInProgress` is `false`, so the scroll
/// view behaves normally.
///
/// ## Controller ownership
///
/// The screen constructs the controller in [initState], attaches a
/// listener, and disposes it in [dispose]. The canvas receives the
/// controller as a parameter and never disposes it.
///
/// ## Letter reachability
///
/// The screen reads the letter geometry from [kLetterDefinitions] using
/// [letter]. If the letter is missing or its definition fails structural
/// validation, the screen still constructs a valid but inert controller
/// and renders a "not available" state. It never throws for a missing or
/// invalid letter.
///
/// ## Scope
///
/// This screen does **not** save progress, does not speak (TTS is
/// deferred to a later stage), and does not navigate. Navigation to this
/// screen is handled by `main.dart`'s letter-selection dispatch.
class LetterTracingScreen extends StatefulWidget {
  const LetterTracingScreen({
    super.key,
    required this.child,
    required this.letter,
  });

  /// The currently selected child. Used for the personalized header.
  final ChildProfile child;

  /// The uppercase letter to trace. Must be a key in [kLetterDefinitions]
  /// for tracing to be meaningful; otherwise the screen renders a
  /// "not available" state and never crashes.
  final String letter;

  @override
  State<LetterTracingScreen> createState() => _LetterTracingScreenState();
}

class _LetterTracingScreenState extends State<LetterTracingScreen> {
  // ---------------------------------------------------------------------------
  // Palette — pastel garden, matching the canvas painter.
  // ---------------------------------------------------------------------------
  static const Color _skyTop = Color(0xFFE8F4FF);
  static const Color _skyMid = Color(0xFFF4F0FF);
  static const Color _skyBottom = Color(0xFFFFF4E6);
  static const Color _card = Colors.white;
  static const Color _cardBorder = Color(0xFFE1EAF5);
  static const Color _ink = Color(0xFF2B3A55);
  static const Color _inkSoft = Color(0xFF7A879C);
  static const Color _primary = Color(0xFF5C9CF5);
  static const Color _successGreen = Color(0xFF5FBF6E);
  static const Color _retryAmber = Color(0xFFF3C077);
  static const Color _progressTrack = Color(0xFFE1EAF5);

  // ---------------------------------------------------------------------------
  // Lifecycle-owned state
  // ---------------------------------------------------------------------------
  late final LetterDefinition _definition;
  late final LetterTracingController _controller;
  late final bool _definitionIsTraceable;

  LetterEvaluation? _previousEvaluation;
  bool _previousIsStrokeInProgress = false;
  bool _hasCelebratedCompletion = false;
  bool _isShowingGentleRetry = false;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();

    final LetterDefinition? registered = kLetterDefinitions[widget.letter];
    final bool structureOk =
        registered != null && registered.validate().isEmpty;

    _definition = structureOk
        ? registered
        : const LetterDefinition(letter: 'A', strokes: <LetterStroke>[]);

    _controller = LetterTracingController(letter: _definition);

    // Final traceability state combines structural validation with the
    // controller's additional coordinate-bound check (which rejects
    // finite-but-out-of-bounds coordinates that LetterDefinition.validate()
    // intentionally permits).
    _definitionIsTraceable = structureOk && _controller.isLetterValid;

    _controller.addListener(_onControllerChanged);

    _previousEvaluation = _controller.evaluation;
    _previousIsStrokeInProgress = _controller.isStrokeInProgress;
    _hasCelebratedCompletion = false;
    _isShowingGentleRetry = false;
  }

  @override
  void didUpdateWidget(covariant LetterTracingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(
      oldWidget.letter == widget.letter,
      'LetterTracingScreen does not support changing `letter` after '
      'construction. Push a new screen instead.',
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Controller notification handling
  // ---------------------------------------------------------------------------

  void _onControllerChanged() {
    if (!mounted) return;

    final LetterEvaluation? previous = _previousEvaluation;
    final LetterEvaluation current = _controller.evaluation;

    final bool wasInProgress = _previousIsStrokeInProgress;
    final bool isInProgress = _controller.isStrokeInProgress;
    final bool justLifted = wasInProgress && !isInProgress;

    if (justLifted && !_isShowingGentleRetry) {
      final int active = _controller.activeStrokeIndex;
      if (active >= 0 && active < current.strokeEvaluations.length) {
        final StrokeEvaluation strokeEval = current.strokeEvaluations[active];
        if (strokeEval.strayFraction > 0.5 && !strokeEval.isComplete) {
          _isShowingGentleRetry = true;
        }
      }
    }

    if (!wasInProgress && isInProgress) {
      _isShowingGentleRetry = false;
    }

    final bool wasComplete = previous?.isComplete ?? false;
    final bool isComplete = current.isComplete;
    final bool justCompleted = isComplete && !wasComplete;

    if (justCompleted && !_hasCelebratedCompletion) {
      _hasCelebratedCompletion = true;
      _isShowingGentleRetry = false;
    }

    _previousEvaluation = current;
    _previousIsStrokeInProgress = isInProgress;
    if (mounted) setState(() {});
  }

  void _handleReset() {
    _controller.reset();
    _hasCelebratedCompletion = false;
    _isShowingGentleRetry = false;
    _previousEvaluation = _controller.evaluation;
    _previousIsStrokeInProgress = _controller.isStrokeInProgress;
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------------------
  // Derived state
  // ---------------------------------------------------------------------------

  String get _greetingName {
    final String raw = widget.child.displayName.trim();
    return raw.isEmpty ? 'Little Learner' : raw;
  }

  String _levelDescription(LearningLevel level) {
    switch (level) {
      case LearningLevel.levelOne:
        return 'Level 1 (Ages 2–3)';
      case LearningLevel.levelTwo:
        return 'Level 2 (Age 4)';
      case LearningLevel.levelThree:
        return 'Level 3 (Age 5)';
    }
  }

  _BannerState _currentBannerState() {
    if (!_definitionIsTraceable) return _BannerState.notAvailable;
    if (_isShowingGentleRetry) return _BannerState.gentleRetry;
    if (_hasCelebratedCompletion) return _BannerState.completed;
    if (_controller.isLetterComplete) return _BannerState.completed;
    return _BannerState.idle;
  }

  int get _totalStrokes => _controller.evaluation.strokeEvaluations.length;

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _skyTop,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[_skyTop, _skyMid, _skyBottom],
            stops: <double>[0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool isWide = constraints.maxWidth >= 600;
              final double hp = isWide ? 28.0 : 18.0;
              final double vGapSmall = isWide ? 14.0 : 12.0;
              final double vGapLarge = isWide ? 18.0 : 14.0;
              return SingleChildScrollView(
                physics: _controller.isStrokeInProgress
                    ? const NeverScrollableScrollPhysics()
                    : const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(hp, 12, hp, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _TopBar(title: "Trace '${widget.letter}'", ink: _ink),
                        SizedBox(height: vGapSmall),
                        _buildHeader(),
                        SizedBox(height: vGapLarge),
                        _buildHintCard(),
                        SizedBox(height: vGapSmall),
                        _buildTracingCard(),
                        SizedBox(height: vGapLarge),
                        _buildFeedbackBanner(),
                        SizedBox(height: vGapLarge),
                        _buildProgressStrip(),
                        SizedBox(height: vGapLarge),
                        _buildControlsRow(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Header
  // ---------------------------------------------------------------------------

  Widget _buildHeader() {
    final String initial = _greetingName.characters.first.toUpperCase();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _cardBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _ink.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            label: 'Avatar for $_greetingName',
            child: Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[Color(0xFFFFE2A6), Color(0xFFF8B0A6)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.7),
                  width: 2,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFFFFC79A).withValues(alpha: 0.4),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Hi, $_greetingName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Let’s trace together, slowly and gently.',
                  style: TextStyle(fontSize: 13, color: _inkSoft),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    _Pill(
                      icon: Icons.cake_rounded,
                      label: 'Age ${widget.child.ageInYears}',
                      color: const Color(0xFFB8E6C8),
                      ink: _ink,
                    ),
                    _Pill(
                      icon: Icons.school_rounded,
                      label: _levelDescription(widget.child.learningLevel),
                      color: const Color(0xFFCFC3F2),
                      ink: _ink,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Hint card — apple for A, generic for other letters
  // ---------------------------------------------------------------------------

  Widget _buildHintCard() {
    final bool isLetterA = widget.letter == 'A';
    final Color cardTint = isLetterA ? const Color(0xFFFFFAF0) : _card;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardTint,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _cardBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _ink.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: isLetterA
          ? Row(
              children: <Widget>[
                Image.asset(
                  'assets/images/tracing/english/a_apple.png',
                  width: 80,
                  height: 80,
                  fit: BoxFit.contain,
                  errorBuilder:
                      (BuildContext context, Object error, StackTrace? stack) {
                        return const SizedBox(
                          width: 80,
                          height: 80,
                          child: Icon(
                            Icons.local_florist_rounded,
                            size: 48,
                            color: _inkSoft,
                          ),
                        );
                      },
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    "This is an apple. Apple starts with 'A'.",
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: _ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: <Widget>[
                Container(
                  width: 80,
                  height: 80,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F4FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.gesture_rounded,
                    size: 40,
                    color: _primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    "Let's trace the letter '${widget.letter}'.",
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: _ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tracing card — the canvas sits inside a white rounded card.
  //
  // No wrapper `GestureDetector` here. The canvas's own `Listener` receives
  // pointer events directly, and the parent `SingleChildScrollView`'s
  // physics are disabled while `_controller.isStrokeInProgress` is `true`
  // (see build()). That is what prevents the scroll view from moving the
  // page during a stroke.
  // ---------------------------------------------------------------------------

  Widget _buildTracingCard() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _cardBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _ink.withValues(alpha: 0.07),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 1,
          child: LetterTracingCanvas(
            letter: _definition,
            controller: _controller,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Feedback banner
  // ---------------------------------------------------------------------------

  Widget _buildFeedbackBanner() {
    final _BannerState state = _currentBannerState();

    final Color background;
    final Color foreground;
    final IconData icon;
    final String title;
    final String? subtitle;

    switch (state) {
      case _BannerState.notAvailable:
        background = _inkSoft.withValues(alpha: 0.15);
        foreground = _inkSoft;
        icon = Icons.info_outline_rounded;
        title = "This letter isn't available yet.";
        subtitle = null;
        break;
      case _BannerState.gentleRetry:
        background = _retryAmber;
        foreground = Colors.white;
        icon = Icons.favorite_rounded;
        title = 'Almost! Try again slowly.';
        subtitle = 'Touch the green dot to begin.';
        break;
      case _BannerState.completed:
        background = _successGreen;
        foreground = Colors.white;
        icon = Icons.celebration_rounded;
        title = 'Great job! You traced ${widget.letter}!';
        subtitle = 'Tap Reset to try it again.';
        break;
      case _BannerState.idle:
        background = const Color(0xFFE8F4FF);
        foreground = _ink;
        icon = Icons.touch_app_rounded;
        title = 'Start at the green dot and follow the path.';
        subtitle = null;
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: foreground, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    height: 1.3,
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: foreground.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Stroke progress strip — a real, truthful indicator derived from the
  // controller's `completedStrokes` and the evaluator's
  // `strokeEvaluations.length`. NOT an accuracy percentage.
  // ---------------------------------------------------------------------------

  Widget _buildProgressStrip() {
    final int total = _totalStrokes;
    final int completed = _controller.completedStrokes;
    final double fraction = (total <= 0)
        ? 0.0
        : (completed / total).clamp(0.0, 1.0).toDouble();
    final String label = total > 0
        ? 'Stroke $completed of $total'
        : 'No strokes';

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.timeline_rounded, size: 18, color: _primary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: _progressTrack,
                valueColor: const AlwaysStoppedAnimation<Color>(_successGreen),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Controls row — Reset button only.
  //
  // A sound toggle is intentionally NOT included in this iteration. TTS is
  // deferred to a later stage, and a visual-only sound button with no
  // behavior would be misleading for the child. When TTS is wired, the
  // button can be added here alongside Reset.
  // ---------------------------------------------------------------------------

  Widget _buildControlsRow() {
    final bool enabled = _definitionIsTraceable;
    return SizedBox(
      height: 56,
      child: OutlinedButton.icon(
        onPressed: enabled ? _handleReset : null,
        icon: const Icon(Icons.refresh_rounded, size: 22),
        label: const Text(
          'Reset',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: _card,
          foregroundColor: _primary,
          side: BorderSide(
            color: enabled ? _primary : _inkSoft.withValues(alpha: 0.4),
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 0,
        ),
      ),
    );
  }
}

// =============================================================================
// Private helpers
// =============================================================================

enum _BannerState { notAvailable, gentleRetry, completed, idle }

/// Compact top bar that replaces the default [AppBar] so the screen can
/// render its pastel gradient behind a transparent header area.
///
/// The bar presents:
/// - A circular back button on the leading side, calling
///   [Navigator.maybePop] when tapped. Safe to invoke even if the screen
///   was pushed as the root route (maybePop returns false and does
///   nothing).
/// - The screen title, aligned next to the back button.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.ink});

  final String title;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.maybePop(context),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 22,
                color: Color(0xFF2B3A55),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.color,
    required this.ink,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: ink),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}
