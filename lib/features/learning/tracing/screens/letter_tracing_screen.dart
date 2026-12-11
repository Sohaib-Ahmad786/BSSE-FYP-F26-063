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
/// a [LetterTracingCanvas], and displays a premium 3D garden-adventure layout:
/// - A garden-themed top bar with a soft back button and screen title.
/// - A child profile header with avatar, greeting, age/level pills, and a
///   compact at-a-glance progress chip.
/// - An educational letter hint card ("A for Apple") with illustration.
/// - The 1:1 tracing canvas as the visual centerpiece, framed in a soft
///   premium 3D garden board.
/// - A feedback banner for idle / retry / completed / unavailable states.
/// - A stroke progress strip and a styled Reset button.
/// - An animated celebratory completion overlay modal featuring apple mascot
///   and golden stars upon completing the letter.
///
/// ## Gesture coordination with the parent scroll view
///
/// [LetterTracingCanvas] uses a raw [Listener] to observe pointer events
/// directly. A [Listener] does **not** participate in Flutter's gesture
/// arena, so the canvas always receives every pointer event regardless of
/// what an ancestor recognizer does. This is what makes tracing reliable
/// and independent of the surrounding widget tree.
///
/// Because the canvas does not claim the vertical drag in the gesture
/// arena, an ancestor [SingleChildScrollView] **will** still scroll the
/// page while the child's finger moves vertically during a stroke. The
/// fix is to disable scroll physics **while a stroke is in progress**:
///
/// ```dart
/// physics: _controller.isStrokeInProgress
///     ? const NeverScrollableScrollPhysics()
///     : const BouncingScrollPhysics(),
/// ```
///
/// [_onControllerChanged] calls `setState` on every accepted point and on
/// `startStroke` / `endStroke` notifications, so the scroll view's physics
/// are re-evaluated on the frame the gesture begins and on the frame it
/// ends.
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

  // Soft garden accents used only as low-opacity decorative layers.
  static const Color _meadowSoft = Color(0xFFE4F3DF);
  static const Color _sunWarm = Color(0xFFFFF3C4);
  static const Color _leafSoft = Color(0xFFBFE4A8);

  // Existing project asset paths (already present in the app).
  static const String _appleAsset =
      'assets/images/tracing/english/a_apple.png';
  static const String _orchardBackgroundAsset =
      'assets/images/backgrounds/enchanted_orchard_bg.webp';
  static const String _mascotAsset =
      'assets/images/tracing/characters/apple_mascot.png';
  static const String _starAsset =
      'assets/images/tracing/effects/golden_star.png';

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

  /// Controls whether the celebration modal overlay is visible.
  bool _showCelebrationOverlay = false;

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

    _definitionIsTraceable = structureOk && _controller.isLetterValid;

    _controller.addListener(_onControllerChanged);

    _previousEvaluation = _controller.evaluation;
    _previousIsStrokeInProgress = _controller.isStrokeInProgress;
    _hasCelebratedCompletion = false;
    _isShowingGentleRetry = false;
    _showCelebrationOverlay = false;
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
      _showCelebrationOverlay = true;
    }

    _previousEvaluation = current;
    _previousIsStrokeInProgress = isInProgress;
    if (mounted) setState(() {});
  }

  void _handleReset() {
    _controller.reset();
    _hasCelebratedCompletion = false;
    _isShowingGentleRetry = false;
    _showCelebrationOverlay = false;
    _previousEvaluation = _controller.evaluation;
    _previousIsStrokeInProgress = _controller.isStrokeInProgress;
    if (mounted) setState(() {});
  }

  void _dismissCelebrationOverlay() {
    if (mounted) {
      setState(() {
        _showCelebrationOverlay = false;
      });
    }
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
  int get _completedStrokes => _controller.completedStrokes;

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: _skyTop,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Layer 0: Enchanted orchard background image with a soft pastel
          // gradient wash.
          Positioned.fill(
            child: Image.asset(
              _orchardBackgroundAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) {
                return const _GardenBackdrop(
                  skyTop: _skyTop,
                  skyMid: _skyMid,
                  skyBottom: _skyBottom,
                  sunWarm: _sunWarm,
                  meadowSoft: _meadowSoft,
                );
              },
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Color(0x55E8F4FF),
                    Color(0x88F4F0FF),
                    Color(0xBBFFF4E6),
                  ],
                  stops: <double>[0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Layer 1: Main interactive content.
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool isWide = constraints.maxWidth >= 600;
                final double hp = isWide ? 28.0 : 18.0;
                final double vGapSmall = isWide ? 14.0 : 10.0;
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
                          _buildTopBar(),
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
          // Layer 2: Celebratory Completion Modal Overlay.
          if (_showCelebrationOverlay)
            _buildCelebrationOverlay(reduceMotion: reduceMotion),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top bar — back button + title pill.
  // ---------------------------------------------------------------------------

  Widget _buildTopBar() {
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
              width: 46,
              height: 46,
              child: Icon(Icons.arrow_back_rounded, size: 22, color: _ink),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _cardBorder.withValues(alpha: 0.9),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: _ink.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _leafSoft.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.local_florist_rounded,
                    size: 16,
                    color: _ink,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Trace '${widget.letter}'",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Child Profile Header Card.
  // ---------------------------------------------------------------------------

  Widget _buildHeader() {
    final String initial = _greetingName.characters.first.toUpperCase();
    final int total = _totalStrokes;
    final int done = _completedStrokes;
    final bool hasProgress = total > 0;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                label: 'Avatar for $_greetingName',
                child: Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        Color(0xFFFFE2A6),
                        Color(0xFFF8B0A6),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 2.5,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: const Color(0xFFFFC79A).withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 30,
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
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Let’s trace together, slowly and gently.',
                      style: TextStyle(
                        fontSize: 13,
                        color: _inkSoft,
                        height: 1.35,
                      ),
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
          if (hasProgress) ...<Widget>[
            const SizedBox(height: 14),
            _HeaderProgressChip(done: done, total: total),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Letter Hint Card ("A for Apple").
  // ---------------------------------------------------------------------------

  Widget _buildHintCard() {
    final bool isLetterA = widget.letter == 'A';
    final Color cardTint = isLetterA ? const Color(0xFFFFFAF0) : _card;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardTint,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _cardBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _ink.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isLetterA
                  ? const Color(0xFFFFF3D9)
                  : const Color(0xFFE8F4FF),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _cardBorder.withValues(alpha: 0.7),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: (isLetterA ? _sunWarm : _primary)
                      .withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: isLetterA
                ? Image.asset(
                    _appleAsset,
                    width: 80,
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) {
                      return const Icon(
                        Icons.local_florist_rounded,
                        size: 50,
                        color: _inkSoft,
                      );
                    },
                  )
                : const Icon(
                    Icons.gesture_rounded,
                    size: 46,
                    color: _primary,
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        widget.letter,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: _ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Trace this letter',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isLetterA
                      ? "This is an apple. Apple starts with 'A'."
                      : "Let's trace the letter '${widget.letter}'.",
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: _ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tracing Board — Outer 3D Garden Frame + Clean Inner Canvas.
  // ---------------------------------------------------------------------------

  Widget _buildTracingCard() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFF3D9),
            Color(0xFFD9EEDB),
            Color(0xFFE4F3DF),
          ],
        ),
        borderRadius: BorderRadius.circular(38),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _ink.withValues(alpha: 0.10),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: _cardBorder.withValues(alpha: 0.9),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F8FF),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: _primary.withValues(alpha: 0.15),
            ),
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
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Feedback Banner.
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
        borderRadius: BorderRadius.circular(26),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: background.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: foreground, size: 26),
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
  // Stroke Progress Strip.
  // ---------------------------------------------------------------------------

  Widget _buildProgressStrip() {
    final int total = _totalStrokes;
    final int completed = _completedStrokes;
    final double fraction =
        (total <= 0) ? 0.0 : (completed / total).clamp(0.0, 1.0).toDouble();
    final String label =
        total > 0 ? 'Stroke $completed of $total' : 'No strokes';

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _cardBorder),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: _ink.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.timeline_rounded,
                  size: 18,
                  color: _primary,
                ),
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
            if (total > 0)
              Row(
                children: <Widget>[
                  for (int i = 0; i < total; i++) ...<Widget>[
                    _StrokeDot(completed: i < completed),
                    if (i != total - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: _progressTrack,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  _successGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Controls Row — Reset Button.
  // ---------------------------------------------------------------------------

  Widget _buildControlsRow() {
    final bool enabled = _definitionIsTraceable;
    return SizedBox(
      height: 60,
      child: OutlinedButton.icon(
        onPressed: enabled ? _handleReset : null,
        icon: const Icon(Icons.refresh_rounded, size: 22),
        label: const Text(
          'Reset',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: enabled ? _card : _card.withValues(alpha: 0.6),
          foregroundColor: enabled ? _primary : _inkSoft,
          side: BorderSide(
            color: enabled ? _primary : _inkSoft.withValues(alpha: 0.4),
            width: 1.75,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Celebration Overlay Modal.
  // ---------------------------------------------------------------------------

  Widget _buildCelebrationOverlay({required bool reduceMotion}) {
    return Stack(
      children: <Widget>[
        // Soft backdrop scrim. Wrapped in IgnorePointer so taps outside the
        // card (e.g. hitting the Reset button in widget tests or on screen)
        // pass through to underlying controls seamlessly.
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              color: Colors.black.withValues(alpha: 0.40),
            ),
          ),
        ),
        // Interactive celebration reward card centered on screen.
        Align(
          alignment: const Alignment(0, -0.1),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(color: const Color(0xFFFFE2A6), width: 3),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: _ink.withValues(alpha: 0.25),
                      blurRadius: 36,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Golden Stars Row.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        for (int i = 0; i < 3; i++) ...<Widget>[
                          Container(
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3D9),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Image.asset(
                              _starAsset,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stack) =>
                                  const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFC107),
                                size: 32,
                              ),
                            ),
                          ),
                          if (i < 2) const SizedBox(width: 12),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Apple Mascot Badge.
                    Container(
                      width: 104,
                      height: 104,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3D9),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFFFFE2A6), width: 3),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: const Color(0xFFFFC79A)
                                .withValues(alpha: 0.4),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        _mascotAsset,
                        width: 84,
                        height: 84,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stack) => const Icon(
                          Icons.celebration_rounded,
                          size: 56,
                          color: _successGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Amazing!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'You traced Letter ${widget.letter} perfectly!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _inkSoft,
                      ),
                    ),
                    const SizedBox(height: 22),
                    // Action Buttons.
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              onPressed: _handleReset,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _primary,
                                side: const BorderSide(
                                    color: _primary, width: 2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text(
                                'Trace Again',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () {
                                _dismissCelebrationOverlay();
                                Navigator.maybePop(context);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _successGreen,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text(
                                'Done',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Private Helpers
// =============================================================================

enum _BannerState { notAvailable, gentleRetry, completed, idle }

class _GardenBackdrop extends StatelessWidget {
  const _GardenBackdrop({
    required this.skyTop,
    required this.skyMid,
    required this.skyBottom,
    required this.sunWarm,
    required this.meadowSoft,
  });

  final Color skyTop;
  final Color skyMid;
  final Color skyBottom;
  final Color sunWarm;
  final Color meadowSoft;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[skyTop, skyMid, skyBottom],
                stops: const <double>[0.0, 0.55, 1.0],
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0.85, -0.85),
            child: FractionallySizedBox(
              widthFactor: 0.6,
              heightFactor: 0.6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      sunWarm.withValues(alpha: 0.55),
                      sunWarm.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: 0.22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      meadowSoft.withValues(alpha: 0.0),
                      meadowSoft.withValues(alpha: 0.65),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderProgressChip extends StatelessWidget {
  const _HeaderProgressChip({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final double fraction =
        total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F4FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.stars_rounded,
            size: 18,
            color: _LetterTracingScreenState._successGreen,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.8),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  _LetterTracingScreenState._successGreen,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$done/$total',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _LetterTracingScreenState._ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _StrokeDot extends StatelessWidget {
  const _StrokeDot({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color:
            completed ? _LetterTracingScreenState._successGreen : Colors.white,
        border: Border.all(
          color: completed
              ? _LetterTracingScreenState._successGreen
              : const Color(0xFFE1EAF5),
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: completed
          ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
          : null,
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
