// lib/features/learning/tracing/engine/letter_tracing_controller.dart

import 'package:flutter/foundation.dart';

import '../models/letter_stroke.dart';
import 'tracing_evaluator.dart'
    show evaluateLetter, LetterEvaluation, kMaxTargetCoordinateMagnitude;

/// Default normalized tolerance used when the caller does not override it.
///
/// Expressed in normalized units (fraction of the letter area's side).
/// Roughly the width of a toddler's fingertip on a typical phone — around
/// 20 logical pixels on a 350-pixel letter area.
const double kDefaultToleranceNormalized = 0.06;

/// Stateful controller that drives a single letter-tracing session.
///
/// The controller owns:
/// - The immutable snapshot of the [LetterDefinition] it traces.
/// - Per-stroke user-point lists (one per stroke, in stroke order).
/// - Gesture state (whether a finger is down, which stroke it is locked to,
///   and whether that locked stroke has completed).
/// - The most recent [LetterEvaluation] produced by the pure evaluator.
///
/// The controller does **not** paint anything, own gesture detection, play
/// audio, save progress, or observe layout. It is designed to be used by a
/// canvas widget (Stage 2B) that feeds it pixel coordinates and canvas
/// dimensions on gesture callbacks, and rebuilds in response to
/// [notifyListeners].
///
/// ## Snapshot invariance
///
/// `LetterDefinition.strokes` and `LetterStroke.points` are `final List`s,
/// which do **not** prevent element-level mutation. To keep [isLetterValid]
/// and the traced strokes consistent for the controller's entire lifetime,
/// the constructor takes a deep immutable snapshot of the supplied letter
/// (copying every stroke's points list into an unmodifiable list, and the
/// strokes list into an unmodifiable list) and reads exclusively from that
/// snapshot. Caller mutations to the original letter after construction
/// cannot affect this controller.
///
/// ## Invalid letters
///
/// If the supplied [LetterDefinition] fails either structural validation
/// (`LetterDefinition.validate()`) or the evaluator's target-coordinate
/// bound ([kMaxTargetCoordinateMagnitude]), the controller is constructed
/// successfully but is **inert**: [isLetterValid] is `false`, and
/// [startStroke] / [updateStroke] are no-ops. [endStroke] and [reset] are
/// also safe no-ops. No method throws.
class LetterTracingController extends ChangeNotifier {
  /// Creates a controller for a single letter tracing session.
  ///
  /// [letter] is snapshotted into an immutable, controller-owned copy.
  /// [toleranceNormalized] is forwarded to [evaluateLetter] on every
  /// evaluation; it is in normalized units.
  LetterTracingController({
    required LetterDefinition letter,
    this._toleranceNormalized = kDefaultToleranceNormalized,
  }) : _snapshot = _snapshotLetter(letter) {
    _userPointsPerStroke = List<List<NormalizedPoint>>.generate(
      _snapshot.strokes.length,
      (_) => <NormalizedPoint>[],
      growable: false,
    );

    _letterIsValid = _computeLetterIsValid(_snapshot);

    _evaluation = evaluateLetter(
      letter: _snapshot,
      userPointsPerStroke: _userPointsPerStroke,
      tolerance: _toleranceNormalized,
    );
  }
  // ---------------------------------------------------------------------------
  // Immutable letter snapshot
  // ---------------------------------------------------------------------------

  /// Controller-owned, immutable copy of the supplied [LetterDefinition].
  ///
  /// Every validity check, every evaluation, and every stroke-point read
  /// goes through this snapshot. The caller's original letter is never read
  /// after the constructor returns.
  final LetterDefinition _snapshot;

  /// Normalized tolerance forwarded to [evaluateLetter] on every evaluation.
  final double _toleranceNormalized;

  // ---------------------------------------------------------------------------
  // Session state
  // ---------------------------------------------------------------------------

  /// One list per stroke, in stroke order. Sized to `_snapshot.strokes.length`
  /// at construction and never resized.
  ///
  /// The inner lists are the controller's own mutable working lists (each
  /// `add` during a gesture appends to the appropriate list). They are never
  /// exposed directly — public getters return `List.unmodifiable(...)` views.
  late final List<List<NormalizedPoint>> _userPointsPerStroke;

  /// True when a gesture is currently active (between [startStroke] and
  /// [endStroke]).
  bool _strokeInProgress = false;

  /// The stroke index the current gesture is locked to.
  ///
  /// Set once in [startStroke] after validation succeeds, cleared in
  /// [endStroke] and [reset]. This lock is what prevents a gesture from
  /// spilling onto the next stroke if the locked one completes mid-gesture.
  int? _gestureStrokeIndex;

  /// True once the locked stroke completes during the current gesture.
  ///
  /// While this is `true`, [updateStroke] discards all further points until
  /// [endStroke] clears it. This protects the already-completed stroke from
  /// having extra points appended that might regress its evaluation.
  bool _gestureStrokeCompleted = false;

  /// Whether the snapshotted letter is traceable.
  ///
  /// Computed once from `_snapshot` in the constructor. See
  /// [_computeLetterIsValid] for the exact conditions.
  late final bool _letterIsValid;

  /// Latest evaluation produced by [evaluateLetter]. Never null after
  /// construction. Always consistent with `_snapshot` and
  /// `_userPointsPerStroke`.
  late LetterEvaluation _evaluation;

  // ---------------------------------------------------------------------------
  // Public getters
  // ---------------------------------------------------------------------------

  /// True iff the snapshotted letter passed structural validation and the
  /// evaluator's target-coordinate bound.
  ///
  /// When `false`, the controller is inert — all tracing methods are no-ops
  /// and the letter will never complete. The canvas should show a graceful
  /// "letter not available" state rather than an interactive tracing surface.
  bool get isLetterValid => _letterIsValid;

  /// The most recent evaluation result. Never null.
  LetterEvaluation get evaluation => _evaluation;

  /// The stroke the child should currently be tracing.
  ///
  /// Mirrors `evaluation.activeStrokeIndex`. While a gesture is in progress,
  /// this is **not** necessarily the gesture's locked stroke — use
  /// [activeStrokeUserPoints] for the currently-drawn stroke's points.
  int get activeStrokeIndex => _evaluation.activeStrokeIndex;

  /// How many strokes are complete, in order. Mirrors
  /// `evaluation.completedStrokes`.
  int get completedStrokes => _evaluation.completedStrokes;

  /// Whether the full letter is complete. Mirrors `evaluation.isComplete`.
  bool get isLetterComplete => _evaluation.isComplete;

  /// Whether a gesture is currently in progress.
  bool get isStrokeInProgress => _strokeInProgress;

  /// Unmodifiable view of the points for the stroke the canvas should
  /// currently display as "active".
  ///
  /// - While a gesture is active: the locked stroke's points (so the canvas
  ///   can paint the live traced path even if the evaluator's
  ///   `activeStrokeIndex` has advanced past the locked stroke mid-gesture).
  /// - While no gesture is active: the evaluator's `activeStrokeIndex`
  ///   stroke's points (so the canvas can highlight the next stroke to trace).
  /// - When the letter is complete or no stroke index is valid:
  ///   `const <NormalizedPoint>[]`.
  List<NormalizedPoint> get activeStrokeUserPoints {
    final int index = _gestureStrokeIndex ?? _evaluation.activeStrokeIndex;
    if (index < 0 || index >= _userPointsPerStroke.length) {
      return const <NormalizedPoint>[];
    }
    return List<NormalizedPoint>.unmodifiable(_userPointsPerStroke[index]);
  }

  /// Unmodifiable view of the points for stroke [index].
  ///
  /// Returns `const <NormalizedPoint>[]` when [index] is out of range.
  List<NormalizedPoint> userPointsForStroke(int index) {
    if (index < 0 || index >= _userPointsPerStroke.length) {
      return const <NormalizedPoint>[];
    }
    return List<NormalizedPoint>.unmodifiable(_userPointsPerStroke[index]);
  }

  // ---------------------------------------------------------------------------
  // Gesture lifecycle
  // ---------------------------------------------------------------------------

  /// Begins a new gesture at the given local canvas coordinates.
  ///
  /// If the letter is invalid, the letter is already complete, a gesture is
  /// already in progress, or any argument is invalid, this method is a
  /// no-op and does not notify listeners.
  ///
  /// On success:
  /// - Locks the gesture to `evaluation.activeStrokeIndex`.
  /// - Appends the normalized starting point to that stroke.
  /// - Re-evaluates and notifies listeners.
  void startStroke({
    required double localDx,
    required double localDy,
    required double canvasWidth,
    required double canvasHeight,
  }) {
    if (!_letterIsValid) return;
    if (_evaluation.isComplete) return;
    if (_strokeInProgress) return;

    final int targetIndex = _evaluation.activeStrokeIndex;
    if (targetIndex < 0 || targetIndex >= _userPointsPerStroke.length) return;

    final NormalizedPoint? point = _normalizeAndValidate(
      localDx: localDx,
      localDy: localDy,
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
    );
    if (point == null) return;

    _strokeInProgress = true;
    _gestureStrokeIndex = targetIndex;
    _gestureStrokeCompleted = false;
    _userPointsPerStroke[targetIndex].add(point);

    _recomputeAndNotify();
  }

  /// Appends a point to the gesture's locked stroke.
  ///
  /// No-op if:
  /// - The letter is invalid.
  /// - No gesture is in progress.
  /// - The gesture's locked stroke has already completed (post-completion
  ///   points are discarded).
  /// - The canvas dimensions or coordinates are invalid or out of bounds.
  ///
  /// Any successful append notifies listeners, **even if the evaluator's
  /// scores do not change** — the canvas needs to repaint the newly-traced
  /// segment.
  void updateStroke({
    required double localDx,
    required double localDy,
    required double canvasWidth,
    required double canvasHeight,
  }) {
    if (!_letterIsValid) return;
    if (!_strokeInProgress) return;
    if (_gestureStrokeCompleted) return;

    final int? locked = _gestureStrokeIndex;
    if (locked == null || locked < 0 || locked >= _userPointsPerStroke.length) {
      return;
    }

    final NormalizedPoint? point = _normalizeAndValidate(
      localDx: localDx,
      localDy: localDy,
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
    );
    if (point == null) return;

    _userPointsPerStroke[locked].add(point);
    _recomputeAndNotify();
  }

  /// Ends the current gesture.
  ///
  /// Notifies listeners if a gesture was active (because
  /// [isStrokeInProgress] flips from `true` to `false`). No-op otherwise.
  ///
  /// Does not advance the evaluator's active stroke; completion is an
  /// evaluator property, not a gesture-end side effect.
  void endStroke() {
    if (!_strokeInProgress && _gestureStrokeIndex == null) {
      return;
    }
    _strokeInProgress = false;
    _gestureStrokeIndex = null;
    _gestureStrokeCompleted = false;
    notifyListeners();
  }

  /// Clears all session state and re-evaluates against empty point lists.
  ///
  /// Notifies listeners only if something was actually cleared.
  void reset() {
    final bool hadAnyPoints = _userPointsPerStroke.any(
      (List<NormalizedPoint> list) => list.isNotEmpty,
    );
    final bool hadGesture =
        _strokeInProgress ||
        _gestureStrokeIndex != null ||
        _gestureStrokeCompleted;

    if (!hadAnyPoints && !hadGesture) {
      return;
    }

    for (final List<NormalizedPoint> list in _userPointsPerStroke) {
      list.clear();
    }
    _strokeInProgress = false;
    _gestureStrokeIndex = null;
    _gestureStrokeCompleted = false;

    _recomputeAndNotify();
  }

  // ---------------------------------------------------------------------------
  // Internal evaluation
  // ---------------------------------------------------------------------------

  /// Re-evaluates the current state, updates the gesture-completion flag,
  /// and notifies listeners.
  ///
  /// Called only from paths that have already mutated state (a point was
  /// appended, or [reset] cleared the lists). Never called on no-ops.
  void _recomputeAndNotify() {
    final LetterEvaluation previous = _evaluation;
    final LetterEvaluation next = evaluateLetter(
      letter: _snapshot,
      userPointsPerStroke: _userPointsPerStroke,
      tolerance: _toleranceNormalized,
    );
    _evaluation = next;
    _updateGestureStrokeCompletedFlag(previous: previous, next: next);
    notifyListeners();
  }

  /// If a gesture is active and its locked stroke just transitioned from
  /// incomplete to complete, mark the gesture as completed so subsequent
  /// [updateStroke] calls are discarded until [endStroke].
  void _updateGestureStrokeCompletedFlag({
    required LetterEvaluation previous,
    required LetterEvaluation next,
  }) {
    if (!_strokeInProgress || _gestureStrokeCompleted) return;
    final int? locked = _gestureStrokeIndex;
    if (locked == null) return;
    if (locked < 0 ||
        locked >= previous.strokeEvaluations.length ||
        locked >= next.strokeEvaluations.length) {
      return;
    }
    final bool wasComplete = previous.strokeEvaluations[locked].isComplete;
    final bool isNowComplete = next.strokeEvaluations[locked].isComplete;
    if (!wasComplete && isNowComplete) {
      _gestureStrokeCompleted = true;
    }
  }

  // ---------------------------------------------------------------------------
  // Normalization
  // ---------------------------------------------------------------------------

  /// Validates canvas dimensions and local coordinates, normalizes them into
  /// the letter's `[0, 1]²` space, and returns the resulting point — or
  /// `null` if anything is invalid or the point falls outside `[0, 1]²`.
  static NormalizedPoint? _normalizeAndValidate({
    required double localDx,
    required double localDy,
    required double canvasWidth,
    required double canvasHeight,
  }) {
    if (!canvasWidth.isFinite || !canvasHeight.isFinite) return null;
    if (canvasWidth <= 0 || canvasHeight <= 0) return null;
    if (!localDx.isFinite || !localDy.isFinite) return null;

    final double x = localDx / canvasWidth;
    final double y = localDy / canvasHeight;
    if (!x.isFinite || !y.isFinite) return null;
    if (x < 0 || x > 1 || y < 0 || y > 1) return null;

    return NormalizedPoint(x, y);
  }

  // ---------------------------------------------------------------------------
  // Immutable snapshot
  // ---------------------------------------------------------------------------

  /// Builds an immutable, controller-owned copy of [source].
  ///
  /// Copies the strokes list and every stroke's points list into
  /// `List.unmodifiable(...)`. Reuses `letter` and each stroke's
  /// `firstDirection` directly — both are immutable at the element level
  /// (`String` and `NormalizedPoint` with `final` fields).
  ///
  /// Never throws for any [LetterDefinition] that can be passed through the
  /// public constructor. Validation is performed separately, against the
  /// snapshot, so an invalid letter produces a valid-but-inert controller
  /// rather than a constructor exception.
  static LetterDefinition _snapshotLetter(LetterDefinition source) {
    final List<LetterStroke> strokesSnapshot = <LetterStroke>[
      for (final LetterStroke stroke in source.strokes)
        LetterStroke(
          points: List<NormalizedPoint>.unmodifiable(stroke.points),
          firstDirection: stroke.firstDirection,
        ),
    ];
    return LetterDefinition(
      letter: source.letter,
      strokes: List<LetterStroke>.unmodifiable(strokesSnapshot),
    );
  }

  /// Computes whether [letter] is traceable.
  ///
  /// Two independent checks are required:
  ///
  /// 1. **Structural validation** via `LetterDefinition.validate()`:
  ///    catches non-A–Z names, empty stroke lists, degenerate strokes,
  ///    non-finite point coordinates, and invalid `firstDirection` vectors.
  ///
  /// 2. **Target coordinate bound** against [kMaxTargetCoordinateMagnitude]:
  ///    catches finite but astronomically large coordinates that
  ///    `validate()` deliberately permits but [evaluateLetter] rejects
  ///    (returning safe-incomplete forever). The bound is read from the
  ///    evaluator's public constant so the two never disagree on the value.
  ///
  /// If either check fails, the letter is not traceable.
  static bool _computeLetterIsValid(LetterDefinition letter) {
    if (letter.strokes.isEmpty) return false;
    if (letter.validate().isNotEmpty) return false;

    for (final LetterStroke stroke in letter.strokes) {
      for (final NormalizedPoint point in stroke.points) {
        if (!point.x.isFinite || !point.y.isFinite) return false;
        if (point.x.abs() > kMaxTargetCoordinateMagnitude) return false;
        if (point.y.abs() > kMaxTargetCoordinateMagnitude) return false;
      }
    }
    return true;
  }
}
