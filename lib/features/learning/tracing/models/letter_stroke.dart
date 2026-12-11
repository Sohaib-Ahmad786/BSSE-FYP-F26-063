// lib/features/learning/tracing/models/letter_stroke.dart

/// Pure Dart geometry model for Toddl-AR letter tracing.
///
/// This file deliberately has **no Flutter imports**. It defines a
/// Flutter-independent [NormalizedPoint] type so the geometry and evaluation
/// layer can be unit-tested without a `BuildContext`, a canvas, or a widget
/// test. The Flutter canvas converts [NormalizedPoint] values to
/// `dart:ui Offset` at the painter boundary.
///
/// All coordinates are expressed in a **normalized [0.0, 1.0] × [0.0, 1.0]**
/// space:
/// - `(0.0, 0.0)` is the top-left of the square letter area.
/// - `(1.0, 1.0)` is the bottom-right.
/// - The letter area is always rendered as a square, so a unit step in `x`
///   equals a unit step in `y` on screen and normalized tolerance has a
///   single, device-independent meaning.
library;

import 'dart:math' as math;

// =============================================================================
// NormalizedPoint
// =============================================================================

/// A point in the normalized [0.0, 1.0] × [0.0, 1.0] letter space.
///
/// This is intentionally a small, immutable, Flutter-independent value type.
/// It provides just enough math for the evaluator (subtraction, distance,
/// linear interpolation) without pulling in `dart:ui`.
///
/// The coordinates are **not** clamped to [0.0, 1.0] at construction time:
/// the evaluator and painter both work fine with points slightly outside the
/// unit square (e.g. if a stroke overshoots on purpose), and the input
/// validation is the caller's responsibility.
class NormalizedPoint {
  /// Creates a normalized point at ([x], [y]).
  const NormalizedPoint(this.x, this.y);

  /// The horizontal coordinate in the normalized [0.0, 1.0] space.
  final double x;

  /// The vertical coordinate in the normalized [0.0, 1.0] space.
  final double y;

  /// The Euclidean distance to [other].
  double distanceTo(NormalizedPoint other) {
    final double dx = other.x - x;
    final double dy = other.y - y;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Linear interpolation between this point and [other] at parameter
  /// [t] ∈ [0.0, 1.0]. `t = 0` returns this point, `t = 1` returns [other].
  NormalizedPoint lerpTo(NormalizedPoint other, double t) {
    return NormalizedPoint(x + (other.x - x) * t, y + (other.y - y) * t);
  }

  @override
  bool operator ==(Object other) {
    return other is NormalizedPoint && other.x == x && other.y == y;
  }

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() =>
      'NormalizedPoint(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)})';
}

// =============================================================================
// Stroke and letter definitions
// =============================================================================

/// One stroke of a letter, expressed as a dense polyline in normalized space.
///
/// A stroke is the sequence of segments between consecutive points in
/// [points]. The first point is the "start" of the stroke and the last point
/// is the "end". A stroke with fewer than two points is degenerate and is
/// rejected by [LetterDefinition.validate].
///
/// [firstDirection] is a unit vector pointing in the direction the child's
/// finger should move during the first ~20% of the stroke. The Flutter
/// painter uses it to orient the directional chevron arrow near the start
/// point. It is a pure unit vector in normalized space, not an angle.
class LetterStroke {
  /// Creates a stroke from a dense polyline, its start point, and its
  /// initial direction.
  ///
  /// [points] must contain at least two distinct points; this invariant is
  /// checked by [LetterDefinition.validate], not at construction time, so
  /// data-authoring mistakes are caught at the letter level rather than
  /// mid-stroke.
  const LetterStroke({required this.points, required this.firstDirection});

  /// The polyline points of this stroke, in normalized [0.0, 1.0] space.
  ///
  /// The first point is the green starting dot. The last point is the
  /// "landing zone" the child must reach for the stroke to be counted
  /// complete.
  final List<NormalizedPoint> points;

  /// The unit vector of the initial finger direction, in normalized space.
  ///
  /// For example `NormalizedPoint(0.40, 0.92)` for a stroke that goes
  /// down-right, or `NormalizedPoint(1.0, 0.0)` for a horizontal left-to-right
  /// stroke.
  final NormalizedPoint firstDirection;

  /// The green starting dot of this stroke.
  NormalizedPoint get startPoint => points.first;

  /// The end of the stroke, which defines the landing zone.
  NormalizedPoint get endPoint => points.last;
}

/// A single uppercase letter, defined as an ordered list of strokes.
///
/// The order matters: the child traces the strokes in the given order, and
/// the painter only shows the currently active stroke's green starting dot.
/// The list must be non-empty and every stroke must be non-degenerate.
class LetterDefinition {
  /// Creates a letter definition.
  const LetterDefinition({required this.letter, required this.strokes});

  /// The uppercase letter this definition describes (e.g. `'A'`).
  final String letter;

  /// The ordered strokes of the letter.
  final List<LetterStroke> strokes;

  /// Returns an empty error map if this definition is valid, or a map of
  /// human-readable errors keyed by a short field name.
  ///
  /// Validated invariants:
  /// - [letter] is exactly one character, uppercase A–Z.
  /// - [strokes] is non-empty.
  /// - Every stroke has at least two points.
  /// - No consecutive points are identical (which would produce a
  ///   zero-length segment and break point-to-segment distance).
  /// - Every point coordinate is finite (no `NaN`, no `Infinity`).
  /// - Every stroke's [LetterStroke.firstDirection] contains finite values,
  ///   is not zero-length, and has magnitude approximately `1.0`
  ///   (tolerance `_kFirstDirectionMagnitudeTolerance`).
  Map<String, String> validate() {
    final errors = <String, String>{};

    if (letter.length != 1) {
      errors['letter'] = 'Letter must be exactly one character.';
    } else {
      final int code = letter.codeUnitAt(0);
      final bool isUpperAtoZ = code >= 0x41 && code <= 0x5A;
      if (!isUpperAtoZ) {
        errors['letter'] = 'Letter must be an uppercase A–Z.';
      }
    }

    if (strokes.isEmpty) {
      errors['strokes'] = 'Letter must have at least one stroke.';
    }

    for (int i = 0; i < strokes.length; i++) {
      final LetterStroke stroke = strokes[i];

      // --- Points ------------------------------------------------
      if (stroke.points.length < 2) {
        errors['strokes[$i]'] =
            'Stroke must have at least two points '
            '(got ${stroke.points.length}).';
        // Still check firstDirection so the author sees all problems
        // at once rather than one per iteration.
        _validateFirstDirection(
          errors: errors,
          index: i,
          direction: stroke.firstDirection,
        );
        continue;
      }

      bool nonFinitePointReported = false;
      for (int j = 0; j < stroke.points.length; j++) {
        final NormalizedPoint p = stroke.points[j];
        if (!p.x.isFinite || !p.y.isFinite) {
          if (!nonFinitePointReported) {
            errors['strokes[$i].points'] =
                'Stroke points must contain finite coordinates '
                '(NaN or Infinity found at index $j).';
            nonFinitePointReported = true;
          }
        }
      }

      for (int j = 1; j < stroke.points.length; j++) {
        final NormalizedPoint prev = stroke.points[j - 1];
        final NormalizedPoint curr = stroke.points[j];
        if (prev.x == curr.x && prev.y == curr.y) {
          errors['strokes[$i].points[$j]'] =
              'Consecutive points must not be identical.';
          break;
        }
      }

      // --- First direction --------------------------------------
      _validateFirstDirection(
        errors: errors,
        index: i,
        direction: stroke.firstDirection,
      );
    }

    return errors;
  }

  /// Validates a single stroke's `firstDirection`:
  /// - finite coordinates,
  /// - non-zero magnitude,
  /// - magnitude approximately `1.0` (within
  ///   [_kFirstDirectionMagnitudeTolerance]).
  ///
  /// Errors are written into [errors] with the key
  /// `strokes[<index>].firstDirection` so callers see which stroke failed.
  static void _validateFirstDirection({
    required Map<String, String> errors,
    required int index,
    required NormalizedPoint direction,
  }) {
    final String key = 'strokes[$index].firstDirection';

    if (!direction.x.isFinite || !direction.y.isFinite) {
      errors[key] = 'firstDirection must contain finite values.';
      return;
    }

    final double magnitude = math.sqrt(
      direction.x * direction.x + direction.y * direction.y,
    );

    if (magnitude == 0.0) {
      errors[key] = 'firstDirection must not be a zero-length vector.';
      return;
    }

    if ((magnitude - 1.0).abs() > _kFirstDirectionMagnitudeTolerance) {
      errors[key] =
          'firstDirection must be approximately unit length '
          '(magnitude was ${magnitude.toStringAsFixed(4)}, '
          'expected within ±$_kFirstDirectionMagnitudeTolerance of 1.0).';
    }
  }
}

/// Maximum permitted deviation of a [LetterStroke.firstDirection] vector's
/// magnitude from `1.0`.
///
/// Set slightly loose so hand-authored unit vectors like `(0.40, 0.92)` —
/// whose true magnitude is ≈ `1.0032` — are accepted, while obviously wrong
/// data (e.g. `(0.5, 0.5)` at magnitude ≈ `0.707`, or a zero vector) is
/// rejected.
const double _kFirstDirectionMagnitudeTolerance = 0.05;

// =============================================================================
// Letter registry
// =============================================================================

/// The full letter registry.
///
/// For Stage 1 only `'A'` is populated. The three strokes trace in this
/// order, matching how a child actually writes an uppercase A:
///
/// 1. **Left diagonal** — bottom-left foot `(0.15, 0.90)` upward to the
///    apex `(0.50, 0.10)`. The green starting dot appears at the
///    bottom-left of the letter, where the child's finger naturally
///    begins. The stroke is a straight diagonal.
/// 2. **Right diagonal** — apex `(0.50, 0.10)` downward to the
///    bottom-right foot `(0.85, 0.90)`. Also a straight diagonal.
/// 3. **Crossbar** — from `(0.28, 0.60)` to `(0.72, 0.60)`, a horizontal
///    segment at constant `y = 0.60`.
///
/// The coordinates are in normalized [0.0, 1.0]² space, with `(0, 0)` at the
/// top-left of the square letter area and `(1, 1)` at the bottom-right.
///
/// Each stroke's interior points are computed as linear interpolations of
/// its endpoints at parameter values `i/8` (`i = 1..7`). Every interior
/// point lies **mathematically** on the line through the stroke's
/// endpoints, so the diagonals are straight and the crossbar points share
/// `y = 0.60`. Because `double` values are finite-precision IEEE-754
/// floats, the literal coordinates are the nearest representable doubles
/// to the exact mathematical line, so any deviation is bounded by normal
/// floating-point representation error (~1e-16 in the `[0, 1]` range) and
/// is well below any visible or evaluation-relevant threshold. The
/// coordinates are collinear for all practical purposes — they are not
/// bit-exact interpolations of the endpoints, because that is not
/// achievable when the interpolated values themselves must be rounded to
/// the nearest `double`.
///
/// Adding B–Z later means appending to this map. The evaluator and the
/// painter are agnostic to which letter they render.
const Map<String, LetterDefinition> kLetterDefinitions =
    <String, LetterDefinition>{
      'A': LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          // Stroke 1 — left diagonal: bottom-left foot up to apex.
          // Endpoints: (0.15, 0.90) → (0.50, 0.10).
          // Interior points sampled at t = i/8 (i = 1..7) along the line.
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.15, 0.90),
              NormalizedPoint(0.19375, 0.80),
              NormalizedPoint(0.2375, 0.70),
              NormalizedPoint(0.28125, 0.60),
              NormalizedPoint(0.325, 0.50),
              NormalizedPoint(0.36875, 0.40),
              NormalizedPoint(0.4125, 0.30),
              NormalizedPoint(0.45625, 0.20),
              NormalizedPoint(0.50, 0.10),
            ],
            // Precisely normalized up-right unit vector: dx = +0.400819,
            // dy = −0.916157, magnitude = 1.0 (to six decimal places).
            firstDirection: NormalizedPoint(0.400819, -0.916157),
          ),
          // Stroke 2 — right diagonal: apex down to bottom-right foot.
          // Endpoints: (0.50, 0.10) → (0.85, 0.90).
          // Interior points sampled at t = i/8 (i = 1..7) along the line.
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.50, 0.10),
              NormalizedPoint(0.54375, 0.20),
              NormalizedPoint(0.5875, 0.30),
              NormalizedPoint(0.63125, 0.40),
              NormalizedPoint(0.675, 0.50),
              NormalizedPoint(0.71875, 0.60),
              NormalizedPoint(0.7625, 0.70),
              NormalizedPoint(0.80625, 0.80),
              NormalizedPoint(0.85, 0.90),
            ],
            // Precisely normalized down-right unit vector: dx = +0.400819,
            // dy = +0.916157, magnitude = 1.0 (to six decimal places).
            firstDirection: NormalizedPoint(0.400819, 0.916157),
          ),
          // Stroke 3 — middle horizontal crossbar: left to right.
          // Endpoints: (0.28, 0.60) → (0.72, 0.60).
          // Interior points sampled at t = i/8 (i = 1..7) along the line.
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.28, 0.60),
              NormalizedPoint(0.335, 0.60),
              NormalizedPoint(0.39, 0.60),
              NormalizedPoint(0.445, 0.60),
              NormalizedPoint(0.50, 0.60),
              NormalizedPoint(0.555, 0.60),
              NormalizedPoint(0.61, 0.60),
              NormalizedPoint(0.665, 0.60),
              NormalizedPoint(0.72, 0.60),
            ],
            // Straight right unit vector, magnitude exactly 1.0.
            firstDirection: NormalizedPoint(1.0, 0.0),
          ),
        ],
      ),
    };
