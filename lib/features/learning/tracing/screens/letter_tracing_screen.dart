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
/// a [LetterTracingCanvas], and displays a premium garden-adventure layout:
/// - A garden-themed top bar with a soft back button and screen title.
/// - A child profile header with avatar, greeting, age/level pills, and a
///   compact at-a-glance progress chip.
/// - A letter hint card with the letter's illustration and a short,
///   child-friendly instruction.
/// - The 1:1 tracing canvas as the visual centerpiece, framed in a soft
///   premium garden board.
/// - A feedback banner for the idle / retry / completed / unavailable states.
/// - A stroke progress strip and a large Reset button.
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

  // Soft garden accents used only as low-opacity decorative layers.
  static const Color _meadowSoft = Color(0xFFE4F3DF);
  static const Color _sunWarm = Color(0xFFFFF3C4);
  static const Color _leafSoft = Color(0xFFBFE4A8);

  // Existing project asset paths (already present in the app).
  static const String _appleAsset =
      'assets/images/tracing/english/a_apple.png';
  static const String _orchardBackgroundAsset =
      'assets/images/backgrounds/enchanted_orchard_bg.webp';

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
  int get _completedStrokes => _controller.completedStrokes;

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _skyTop,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Layer 0: enchanted orchard background image with a soft pastel
          // gradient wash painted over it for legibility.
          Positioned.fill(
            child: Image.asset(
              _orchardBackgroundAsset,
              fit: BoxFit.cover,
              errorBuilder: (
                  BuildContext context,
                  Object error,
                  StackTrace? stack,
                  ) {
                // If the background asset is ever unavailable, fall back to
                // the pure-gradient backdrop so the screen still looks
                // intentional. The content on top is unaffected.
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
          // Soft pastel wash on top of the image so the cards read cleanly.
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
          // Layer 1: the interactive content.
          SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool isWide = constraints.maxWidth >= 600;
                final double hp = isWide ? 28.0 : 18.0;
                final double vGapSmall = isWide ? 14.0 : 10.0;
                final double vGapLarge = isWide ? 18.0 : 14.0;
                return SingleChildScrollView(
                  // Gesture coordination: disabled while a stroke is being
                  // traced so the canvas's Listener receives every pointer
                  // event without the ancestor ScrollView also moving the
                  // page.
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
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top bar — soft back button + garden-themed screen title.
  // ---------------------------------------------------------------------------

  Widget _buildTopBar() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        // Soft white circular back button.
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
        // Title pill — light, soft, with a small leaf accent that makes the
        // header feel garden-inspired without needing a new asset.
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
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
  // Header — avatar, greeting, age/level pills, and a compact progress chip.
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
                        color: const Color(0xFFFFC79A)
                            .withValues(alpha: 0.4),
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
  // Letter hint card.
  //
  // For letter A, this shows the apple asset inside a soft pastel panel
  // (`a_apple.png`, an existing project asset). For other letters it shows a
  // gesture icon. Either way the letter is displayed as a chip and the
  // instruction text is short and child-friendly.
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
          // Illustration panel — apple for A, gesture icon otherwise.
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
              errorBuilder: (
                  BuildContext context,
                  Object error,
                  StackTrace? stack,
                  ) {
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
          // Letter chip + instruction text.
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
  // Tracing card — premium rounded garden board containing the canvas.
  //
  // The board is:
  //   - an outer gradient frame (soft cream → soft meadow),
  //   - an inner white panel,
  //   - a thin inner accent ring drawn by an `Ink`-free `DecoratedBox`,
  //   - the 1:1 canvas wrapped in `ClipRRect` + `AspectRatio`.
  //
  // The canvas receives every pointer event directly; the parent scroll
  // view's physics are disabled while `_controller.isStrokeInProgress`.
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
  // Feedback banner.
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
  // Stroke progress strip.
  // ---------------------------------------------------------------------------

  Widget _buildProgressStrip() {
    final int total = _totalStrokes;
    final int completed = _completedStrokes;
    final double fraction = (total <= 0)
        ? 0.0
        : (completed / total).clamp(0.0, 1.0).toDouble();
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
  // Controls row — Reset button.
  //
  // Uses `OutlinedButton.icon` so existing widget tests can find the button
  // through an `OutlinedButton` ancestor. Styling keeps the premium look:
  // white background, primary border, rounded corners, comfortable padding,
  // and a muted disabled state.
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
}

// =============================================================================
// Private helpers
// =============================================================================

enum _BannerState { notAvailable, gentleRetry, completed, idle }

/// Low-opacity garden backdrop used as a fallback when the orchard
/// background image cannot be loaded.
///
/// Layers:
/// 1. Three-stop vertical gradient (sky → mid → warm cream).
/// 2. A soft sun-glow orb in the top-right corner.
/// 3. A distant meadow band at the bottom.
///
/// The whole thing is wrapped in [IgnorePointer] so it cannot interfere with
/// any pointer event or tracing gesture.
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

/// Compact at-a-glance stroke progress chip shown inside the header.
///
/// This is a secondary indicator; the full progress strip below the tracing
/// board remains the primary progress display.
class _HeaderProgressChip extends StatelessWidget {
  const _HeaderProgressChip({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final double fraction = total <= 0
        ? 0.0
        : (done / total).clamp(0.0, 1.0).toDouble();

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

/// A single stroke-progress dot shown in the progress strip.
///
/// Filled green when the stroke is completed, soft outline when pending.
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
        color: completed
            ? _LetterTracingScreenState._successGreen
            : Colors.white,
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