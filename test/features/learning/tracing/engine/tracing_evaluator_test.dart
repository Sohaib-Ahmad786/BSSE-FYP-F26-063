// test/features/learning/tracing/engine/tracing_evaluator_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/learning/tracing/engine/tracing_evaluator.dart';
import 'package:toddl_ar/features/learning/tracing/models/letter_stroke.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Builds a synthetic single-stroke letter along the straight segment
  /// from [a] to [b], subdivided into [segments] equal pieces.
  ///
  /// The caller supplies [firstDirection] as a **unit** vector; the tests
  /// below only ever pass unit vectors, e.g. `(1, 0)`, `(0, 1)`,
  /// `(0.6, 0.8)`. Passing `(1, 1)` would be rejected by
  /// `LetterDefinition.validate` because its magnitude is `sqrt(2) ≈ 1.414`,
  /// which is more than `0.05` from `1.0`.
  LetterDefinition singleStrokeLetter({
    required NormalizedPoint a,
    required NormalizedPoint b,
    required NormalizedPoint firstDirection,
    int segments = 4,
  }) {
    final points = <NormalizedPoint>[
      for (int i = 0; i <= segments; i++) a.lerpTo(b, i / segments),
    ];
    return LetterDefinition(
      letter: 'A', // letter field is validated independently; not relevant here
      strokes: <LetterStroke>[
        LetterStroke(points: points, firstDirection: firstDirection),
      ],
    );
  }

  /// A dense synthetic straight stroke from [a] to [b] used to drive the
  /// evaluator with realistic inputs.
  List<NormalizedPoint> straightLineSamples({
    required NormalizedPoint a,
    required NormalizedPoint b,
    int count = 40,
  }) {
    return <NormalizedPoint>[
      for (int i = 0; i < count; i++) a.lerpTo(b, i / (count - 1)),
    ];
  }

  /// Builds a `List<List<NormalizedPoint>>` of length [strokeCount], each
  /// entry populated from [strokePointLists] where supplied and empty
  /// otherwise. Used to keep every `evaluateLetter` call site explicit
  /// about which stroke each list of points belongs to.
  List<List<NormalizedPoint>> perStroke(
    int strokeCount,
    Map<int, List<NormalizedPoint>> strokePointLists,
  ) {
    return <List<NormalizedPoint>>[
      for (int i = 0; i < strokeCount; i++)
        strokePointLists[i] ?? <NormalizedPoint>[],
    ];
  }

  // ---------------------------------------------------------------------------
  // NormalizedPoint
  // ---------------------------------------------------------------------------

  group('NormalizedPoint', () {
    test('distance is Euclidean', () {
      const a = NormalizedPoint(0.0, 0.0);
      const b = NormalizedPoint(3.0, 4.0);
      expect(a.distanceTo(b), closeTo(5.0, 1e-9));
    });

    test('lerpTo endpoints and midpoint', () {
      const a = NormalizedPoint(0.0, 0.0);
      const b = NormalizedPoint(10.0, 20.0);
      expect(a.lerpTo(b, 0.0), a);
      expect(a.lerpTo(b, 1.0), b);
      final mid = a.lerpTo(b, 0.5);
      expect(mid.x, closeTo(5.0, 1e-9));
      expect(mid.y, closeTo(10.0, 1e-9));
    });

    test('value equality', () {
      expect(const NormalizedPoint(0.1, 0.2), const NormalizedPoint(0.1, 0.2));
      expect(
        const NormalizedPoint(0.1, 0.2).hashCode,
        const NormalizedPoint(0.1, 0.2).hashCode,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // LetterDefinition validation
  // ---------------------------------------------------------------------------

  group('LetterDefinition.validate', () {
    test('valid single-stroke letter passes', () {
      final def = singleStrokeLetter(
        a: const NormalizedPoint(0.0, 0.0),
        b: const NormalizedPoint(1.0, 1.0),
        // Unit vector pointing down-right: (0.6, 0.8) has magnitude 1.0.
        firstDirection: const NormalizedPoint(0.6, 0.8),
      );
      expect(def.validate(), isEmpty);
    });

    test('non-A–Z letter is rejected', () {
      const def = LetterDefinition(
        letter: '1',
        strokes: <LetterStroke>[
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(1.0, 1.0),
            ],
            // Unit vector: magnitude 1.0. Required so validation isolates
            // the letter-name failure we actually want to assert.
            firstDirection: NormalizedPoint(0.6, 0.8),
          ),
        ],
      );
      expect(def.validate()['letter'], isNotNull);
    });

    test('empty strokes rejected', () {
      const def = LetterDefinition(letter: 'A', strokes: <LetterStroke>[]);
      expect(def.validate()['strokes'], isNotNull);
    });

    test('single-point stroke rejected', () {
      const def = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: <NormalizedPoint>[NormalizedPoint(0.0, 0.0)],
            firstDirection: NormalizedPoint(1.0, 0.0),
          ),
        ],
      );
      expect(
        def.validate().keys.any((k) => k.startsWith('strokes[0]')),
        isTrue,
      );
    });

    test('consecutive identical points rejected', () {
      const def = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(1.0, 1.0),
            ],
            firstDirection: NormalizedPoint(0.6, 0.8),
          ),
        ],
      );
      expect(def.validate().keys.any((k) => k.contains('points[1]')), isTrue);
    });

    test('non-unit firstDirection is rejected', () {
      // (1.0, 1.0) has magnitude sqrt(2) ≈ 1.414 — well outside the ±0.05
      // tolerance around 1.0. This test replaces the old assumption that
      // (1.0, 1.0) is a valid "down-right" direction.
      const def = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(1.0, 1.0),
            ],
            firstDirection: NormalizedPoint(1.0, 1.0),
          ),
        ],
      );
      expect(
        def.validate().keys.any((k) => k.contains('firstDirection')),
        isTrue,
      );
    });

    test('zero-length firstDirection is rejected', () {
      const def = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(1.0, 1.0),
            ],
            firstDirection: NormalizedPoint(0.0, 0.0),
          ),
        ],
      );
      expect(
        def.validate().keys.any((k) => k.contains('firstDirection')),
        isTrue,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Registry
  // ---------------------------------------------------------------------------

  group('kLetterDefinitions registry', () {
    test('contains A with three strokes', () {
      final a = kLetterDefinitions['A'];
      expect(a, isNotNull);
      expect(a!.strokes.length, 3);
    });

    test('A passes its own validation', () {
      expect(kLetterDefinitions['A']!.validate(), isEmpty);
    });

    test('every registered letter passes validation', () {
      for (final entry in kLetterDefinitions.entries) {
        expect(
          entry.value.validate(),
          isEmpty,
          reason: 'Letter ${entry.key} failed validation',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // Evaluator — empty / degenerate inputs
  // ---------------------------------------------------------------------------

  group('evaluateLetter — empty and degenerate input', () {
    final straight = singleStrokeLetter(
      a: const NormalizedPoint(0.0, 0.5),
      b: const NormalizedPoint(1.0, 0.5),
      firstDirection: const NormalizedPoint(1.0, 0.0),
    );

    test('empty user points per stroke → all strokes incomplete', () {
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, const <int, List<NormalizedPoint>>{}),
        tolerance: 0.05,
      );
      expect(result.isComplete, isFalse);
      expect(result.completedStrokes, 0);
      expect(result.activeStrokeIndex, 0);
      expect(result.strokeEvaluations.first.coverage, 0.0);
      expect(result.strokeEvaluations.first.landingHit, isFalse);
    });

    test('non-finite user points reject the affected stroke as incomplete', () {
      // The evaluator's contract: any non-finite point causes the whole
      // stroke to be rejected as incomplete. It does NOT filter the bad
      // points out (that would fabricate an artificial segment between the
      // points before and after the bad one).
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: <NormalizedPoint>[
            const NormalizedPoint(double.nan, 0.5),
            const NormalizedPoint(0.5, double.infinity),
            const NormalizedPoint(0.5, 0.5),
          ],
        }),
        tolerance: 0.05,
      );
      final s = result.strokeEvaluations.first;
      expect(s.isComplete, isFalse);
      expect(s.coverage, 0.0);
      expect(s.startHit, isFalse);
      expect(s.landingHit, isFalse);
      expect(s.directionScore, 0.0);
      expect(s.strayFraction, 0.0);
      expect(result.completedStrokes, 0);
      expect(result.isComplete, isFalse);
    });

    test('non-positive tolerance does not crash', () {
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: <NormalizedPoint>[const NormalizedPoint(0.5, 0.5)],
        }),
        tolerance: 0.0,
      );
      final s = result.strokeEvaluations.first;
      expect(s.coverage, inInclusiveRange(0.0, 1.0));
      expect(s.isComplete, isFalse);
    });

    test('excessively large tolerance is clamped', () {
      // The evaluator clamps tolerance above `kMaxNormalizedTolerance`
      // (0.25) down to that value. A single tap in the middle of a
      // full-length horizontal stroke must NOT be enough to complete it
      // even with a so-called "huge" tolerance, because:
      //   • the start-hit and landing-hit checks are still required, and
      //   • the direction score with a single point is 0.0.
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: <NormalizedPoint>[const NormalizedPoint(0.5, 0.5)],
        }),
        tolerance: 1e6, // Way beyond kMaxNormalizedTolerance.
      );
      final s = result.strokeEvaluations.first;
      expect(s.isComplete, isFalse);
      // Sanity: coverage with a single mid-point must not be 1.0 even
      // under a clamped tolerance, because the line spans the whole 0..1
      // range and a single tap only covers the middle slice.
      expect(s.coverage, lessThan(1.0));
    });

    test(
      'degenerate stroke (one point) returns incomplete without throwing',
      () {
        const degenerate = LetterDefinition(
          letter: 'A',
          strokes: <LetterStroke>[
            LetterStroke(
              points: <NormalizedPoint>[NormalizedPoint(0.5, 0.5)],
              firstDirection: NormalizedPoint(1.0, 0.0),
            ),
          ],
        );
        final result = evaluateLetter(
          letter: degenerate,
          userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
            0: <NormalizedPoint>[const NormalizedPoint(0.5, 0.5)],
          }),
          tolerance: 0.05,
        );
        expect(result.strokeEvaluations.first.isComplete, isFalse);
      },
    );

    test('out-of-bounds target coordinates are rejected', () {
      // A target coordinate at 10.0 is finite but far beyond the
      // evaluator's safe bound (`kMaxTargetCoordinateMagnitude = 2.0`).
      // The whole letter must be treated as invalid.
      const outOfBounds = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(10.0, 0.5),
            ],
            firstDirection: NormalizedPoint(1.0, 0.0),
          ),
        ],
      );
      // Even a perfect user trace along the chord must not complete the
      // stroke — the target geometry is untrustworthy.
      final perfect = straightLineSamples(
        a: const NormalizedPoint(0.0, 0.0),
        b: const NormalizedPoint(10.0, 0.5),
      );
      final result = evaluateLetter(
        letter: outOfBounds,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: perfect,
        }),
        tolerance: 0.05,
      );
      expect(result.isComplete, isFalse);
      expect(result.completedStrokes, 0);
      expect(result.activeStrokeIndex, 0);
      expect(result.strokeEvaluations.first.isComplete, isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // Evaluator — straight-line completion
  // ---------------------------------------------------------------------------

  group('evaluateLetter — straight line completion', () {
    final straight = singleStrokeLetter(
      a: const NormalizedPoint(0.2, 0.5),
      b: const NormalizedPoint(0.8, 0.5),
      firstDirection: const NormalizedPoint(1.0, 0.0),
    );

    test('perfect trace completes the stroke', () {
      final perfect = straightLineSamples(
        a: const NormalizedPoint(0.2, 0.5),
        b: const NormalizedPoint(0.8, 0.5),
      );
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: perfect,
        }),
        tolerance: 0.03,
      );
      final s = result.strokeEvaluations.first;
      expect(s.isComplete, isTrue);
      expect(s.coverage, closeTo(1.0, 0.01));
      expect(s.startHit, isTrue);
      expect(s.landingHit, isTrue);
      expect(
        s.directionScore,
        greaterThanOrEqualTo(kDirectionalCompletionThreshold),
      );
      expect(s.strayFraction, closeTo(0.0, 0.01));
    });

    test('trace that stops halfway does not complete', () {
      final halfway = straightLineSamples(
        a: const NormalizedPoint(0.2, 0.5),
        b: const NormalizedPoint(0.5, 0.5),
      );
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: halfway,
        }),
        tolerance: 0.03,
      );
      final s = result.strokeEvaluations.first;
      expect(s.isComplete, isFalse);
      expect(s.landingHit, isFalse);
    });

    test('trace near start but not reaching the end has no landing hit', () {
      final circle = <NormalizedPoint>[
        for (int i = 0; i < 40; i++)
          NormalizedPoint(0.22 + 0.02 * (i / 40.0), 0.50 + 0.02 * (i / 40.0)),
      ];
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: circle,
        }),
        tolerance: 0.03,
      );
      final s = result.strokeEvaluations.first;
      expect(s.isComplete, isFalse);
      expect(s.landingHit, isFalse);
    });

    test('trace far from stroke is stray-heavy', () {
      final stray = straightLineSamples(
        a: const NormalizedPoint(0.2, 0.9),
        b: const NormalizedPoint(0.8, 0.9),
      );
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: stray,
        }),
        tolerance: 0.03,
      );
      final s = result.strokeEvaluations.first;
      expect(s.strayFraction, greaterThan(0.9));
      expect(s.isComplete, isFalse);
    });

    test('reverse-direction trace does not complete', () {
      // Trace from the stroke's END back to its START. Coverage and
      // start/landing hits will be satisfied (the polyline passes through
      // both ends), but the direction score must fail.
      final reversed = straightLineSamples(
        a: const NormalizedPoint(0.8, 0.5),
        b: const NormalizedPoint(0.2, 0.5),
      );
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: reversed,
        }),
        tolerance: 0.03,
      );
      final s = result.strokeEvaluations.first;

      expect(s.isComplete, isFalse);
      expect(s.directionScore, lessThan(kDirectionalCompletionThreshold));
      expect(s.isComplete, isFalse);
      expect(s.directionScore, lessThan(kDirectionalCompletionThreshold));
    });

    test(
      'sparse two-point tracing is enough when both endpoints are touched',
      () {
        // Only two finger events — start and end. The continuous polyline
        // between them covers the full straight stroke, so this must
        // complete. This is the regression test for the sparse-onPanUpdate
        // bug that motivated the segment-based coverage rewrite.
        final twoPoints = <NormalizedPoint>[
          const NormalizedPoint(0.2, 0.5),
          const NormalizedPoint(0.8, 0.5),
        ];
        final result = evaluateLetter(
          letter: straight,
          userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
            0: twoPoints,
          }),
          tolerance: 0.03,
        );
        final s = result.strokeEvaluations.first;
        expect(s.isComplete, isTrue);
        expect(s.coverage, closeTo(1.0, 0.01));
        expect(s.startHit, isTrue);
        expect(s.landingHit, isTrue);
      },
    );

    test('a clean trace with one out-of-path detour still completes', () {
      final clean = straightLineSamples(
        a: const NormalizedPoint(0.2, 0.5),
        b: const NormalizedPoint(0.8, 0.5),
        count: 36,
      );
      final combined = <NormalizedPoint>[
        ...clean,
        const NormalizedPoint(0.5, 0.95),
        const NormalizedPoint(0.5, 0.05),
        const NormalizedPoint(0.5, 0.95),
        const NormalizedPoint(0.5, 0.05),
      ];
      final result = evaluateLetter(
        letter: straight,
        userPointsPerStroke: perStroke(1, <int, List<NormalizedPoint>>{
          0: combined,
        }),
        tolerance: 0.03,
      );
      final s = result.strokeEvaluations.first;
      expect(s.strayFraction, greaterThan(0.0));
      expect(s.isComplete, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // Evaluator — in-order completion
  // ---------------------------------------------------------------------------

  group('evaluateLetter — stroke ordering', () {
    // A two-stroke "L" for ordering tests: vertical stroke, then horizontal.
    // All firstDirection values are unit vectors.
    const twoStrokeLetter = LetterDefinition(
      letter: 'A', // the letter character itself is irrelevant for this test
      strokes: <LetterStroke>[
        LetterStroke(
          points: <NormalizedPoint>[
            NormalizedPoint(0.3, 0.2),
            NormalizedPoint(0.3, 0.8),
          ],
          firstDirection: NormalizedPoint(0.0, 1.0),
        ),
        LetterStroke(
          points: <NormalizedPoint>[
            NormalizedPoint(0.3, 0.8),
            NormalizedPoint(0.8, 0.8),
          ],
          firstDirection: NormalizedPoint(1.0, 0.0),
        ),
      ],
    );

    test('completing stroke 0 only → completedStrokes 1', () {
      final points = straightLineSamples(
        a: const NormalizedPoint(0.3, 0.2),
        b: const NormalizedPoint(0.3, 0.8),
      );
      final result = evaluateLetter(
        letter: twoStrokeLetter,
        userPointsPerStroke: perStroke(2, <int, List<NormalizedPoint>>{
          0: points,
        }),
        tolerance: 0.03,
      );
      expect(result.completedStrokes, 1);
      expect(result.activeStrokeIndex, 1);
      expect(result.isComplete, isFalse);
    });

    test('completing stroke 1 only (out of order) does not advance', () {
      final points = straightLineSamples(
        a: const NormalizedPoint(0.3, 0.8),
        b: const NormalizedPoint(0.8, 0.8),
      );
      final result = evaluateLetter(
        letter: twoStrokeLetter,
        userPointsPerStroke: perStroke(2, <int, List<NormalizedPoint>>{
          1: points,
        }),
        tolerance: 0.03,
      );
      // Stroke 1 alone may register as individually complete, but
      // `completedStrokes` must not jump past stroke 0.
      expect(result.completedStrokes, 0);
      expect(result.activeStrokeIndex, 0);
      expect(result.isComplete, isFalse);
    });

    test(
      'separate strokes cannot receive credit from another stroke\'s points',
      () {
        // Put BOTH strokes' traces (in the wrong order) into stroke 0's
        // list, and leave stroke 1's list empty. Even though stroke 0's
        // polyline physically covers both the vertical and horizontal legs,
        // stroke 1 must still be incomplete — points scoped to stroke 0
        // must never contribute to stroke 1's coverage.
        final bothInStrokeZero = <NormalizedPoint>[
          ...straightLineSamples(
            a: const NormalizedPoint(0.3, 0.8),
            b: const NormalizedPoint(0.8, 0.8),
          ),
          ...straightLineSamples(
            a: const NormalizedPoint(0.3, 0.2),
            b: const NormalizedPoint(0.3, 0.8),
          ),
        ];
        final result = evaluateLetter(
          letter: twoStrokeLetter,
          userPointsPerStroke: perStroke(2, <int, List<NormalizedPoint>>{
            0: bothInStrokeZero,
          }),
          tolerance: 0.03,
        );
        expect(result.strokeEvaluations[0].isComplete, isTrue);
        expect(result.strokeEvaluations[1].isComplete, isFalse);
        expect(result.completedStrokes, 1);
        expect(result.isComplete, isFalse);
      },
    );

    test('completing both strokes in order → letter complete', () {
      final first = straightLineSamples(
        a: const NormalizedPoint(0.3, 0.2),
        b: const NormalizedPoint(0.3, 0.8),
      );
      final second = straightLineSamples(
        a: const NormalizedPoint(0.3, 0.8),
        b: const NormalizedPoint(0.8, 0.8),
      );
      final result = evaluateLetter(
        letter: twoStrokeLetter,
        userPointsPerStroke: perStroke(2, <int, List<NormalizedPoint>>{
          0: first,
          1: second,
        }),
        tolerance: 0.03,
      );
      expect(result.completedStrokes, 2);
      expect(result.activeStrokeIndex, 2);
      expect(result.isComplete, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // Evaluator — real Letter A integration
  // ---------------------------------------------------------------------------

  group('evaluateLetter — real Letter A', () {
    final a = kLetterDefinitions['A']!;

    /// Traces a single stroke of the real letter A and returns the point
    /// list for that stroke. The caller passes the list into the correct
    /// slot of `userPointsPerStroke`.
    List<NormalizedPoint> strokeTrace(
      LetterStroke stroke, {
      int count = 40,
      double startInset = 0.0,
      double endInset = 0.0,
    }) {
      final samples = <NormalizedPoint>[];
      for (int i = 0; i < count; i++) {
        final t = i / (count - 1);
        final insetted = startInset + t * (1.0 - startInset - endInset);
        final int segmentCount = stroke.points.length - 1;
        final double segmentT = insetted * segmentCount;
        final int segIdx = segmentT.floor().clamp(0, segmentCount - 1).toInt();
        final double localT = (segmentT - segIdx).clamp(0.0, 1.0).toDouble();
        samples.add(
          stroke.points[segIdx].lerpTo(stroke.points[segIdx + 1], localT),
        );
      }
      return samples;
    }

    test('tracing all three strokes in order completes the letter', () {
      final result = evaluateLetter(
        letter: a,
        userPointsPerStroke: <List<NormalizedPoint>>[
          strokeTrace(a.strokes[0]),
          strokeTrace(a.strokes[1]),
          strokeTrace(a.strokes[2]),
        ],
        tolerance: 0.05,
      );
      expect(result.completedStrokes, 3);
      expect(result.isComplete, isTrue);
    });

    test('tracing only the first two strokes → completedStrokes 2', () {
      final result = evaluateLetter(
        letter: a,
        userPointsPerStroke: perStroke(3, <int, List<NormalizedPoint>>{
          0: strokeTrace(a.strokes[0]),
          1: strokeTrace(a.strokes[1]),
        }),
        tolerance: 0.05,
      );
      expect(result.completedStrokes, 2);
      expect(result.activeStrokeIndex, 2);
      expect(result.isComplete, isFalse);
    });

    test('tracing only the first stroke does not complete stroke 2', () {
      final result = evaluateLetter(
        letter: a,
        userPointsPerStroke: perStroke(3, <int, List<NormalizedPoint>>{
          0: strokeTrace(a.strokes[0]),
        }),
        tolerance: 0.05,
      );
      expect(result.completedStrokes, 1);
      expect(result.activeStrokeIndex, 1);
      expect(result.isComplete, isFalse);
    });

    test('each stroke individually traces to completion', () {
      for (int i = 0; i < a.strokes.length; i++) {
        // Supply a proper trace for every stroke up to and including i;
        // strokes after i get empty lists. This preserves the evaluator's
        // in-order completion contract: stroke i can only be credited once
        // all strokes before it are also complete.
        final perStrokePoints = <List<NormalizedPoint>>[];
        for (int j = 0; j < a.strokes.length; j++) {
          perStrokePoints.add(
            j <= i ? strokeTrace(a.strokes[j]) : <NormalizedPoint>[],
          );
        }
        final result = evaluateLetter(
          letter: a,
          userPointsPerStroke: perStrokePoints,
          tolerance: 0.05,
        );
        expect(
          result.strokeEvaluations[i].isComplete,
          isTrue,
          reason: 'Stroke $i should be complete on its own trace',
        );
        expect(
          result.completedStrokes,
          i + 1,
          reason:
              'Strokes 0..$i should be complete after tracing them in order',
        );
      }
    });
  });
}
