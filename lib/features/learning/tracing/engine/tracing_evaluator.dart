// lib/features/learning/tracing/engine/tracing_evaluator.dart

/// Pure Dart geometry evaluator for Toddl-AR letter tracing.
///
/// This file deliberately has **no Flutter imports**. It defines the
/// deterministic, geometry-only evaluation that turns a sequence of
/// normalized user drag points into a per-stroke coverage result.
///
/// The evaluator does not know about Flutter, the canvas, or the screen.
/// That is what makes it:
/// - unit-testable without a widget tree,
/// - reusable for all 26 letters (it is letter-agnostic — it only looks at
///   the polyline of the stroke it is given),
/// - deterministic and reproducible,
/// - cheap enough to run on every `onPanUpdate` without a performance hit.
///
/// ## Coordinate system
///
/// All input and target coordinates are in the normalized [0.0, 1.0] ×
/// [0.0, 1.0] letter space described by `letter_stroke.dart`. The canvas
/// converts device pixel coordinates to normalized space before calling
/// this evaluator; the evaluator never sees pixels.
///
/// ## Input shape
///
/// [evaluateLetter] receives **one list of user points per stroke**, in
/// the letter's stroke order. This is deliberate: points drawn on stroke 0
/// must never contribute to stroke 1's coverage. See [evaluateLetter] for
/// the exact contract.
library;

import '../models/letter_stroke.dart';

// =============================================================================
// Public result types
// =============================================================================

/// The evaluation of a single stroke against its own sequence of user points.
class StrokeEvaluation {
  /// Creates an immutable evaluation result.
  const StrokeEvaluation({
    required this.coverage,
    required this.startHit,
    required this.landingHit,
    required this.directionScore,
    required this.strayFraction,
    required this.isComplete,
  });

  /// Fraction of the stroke's target samples that were covered by the
  /// user's continuous finger polyline, in [0.0, 1.0].
  ///
  /// See [evaluateLetter] for how coverage is computed from segments, not
  /// from isolated finger events.
  final double coverage;

  /// True when at least one point of the user's polyline for this stroke
  /// landed within the tolerance of the stroke's start point.
  ///
  /// An empty stroke has `startHit == false`.
  final bool startHit;

  /// True when at least one point of the user's polyline for this stroke
  /// landed within `kLandingRadius` of the stroke's end point.
  ///
  /// An empty stroke has `landingHit == false`.
  final bool landingHit;

  /// A rough measure in [0.0, 1.0] of how well the user's polyline follows
  /// the intended start-to-end direction.
  ///
  /// It is combined with the other checks to gate completion, but it is
  /// intentionally forgiving: a value below `kDirectionalCompletionThreshold`
  /// is not, on its own, a hard failure — the combination of coverage,
  /// start-hit, and landing-hit still has to pass.
  ///
  /// For an empty stroke or a stroke with fewer than two usable user
  /// points, this is `0.0` so that unverified direction credit can never
  /// be granted.
  final double directionScore;

  /// Fraction of user points further than the tolerance from this stroke,
  /// in [0.0, 1.0]. Used by the screen for the gentle-retry banner.
  ///
  /// Does not affect [isComplete]. A child who traces the whole stroke
  /// cleanly but also scribbles off-path still completes the stroke.
  final double strayFraction;

  /// True when:
  /// - [coverage] `>=` [kCoverageThreshold], AND
  /// - [startHit] is true, AND
  /// - [landingHit] is true, AND
  /// - [directionScore] `>=` [kDirectionalCompletionThreshold].
  ///
  /// All four are required so that a child cannot complete a stroke by
  /// tapping only the start, only the end, or by tracing it backwards,
  /// while leaving enough slack for normal toddler imprecision.
  final bool isComplete;

  @override
  String toString() =>
      'StrokeEvaluation(coverage: ${coverage.toStringAsFixed(3)}, '
      'startHit: $startHit, landingHit: $landingHit, '
      'directionScore: ${directionScore.toStringAsFixed(3)}, '
      'strayFraction: ${strayFraction.toStringAsFixed(3)}, '
      'isComplete: $isComplete)';
}

/// The evaluation of a full letter against a per-stroke set of user points.
class LetterEvaluation {
  /// Creates an immutable evaluation result.
  const LetterEvaluation({
    required this.strokeEvaluations,
    required this.completedStrokes,
    required this.activeStrokeIndex,
    required this.isComplete,
  });

  /// One entry per stroke, in the letter's defined order.
  final List<StrokeEvaluation> strokeEvaluations;

  /// Number of strokes fully completed so far, in order.
  ///
  /// This is the maximum `k` such that strokes 0..k-1 are all complete.
  /// A child who completes stroke 0 and stroke 2 but not stroke 1 is still
  /// at `completedStrokes == 1` — strokes must be completed in order.
  final int completedStrokes;

  /// The index of the stroke the child is currently expected to trace.
  /// Equals `completedStrokes` while there is a next stroke to trace, or
  /// `strokeEvaluations.length` when every stroke is complete.
  final int activeStrokeIndex;

  /// True when every stroke in the letter is complete.
  final bool isComplete;
}

// =============================================================================
// Constants
// =============================================================================

/// Number of evenly spaced sample points taken along each stroke's polyline.
///
/// Coverage is computed by asking, for each of these 64 target samples,
/// whether the **user's continuous polyline** passed within tolerance of
/// it. This is independent of how many `onPanUpdate` events the platform
/// delivered, so sparse updates do not fail coverage.
const int kStrokeSampleCount = 64;

/// Minimum fraction of a stroke's target samples that must be covered.
const double kCoverageThreshold = 0.85;

/// Radius of the landing zone around a stroke's end point, in normalized
/// units. A child who passes within this radius of the end point lands the
/// stroke.
const double kLandingRadius = 0.10;

/// Minimum [StrokeEvaluation.directionScore] required for the stroke to
/// count as complete.
///
/// Deliberately lenient: a value of `0.5` means "at least roughly in the
/// right direction". A child who traces a stroke almost backwards will fail
/// this, but a child who traces it forwards with a wobbly path will pass.
/// Combined with the start-hit, landing-hit, and coverage checks, this
/// prevents "tap the endpoint only" from completing the stroke.

/// Maximum accepted normalized tolerance, in normalized units.
///
/// The letter area is a normalized 1 × 1 square. A tolerance of `0.25`
/// means a user point can be as much as a quarter of the letter box away
/// from the stroke and still count as "on the stroke". That is already
/// generous for a toddler's finger. Beyond `kMaxNormalizedTolerance`, a
/// single scribble anywhere in the letter area could satisfy coverage for
/// a stroke it never actually traced, which defeats the whole purpose of
/// the evaluator.
///
/// Callers that pass a larger tolerance (e.g. due to a bug in the canvas
/// that miscalculates `tolerancePixels / letterAreaSide`) are clamped down
/// to this value rather than rejected. Clamping is safer than throwing in
/// a drag-handling hot path — a clamp keeps the tracing session working,
/// whereas a throw could crash the child's screen mid-stroke.
const double kMaxNormalizedTolerance = 0.25;

/// Maximum permitted absolute value of any single target coordinate
/// (`x` or `y`) in a [LetterDefinition] the evaluator will process.
///
/// The normalized unit square is `[0.0, 1.0]²`. Every valid target for a
/// real letter lives inside or very close to it. `2.0` allows a full
/// letter's width of intentional overshoot in any direction (so
/// coordinates in `[-1.0, 2.0]` are accepted), which is enough for any
/// reasonable design — e.g. a decorative descender or a stroke whose end
/// intentionally extends past the letter box.
///
/// The bound exists to prevent a data-entry mistake in a future B–Z
/// addition (e.g. `10.0` typed instead of `0.10`) from silently corrupting
/// distance and sampling math via `double` overflow, without affecting the
/// approved A geometry (whose extreme coordinates are `0.10` and `0.90`).
///
/// A letter whose target geometry exceeds this bound is treated as invalid
/// by [evaluateLetter]: no stroke is ever reported complete.
const double kMaxTargetCoordinateMagnitude = 2.0;
const double kDirectionalCompletionThreshold = 0.5;

// =============================================================================
// Public entry point
// =============================================================================

/// Evaluates a [LetterDefinition] against a **per-stroke** set of user
/// points.
///
/// ## Contract
///
/// [userPointsPerStroke] must be a list with (at least) one entry per
/// stroke in [letter.strokes], in the same order. Entry `i` contains the
/// user's finger points drawn for stroke `i`. Points drawn on one stroke
/// must not appear in another stroke's list — the whole point of this API
/// is that strokes are evaluated independently.
///
/// - Extra inner lists beyond `letter.strokes.length` are ignored.
/// - Missing inner lists (shorter than `letter.strokes.length`) are
///   treated as empty for the missing strokes.
/// - An empty inner list means "no finger activity on this stroke yet".
///
/// [tolerance] is the maximum distance, in normalized units, that a point
/// on the user's polyline may be from the stroke and still count as "on
/// the stroke". The canvas computes it as
/// `tolerancePixels / letterAreaSide` before calling this function, so the
/// evaluator never has to know about pixels or device sizes.
///
/// ## Safe behavior for degenerate input
///
/// - `userPointsPerStroke` empty or all-empty → all strokes incomplete,
///   `activeStrokeIndex == 0`, `isComplete == false`.
/// - **A stroke whose user-point list contains any non-finite point**
///   (NaN, +Infinity, -Infinity) is treated as **incomplete in full**.
///   The corrupted point is not silently removed — doing so would join
///   the points immediately before and after it into an artificial
///   straight segment the child never drew, which could wrongly satisfy
///   coverage. Rejecting the stroke is the safer v1 choice; the child
///   can retrace it.
/// - A stroke with fewer than two polyline points → that stroke is
///   incomplete (prevented upstream by `LetterDefinition.validate`, but
///   the evaluator does not crash if it happens).
/// - `tolerance` non-finite or `<= 0` → clamped to `1e-6`.
/// - `tolerance > kMaxNormalizedTolerance` → clamped down to
///   `kMaxNormalizedTolerance` so an oversized tolerance cannot let an
///   incorrect trace pass.
/// - A [letter] whose `strokes` is empty, whose [LetterDefinition.validate]
///   reports any error, or whose target coordinates exceed
///   [kMaxTargetCoordinateMagnitude] → all strokes incomplete,
///   `activeStrokeIndex == 0`, `isComplete == false`. No successful
///   evaluation is ever produced for an invalid letter.
///
/// This function is pure: it does not mutate its inputs and has no side
/// effects.
LetterEvaluation evaluateLetter({
  required LetterDefinition letter,
  required List<List<NormalizedPoint>> userPointsPerStroke,
  required double tolerance,
}) {
  // --- Input safety: tolerance ----------------------------------------
  //
  // Non-finite or non-positive → tiny positive value so downstream
  // comparisons are well-defined. Excessively large → clamp down to
  // `kMaxNormalizedTolerance` so a sloppy tolerance cannot defeat the
  // coverage check.
  final double safeTolerance = _sanitizeTolerance(tolerance);

  // --- Input safety: letter geometry ----------------------------------
  //
  // Two independent checks protect against an invalid letter:
  //
  // 1. `letter.validate()` catches structural problems: non-A–Z names,
  //    empty stroke lists, degenerate strokes, non-finite coordinates,
  //    and invalid `firstDirection` vectors.
  // 2. `_hasOutOfBoundsTargetCoordinates` catches semantic problems:
  //    target coordinates whose magnitude would overflow distance and
  //    sampling math. Kept separate from `letter_stroke.dart`'s
  //    validate() so that consumer-side rendering (e.g. a preview widget)
  //    is free to draw a letter slightly outside the unit square without
  //    tripping the evaluator-only bound.
  //
  // Either failure means we cannot trust the geometry. Return a safe
  // incomplete result sized to the (possibly empty) stroke list.
  if (letter.strokes.isEmpty ||
      letter.validate().isNotEmpty ||
      _hasOutOfBoundsTargetCoordinates(letter)) {
    return LetterEvaluation(
      strokeEvaluations: List<StrokeEvaluation>.unmodifiable(
        List<StrokeEvaluation>.filled(letter.strokes.length, _incompleteStroke),
      ),
      completedStrokes: 0,
      activeStrokeIndex: 0,
      isComplete: false,
    );
  }

  // --- Evaluate each stroke against its own points --------------------
  final int strokeCount = letter.strokes.length;
  final List<StrokeEvaluation> strokeResults = List<StrokeEvaluation>.filled(
    strokeCount,
    _incompleteStroke,
  );

  int completed = 0;
  for (int i = 0; i < strokeCount; i++) {
    // Pull this stroke's points, defensively defaulting to empty if the
    // caller supplied a shorter list than the letter has strokes.
    final List<NormalizedPoint> strokeUserPoints =
        i < userPointsPerStroke.length
        ? userPointsPerStroke[i]
        : const <NormalizedPoint>[];

    // A stroke whose user-point list contains ANY non-finite point is
    // rejected as incomplete. Filtering the bad points out would join
    // the point before and the point after it into an artificial straight
    // segment the child never drew, potentially satisfying coverage the
    // child did not actually cover. Rejection is the safer v1 choice.
    if (_containsNonFinitePoint(strokeUserPoints)) {
      strokeResults[i] = _incompleteStroke;
      // A corrupted stroke cannot advance `completed` — the
      // `evaluation.isComplete && completed == i` check below would fail
      // anyway, but skipping the loop body keeps the intent explicit.
      continue;
    }

    final StrokeEvaluation evaluation = _evaluateStroke(
      stroke: letter.strokes[i],
      userPoints: strokeUserPoints,
      tolerance: safeTolerance,
    );
    strokeResults[i] = evaluation;

    // Strokes complete in order: a stroke only advances `completed` if
    // every prior stroke is already complete.
    if (evaluation.isComplete && completed == i) {
      completed = i + 1;
    }
  }

  final bool allComplete = completed == strokeCount;

  return LetterEvaluation(
    strokeEvaluations: List<StrokeEvaluation>.unmodifiable(strokeResults),
    completedStrokes: completed,
    activeStrokeIndex: allComplete ? strokeCount : completed,
    isComplete: allComplete,
  );
}

/// A shared immutable incomplete result used as a safe default.
const StrokeEvaluation _incompleteStroke = StrokeEvaluation(
  coverage: 0.0,
  startHit: false,
  landingHit: false,
  directionScore: 0.0,
  strayFraction: 0.0,
  isComplete: false,
);

/// Clamps the caller-supplied tolerance into a safe range.
///
/// - Non-finite or `<= 0` → `1e-6` (effectively "on the stroke").
/// - Larger than [kMaxNormalizedTolerance] → [kMaxNormalizedTolerance].
/// - Otherwise unchanged.
double _sanitizeTolerance(double raw) {
  if (!raw.isFinite || raw <= 0.0) {
    return 1e-6;
  }
  if (raw > kMaxNormalizedTolerance) {
    return kMaxNormalizedTolerance;
  }
  return raw;
}

/// True when any point in [points] has a non-finite `x` or `y`.
///
/// Called once per stroke before evaluation. A stroke with even a single
/// non-finite point is rejected as incomplete (see [evaluateLetter]).
bool _containsNonFinitePoint(List<NormalizedPoint> points) {
  for (final NormalizedPoint p in points) {
    if (!p.x.isFinite || !p.y.isFinite) {
      return true;
    }
  }
  return false;
}

/// True when any target coordinate in [letter] exceeds
/// [kMaxTargetCoordinateMagnitude] in absolute value.
///
/// Kept separate from `LetterDefinition.validate()` so that consumer-side
/// rendering (previews, editors) is free to draw a letter slightly outside
/// the unit square; only the evaluator refuses to score such a letter.
bool _hasOutOfBoundsTargetCoordinates(LetterDefinition letter) {
  for (final LetterStroke stroke in letter.strokes) {
    for (final NormalizedPoint p in stroke.points) {
      if (!p.x.isFinite ||
          !p.y.isFinite ||
          p.x.abs() > kMaxTargetCoordinateMagnitude ||
          p.y.abs() > kMaxTargetCoordinateMagnitude) {
        return true;
      }
    }
  }
  return false;
}

// =============================================================================
// Per-stroke evaluation
// =============================================================================

StrokeEvaluation _evaluateStroke({
  required LetterStroke stroke,
  required List<NormalizedPoint> userPoints,
  required double tolerance,
}) {
  // Degenerate stroke: cannot be evaluated. Return an incomplete result
  // rather than crashing.
  if (stroke.points.length < 2) {
    return _incompleteStroke;
  }

  // No user activity on this stroke yet.
  if (userPoints.isEmpty) {
    return _incompleteStroke;
  }

  // Sample the stroke's polyline into kStrokeSampleCount evenly spaced
  // target points by arc length. These are the points the user's polyline
  // must cover.
  final List<NormalizedPoint> targets = _samplePolyline(
    stroke.points,
    kStrokeSampleCount,
  );

  // --- Coverage --------------------------------------------------------
  //
  // For each target sample, ask: does the USER'S CONTINUOUS POLYLINE pass
  // within `tolerance` of it? The user's polyline is the polyline through
  // [userPoints]. A single user point can cover multiple nearby targets,
  // and two user points separated by a large gap cover everything on the
  // segment between them. This is what makes sparse `onPanUpdate` events
  // work correctly.
  int coveredTargets = 0;
  for (final NormalizedPoint target in targets) {
    if (_distanceToPolyline(point: target, polyline: userPoints) <= tolerance) {
      coveredTargets += 1;
    }
  }
  final double coverage = coveredTargets / targets.length;

  // --- Stray fraction --------------------------------------------------
  //
  // For each user point, is it more than `tolerance` from THIS stroke?
  // (Not from the whole letter — the user points are already scoped to
  // this stroke by the API contract.)
  int strayPoints = 0;
  for (final NormalizedPoint userPoint in userPoints) {
    final double distance = _distanceToPolyline(
      point: userPoint,
      polyline: stroke.points,
    );
    if (distance > tolerance) strayPoints += 1;
  }
  final double strayFraction = strayPoints / userPoints.length;

  // --- Start hit -------------------------------------------------------
  //
  // The user's polyline must come within tolerance of the defined start
  // point. This prevents a child from "starting" at the end of the stroke
  // and tracing backwards while still landing the end zone.
  final bool startHit = _polylineReachesPoint(
    polyline: userPoints,
    target: stroke.startPoint,
    tolerance: tolerance,
  );

  // --- Landing hit -----------------------------------------------------
  //
  // The user's polyline must come within `kLandingRadius` of the defined
  // end point.
  final bool landingHit = _polylineReachesPoint(
    polyline: userPoints,
    target: stroke.endPoint,
    tolerance: kLandingRadius,
  );

  // --- Direction score -------------------------------------------------
  //
  // A rough measure of how closely the user's polyline follows the
  // intended start→end direction. Combined with startHit, landingHit, and
  // coverage, this prevents trivially "tap the endpoint" completions.
  //
  // The scorer returns `0.0` when fewer than two usable user points are
  // available, so unverified direction credit is never granted.
  final double directionScore = _directionScore(
    stroke: stroke,
    userPoints: userPoints,
  );

  final bool isComplete =
      coverage >= kCoverageThreshold &&
          startHit &&
          landingHit &&
          directionScore >= kDirectionalCompletionThreshold;

  return StrokeEvaluation(
    coverage: coverage,
    startHit: startHit,
    landingHit: landingHit,
    directionScore: directionScore,
    strayFraction: strayFraction,
    isComplete: isComplete,
  );
}

// =============================================================================
// Direction scoring
// =============================================================================

/// A rough [0.0, 1.0] measure of how closely [userPoints] follow the
/// intended start→end direction of [stroke].
///
/// The intent is NOT to enforce exact directional accuracy — toddlers
/// wobble. It is to catch the specific pathological case of "traced the
/// stroke backwards" or "drew a random loop that happens to touch both
/// endpoints". The score is the fraction of consecutive user-point pairs
/// whose projections onto the chord start→end are non-decreasing, with a
/// small tolerance for wobble.
///
/// Safety: returns `0.0` when direction cannot be verified — specifically
/// when there are fewer than two user points, or the stroke has no chord
/// length. Returning `1.0` in those cases would grant unearned direction
/// credit and let degenerate input slip through completion.

double _directionScore({
  required LetterStroke stroke,
  required List<NormalizedPoint> userPoints,
}) {
  if (userPoints.length < 2) {
    return 0.0;
  }

  final NormalizedPoint start = stroke.startPoint;
  final NormalizedPoint end = stroke.endPoint;

  final double chordX = end.x - start.x;
  final double chordY = end.y - start.y;

  final double chordLengthSquared = chordX * chordX + chordY * chordY;

  if (chordLengthSquared == 0.0) {
    return 0.0;
  }

  double forwardProgress = 0.0;
  double backwardProgress = 0.0;

  double previousProjection = double.negativeInfinity;

  for (final NormalizedPoint point in userPoints) {
    final double px = point.x - start.x;
    final double py = point.y - start.y;

    final double projection = (px * chordX + py * chordY) / chordLengthSquared;

    if (previousProjection != double.negativeInfinity) {
      final double delta = projection - previousProjection;

      if (delta > 0.0) {
        forwardProgress += delta;
      } else {
        backwardProgress += -delta;
      }
    }

    previousProjection = projection;
  }

  final double totalProgress = forwardProgress + backwardProgress;

  if (totalProgress == 0.0) {
    return 0.0;
  }

  return forwardProgress / totalProgress;
}

// =============================================================================
// Helpers: does a user polyline reach a target?
// =============================================================================

/// True when [polyline] comes within [tolerance] of [target].
///
/// This checks the true point-to-segment distance, so a user point near
/// the target counts even if it is not exactly on it.
bool _polylineReachesPoint({
  required List<NormalizedPoint> polyline,
  required NormalizedPoint target,
  required double tolerance,
}) {
  if (polyline.isEmpty) return false;
  return _distanceToPolyline(point: target, polyline: polyline) <= tolerance;
}

// =============================================================================
// Sampling
// =============================================================================

/// Samples the polyline [points] into [count] evenly spaced points by arc
/// length.
///
/// The first sample is exactly `points.first`, and the last sample is
/// exactly `points.last`. Intermediate samples are spaced uniformly along
/// the polyline's total length. If the polyline has zero length (all points
/// identical), returns [count] copies of the first point rather than
/// dividing by zero.
List<NormalizedPoint> _samplePolyline(List<NormalizedPoint> points, int count) {
  assert(count >= 2);
  if (points.isEmpty) return const <NormalizedPoint>[];
  if (points.length == 1) {
    return List<NormalizedPoint>.filled(count, points.first);
  }

  final int segmentCount = points.length - 1;
  final List<double> segmentLengths = List<double>.filled(segmentCount, 0.0);
  double totalLength = 0.0;
  for (int i = 0; i < segmentCount; i++) {
    final double d = points[i].distanceTo(points[i + 1]);
    segmentLengths[i] = d;
    totalLength += d;
  }

  if (totalLength == 0.0) {
    return List<NormalizedPoint>.filled(count, points.first);
  }

  final List<NormalizedPoint> samples = <NormalizedPoint>[];
  int segmentIndex = 0;
  double distanceConsumedInSegment = 0.0;
  for (int i = 0; i < count; i++) {
    final double targetDistance = (i / (count - 1)) * totalLength;

    while (segmentIndex < segmentCount - 1 &&
        distanceConsumedInSegment + segmentLengths[segmentIndex] <
            targetDistance) {
      distanceConsumedInSegment += segmentLengths[segmentIndex];
      segmentIndex += 1;
    }

    final double segmentLength = segmentLengths[segmentIndex];
    final double localDistance = targetDistance - distanceConsumedInSegment;
    final double t = segmentLength == 0.0
        ? 0.0
        : (localDistance / segmentLength).clamp(0.0, 1.0).toDouble();

    samples.add(points[segmentIndex].lerpTo(points[segmentIndex + 1], t));
  }

  samples[0] = points.first;
  samples[samples.length - 1] = points.last;
  return samples;
}

// =============================================================================
// Point-to-polyline distance
// =============================================================================

/// Returns the shortest Euclidean distance from [point] to the polyline
/// [polyline], using the true point-to-segment distance for every segment.
double _distanceToPolyline({
  required NormalizedPoint point,
  required List<NormalizedPoint> polyline,
}) {
  if (polyline.isEmpty) {
    return double.infinity;
  }
  if (polyline.length == 1) {
    return point.distanceTo(polyline.first);
  }

  double best = double.infinity;
  for (int i = 0; i < polyline.length - 1; i++) {
    final double d = _distanceToSegment(
      point: point,
      a: polyline[i],
      b: polyline[i + 1],
    );
    if (d < best) best = d;
  }
  return best;
}

/// Returns the shortest Euclidean distance from [point] to the line segment
/// from [a] to [b], clamped so that the closest point on the segment is
/// always within the segment's endpoints.
double _distanceToSegment({
  required NormalizedPoint point,
  required NormalizedPoint a,
  required NormalizedPoint b,
}) {
  final double abx = b.x - a.x;
  final double aby = b.y - a.y;
  final double apx = point.x - a.x;
  final double apy = point.y - a.y;

  final double abLengthSquared = abx * abx + aby * aby;

  if (abLengthSquared == 0.0) {
    return point.distanceTo(a);
  }

  final double t = (apx * abx + apy * aby) / abLengthSquared;
  final double clampedT = t.clamp(0.0, 1.0).toDouble();

  final NormalizedPoint closest = NormalizedPoint(
    a.x + abx * clampedT,
    a.y + aby * clampedT,
  );
  return point.distanceTo(closest);
}
