// test/features/learning/tracing/engine/letter_tracing_controller_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/learning/tracing/engine/letter_tracing_controller.dart';
import 'package:toddl_ar/features/learning/tracing/engine/tracing_evaluator.dart';
import 'package:toddl_ar/features/learning/tracing/models/letter_stroke.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Fixtures and helpers
  // ---------------------------------------------------------------------------

  /// Returns a fresh mutable copy of [source].
  ///
  /// The registry entries in `kLetterDefinitions` are `const`, so their
  /// inner lists are actually immutable at the Dart level. The snapshot
  /// immunity tests need a genuinely mutable fixture to mutate after
  /// construction, which this helper builds.
  LetterDefinition freshMutableCopy(LetterDefinition source) {
    return LetterDefinition(
      letter: source.letter,
      strokes: <LetterStroke>[
        for (final LetterStroke stroke in source.strokes)
          LetterStroke(
            points: <NormalizedPoint>[...stroke.points],
            firstDirection: stroke.firstDirection,
          ),
      ],
    );
  }

  /// Returns the first stroke of [letter].
  LetterStroke firstStrokeOf(LetterDefinition letter) => letter.strokes.first;

  /// Returns a dense trace along [stroke]'s own polyline, from its start to
  /// its end, sampled at [count] points.
  ///
  /// Used to feed the controller a plausible "child traces this stroke"
  /// gesture in tests.
  List<NormalizedPoint> traceStroke(LetterStroke stroke, {int count = 40}) {
    final List<NormalizedPoint> samples = <NormalizedPoint>[];
    for (int i = 0; i < count; i++) {
      final double t = i / (count - 1);
      final int segmentCount = stroke.points.length - 1;
      final double segmentT = t * segmentCount;
      final int segIdx = segmentT.floor().clamp(0, segmentCount - 1).toInt();
      final double localT = (segmentT - segIdx).clamp(0.0, 1.0).toDouble();
      samples.add(
        stroke.points[segIdx].lerpTo(stroke.points[segIdx + 1], localT),
      );
    }
    return samples;
  }

  /// Feeds [points] to [controller] as a single gesture, using a canvas
  /// size of `1.0 × 1.0` so `localDx`/`localDy` are already normalized.
  void runGesture(
    LetterTracingController controller,
    List<NormalizedPoint> points,
  ) {
    if (points.isEmpty) return;
    final NormalizedPoint first = points.first;
    controller.startStroke(
      localDx: first.x,
      localDy: first.y,
      canvasWidth: 1.0,
      canvasHeight: 1.0,
    );
    for (int i = 1; i < points.length; i++) {
      final NormalizedPoint p = points[i];
      controller.updateStroke(
        localDx: p.x,
        localDy: p.y,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
    }
    controller.endStroke();
  }

  /// A small synthetic single-stroke letter for tests that only need
  /// "one stroke from A to B". Uses a unit direction vector.
  LetterDefinition singleStrokeLetter({
    required NormalizedPoint a,
    required NormalizedPoint b,
    NormalizedPoint firstDirection = const NormalizedPoint(1.0, 0.0),
    int segments = 4,
  }) {
    final List<NormalizedPoint> points = <NormalizedPoint>[
      for (int i = 0; i <= segments; i++) a.lerpTo(b, i / segments),
    ];
    return LetterDefinition(
      letter: 'A',
      strokes: <LetterStroke>[
        LetterStroke(points: points, firstDirection: firstDirection),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Construction
  // ---------------------------------------------------------------------------

  group('construction', () {
    test('fresh valid controller is not complete with stroke 0 active', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      expect(c.isLetterValid, isTrue);
      expect(c.isLetterComplete, isFalse);
      expect(c.completedStrokes, 0);
      expect(c.activeStrokeIndex, 0);
      expect(c.isStrokeInProgress, isFalse);
      expect(c.evaluation.strokeEvaluations.length, 3);
      expect(c.userPointsForStroke(0), isEmpty);
      expect(c.userPointsForStroke(1), isEmpty);
      expect(c.userPointsForStroke(2), isEmpty);
    });

    test('out-of-range userPointsForStroke returns empty list', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      expect(c.userPointsForStroke(-1), isEmpty);
      expect(c.userPointsForStroke(99), isEmpty);
    });

    test('evaluation strokeEvaluations length matches the letter', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      expect(c.evaluation.strokeEvaluations.length, 3);
    });
  });

  // ---------------------------------------------------------------------------
  // Letter validity
  // ---------------------------------------------------------------------------

  group('letter validity', () {
    test('valid A letter sets isLetterValid true', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      expect(c.isLetterValid, isTrue);
    });

    test('empty strokes sets isLetterValid false without throwing', () {
      final LetterDefinition invalid = LetterDefinition(
        letter: 'A',
        strokes: const <LetterStroke>[],
      );
      final LetterTracingController c = LetterTracingController(
        letter: invalid,
      );
      expect(c.isLetterValid, isFalse);
      expect(c.isLetterComplete, isFalse);
      expect(c.activeStrokeIndex, 0);
      expect(c.completedStrokes, 0);
    });

    test('non-A-Z name sets isLetterValid false without throwing', () {
      final LetterDefinition invalid = LetterDefinition(
        letter: '1',
        strokes: <LetterStroke>[
          LetterStroke(
            points: const <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(1.0, 1.0),
            ],
            firstDirection: const NormalizedPoint(0.6, 0.8),
          ),
        ],
      );
      final LetterTracingController c = LetterTracingController(
        letter: invalid,
      );
      expect(c.isLetterValid, isFalse);
    });

    test('degenerate stroke sets isLetterValid false without throwing', () {
      final LetterDefinition invalid = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: const <NormalizedPoint>[NormalizedPoint(0.5, 0.5)],
            firstDirection: const NormalizedPoint(1.0, 0.0),
          ),
        ],
      );
      final LetterTracingController c = LetterTracingController(
        letter: invalid,
      );
      expect(c.isLetterValid, isFalse);
    });

    test('non-finite target coordinate sets isLetterValid false', () {
      final LetterDefinition invalid = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: const <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(double.nan, 0.5),
            ],
            firstDirection: const NormalizedPoint(1.0, 0.0),
          ),
        ],
      );
      final LetterTracingController c = LetterTracingController(
        letter: invalid,
      );
      expect(c.isLetterValid, isFalse);
    });

    test('target coordinate exceeding kMaxTargetCoordinateMagnitude '
        'sets isLetterValid false', () {
      // 3.0 is finite but > kMaxTargetCoordinateMagnitude (2.0). Proves
      // the second validity check runs independently of validate().
      final LetterDefinition invalid = LetterDefinition(
        letter: 'A',
        strokes: <LetterStroke>[
          LetterStroke(
            points: const <NormalizedPoint>[
              NormalizedPoint(0.0, 0.0),
              NormalizedPoint(3.0, 0.5),
            ],
            firstDirection: const NormalizedPoint(1.0, 0.0),
          ),
        ],
      );
      final LetterTracingController c = LetterTracingController(
        letter: invalid,
      );
      expect(c.isLetterValid, isFalse);
    });

    test('isLetterValid is true only for a genuinely traceable letter', () {
      // Sanity: kLetterDefinitions['A'] passes both checks.
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      expect(c.isLetterValid, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // Invalid letter is inert
  // ---------------------------------------------------------------------------

  group('invalid letter is inert', () {
    LetterTracingController makeInvalid() {
      return LetterTracingController(
        letter: LetterDefinition(letter: 'A', strokes: const <LetterStroke>[]),
      );
    }

    test('startStroke on invalid letter does not throw and does nothing', () {
      final LetterTracingController c = makeInvalid();
      int notifications = 0;
      c.addListener(() => notifications++);

      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );

      expect(c.isStrokeInProgress, isFalse);
      expect(c.userPointsForStroke(0), isEmpty);
      expect(notifications, 0);
    });

    test('updateStroke on invalid letter does not throw and does nothing', () {
      final LetterTracingController c = makeInvalid();
      int notifications = 0;
      c.addListener(() => notifications++);

      c.updateStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );

      expect(c.userPointsForStroke(0), isEmpty);
      expect(notifications, 0);
    });

    test('endStroke on invalid letter does not throw and does nothing', () {
      final LetterTracingController c = makeInvalid();
      int notifications = 0;
      c.addListener(() => notifications++);

      c.endStroke();

      expect(notifications, 0);
    });

    test('reset on invalid letter does not throw and does nothing', () {
      final LetterTracingController c = makeInvalid();
      int notifications = 0;
      c.addListener(() => notifications++);

      c.reset();

      expect(notifications, 0);
    });

    test('invalid letter stays inert after many attempted appends', () {
      final LetterTracingController c = makeInvalid();
      int notifications = 0;
      c.addListener(() => notifications++);

      for (int i = 0; i < 50; i++) {
        c.startStroke(
          localDx: 0.5,
          localDy: 0.5,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
        c.updateStroke(
          localDx: 0.5,
          localDy: 0.5,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
        c.endStroke();
      }

      expect(c.isLetterValid, isFalse);
      expect(c.userPointsForStroke(0), isEmpty);
      expect(c.isLetterComplete, isFalse);
      expect(notifications, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // Snapshot immunity
  // ---------------------------------------------------------------------------

  group('snapshot immunity', () {
    test('mutating the original letter\'s stroke count does not affect the '
        'controller', () {
      final LetterDefinition original = freshMutableCopy(
        kLetterDefinitions['A']!,
      );
      final LetterTracingController c = LetterTracingController(
        letter: original,
      );

      // Mutate the caller's copy after construction.
      original.strokes.clear();
      original.strokes.add(
        LetterStroke(
          points: const <NormalizedPoint>[
            NormalizedPoint(0.0, 0.0),
            NormalizedPoint(1.0, 1.0),
          ],
          firstDirection: const NormalizedPoint(0.6, 0.8),
        ),
      );

      expect(c.isLetterValid, isTrue);
      expect(c.evaluation.strokeEvaluations.length, 3);
    });

    test('clearing the original letter\'s stroke points does not affect the '
        'controller', () {
      final LetterDefinition original = freshMutableCopy(
        kLetterDefinitions['A']!,
      );
      final LetterTracingController c = LetterTracingController(
        letter: original,
      );

      // Save a copy of the original stroke's points BEFORE clearing, so we
      // can trace along the shape the controller snapshotted at construction.
      final List<NormalizedPoint> originalFirstStrokePoints = <NormalizedPoint>[
        ...original.strokes[0].points,
      ];
      final NormalizedPoint originalFirstStrokeDirection =
          original.strokes[0].firstDirection;

      // Clear the caller's points. This must not affect the controller's
      // defensive snapshot.
      original.strokes[0].points.clear();

      expect(c.isLetterValid, isTrue);

      // Trace a stroke whose geometry matches the pre-clear snapshot.
      // Because the controller snapshotted the original points, this trace
      // covers the snapshotted stroke and it completes.
      runGesture(
        c,
        traceStroke(
          LetterStroke(
            points: originalFirstStrokePoints,
            firstDirection: originalFirstStrokeDirection,
          ),
        ),
      );

      expect(c.evaluation.strokeEvaluations[0].isComplete, isTrue);
    });

    test('replacing a stroke point with non-finite does not affect the '
        'controller', () {
      final LetterDefinition original = freshMutableCopy(
        kLetterDefinitions['A']!,
      );
      final LetterTracingController c = LetterTracingController(
        letter: original,
      );

      original.strokes[0].points[2] = const NormalizedPoint(double.nan, 0.5);

      expect(c.isLetterValid, isTrue);
    });

    test('appending an out-of-bounds point does not affect the controller '
        'or flip isLetterValid to false', () {
      final LetterDefinition original = freshMutableCopy(
        kLetterDefinitions['A']!,
      );
      final LetterTracingController c = LetterTracingController(
        letter: original,
      );

      original.strokes[0].points.add(const NormalizedPoint(10.0, 10.0));

      expect(c.isLetterValid, isTrue);
      expect(c.evaluation.strokeEvaluations.length, 3);
    });

    test('replacing a stroke\'s firstDirection does not affect the '
        'controller', () {
      final LetterDefinition original = freshMutableCopy(
        kLetterDefinitions['A']!,
      );
      final LetterTracingController c = LetterTracingController(
        letter: original,
      );

      original.strokes[0] = LetterStroke(
        points: original.strokes[0].points,
        firstDirection: const NormalizedPoint(0.0, 0.0),
      );

      expect(c.isLetterValid, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // Normalization
  // ---------------------------------------------------------------------------

  group('normalization', () {
    test('valid startStroke appends a normalized point', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5 * 320.0,
        localDy: 0.5 * 320.0,
        canvasWidth: 320.0,
        canvasHeight: 320.0,
      );
      // Only the gesture lock is set; points go into the locked stroke.
      expect(c.isStrokeInProgress, isTrue);
      final List<NormalizedPoint> points = c.activeStrokeUserPoints;
      expect(points.length, 1);
      expect(points.first.x, closeTo(0.5, 1e-9));
      expect(points.first.y, closeTo(0.5, 1e-9));
    });

    test('zero canvas width is a no-op', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 0.0,
        canvasHeight: 1.0,
      );
      expect(c.isStrokeInProgress, isFalse);
      expect(c.userPointsForStroke(0), isEmpty);
    });

    test('negative canvas height is a no-op', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: -1.0,
      );
      expect(c.isStrokeInProgress, isFalse);
    });

    test('non-finite canvas width is a no-op', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: double.nan,
        canvasHeight: 1.0,
      );
      expect(c.isStrokeInProgress, isFalse);
    });

    test('non-finite local coordinate is a no-op', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: double.infinity,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(c.isStrokeInProgress, isFalse);
    });

    test('out-of-bounds normalized point is dropped', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: -0.01,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(c.isStrokeInProgress, isFalse);
      expect(c.userPointsForStroke(0), isEmpty);
    });

    test('invalid startStroke does not block a later valid startStroke', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      // Invalid.
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 0.0,
        canvasHeight: 1.0,
      );
      expect(c.isStrokeInProgress, isFalse);
      // Valid.
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(c.isStrokeInProgress, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // Gesture completion lock
  // ---------------------------------------------------------------------------

  group('gesture completion lock', () {
    test('post-completion points are discarded, not appended', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );

      final List<NormalizedPoint> stroke0 = traceStroke(
        firstStrokeOf(kLetterDefinitions['A']!),
      );
      // Start the gesture and feed all of stroke 0.
      c.startStroke(
        localDx: stroke0.first.x,
        localDy: stroke0.first.y,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      for (int i = 1; i < stroke0.length; i++) {
        c.updateStroke(
          localDx: stroke0[i].x,
          localDy: stroke0[i].y,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
      }
      // Stroke 0 should now be complete.
      expect(c.evaluation.strokeEvaluations[0].isComplete, isTrue);

      final int pointsAfterCompletion = c.userPointsForStroke(0).length;

      // Extra points during the same gesture must be discarded.
      for (int i = 0; i < 5; i++) {
        c.updateStroke(
          localDx: 0.9,
          localDy: 0.1,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
      }

      expect(c.userPointsForStroke(0).length, pointsAfterCompletion);
      expect(c.userPointsForStroke(1), isEmpty);
      expect(c.evaluation.strokeEvaluations[0].isComplete, isTrue);
    });

    test('completed stroke cannot regress after post-completion points', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final List<NormalizedPoint> stroke0 = traceStroke(
        firstStrokeOf(kLetterDefinitions['A']!),
      );

      c.startStroke(
        localDx: stroke0.first.x,
        localDy: stroke0.first.y,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      for (int i = 1; i < stroke0.length; i++) {
        c.updateStroke(
          localDx: stroke0[i].x,
          localDy: stroke0[i].y,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
      }

      // Far-off points would ruin the stroke if appended — but they aren't.
      for (int i = 0; i < 10; i++) {
        c.updateStroke(
          localDx: 0.95,
          localDy: 0.05,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
      }

      expect(c.evaluation.strokeEvaluations[0].isComplete, isTrue);
    });

    test('new gesture after endStroke targets the next stroke', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final LetterDefinition a = kLetterDefinitions['A']!;

      runGesture(c, traceStroke(a.strokes[0]));
      expect(c.completedStrokes, 1);
      expect(c.activeStrokeIndex, 1);
      expect(c.userPointsForStroke(0).isNotEmpty, isTrue);

      final int stroke0CountAfterFirstGesture = c.userPointsForStroke(0).length;

      runGesture(c, traceStroke(a.strokes[1]));
      expect(c.completedStrokes, 2);
      expect(c.userPointsForStroke(1).isNotEmpty, isTrue);
      // Stroke 0's point list must not have grown.
      expect(c.userPointsForStroke(0).length, stroke0CountAfterFirstGesture);
    });

    test('activeStrokeUserPoints returns locked stroke during a '
        'post-completion gesture', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final List<NormalizedPoint> stroke0 = traceStroke(
        firstStrokeOf(kLetterDefinitions['A']!),
      );

      c.startStroke(
        localDx: stroke0.first.x,
        localDy: stroke0.first.y,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      for (int i = 1; i < stroke0.length; i++) {
        c.updateStroke(
          localDx: stroke0[i].x,
          localDy: stroke0[i].y,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
      }

      // Mid-gesture, activeStrokeUserPoints returns stroke 0's points
      // (the locked stroke), even though activeStrokeIndex has advanced.
      expect(c.activeStrokeIndex, 1);
      expect(c.activeStrokeUserPoints.isNotEmpty, isTrue);
      // After endStroke, activeStrokeUserPoints reflects stroke 1 (empty).
      c.endStroke();
      expect(c.activeStrokeUserPoints, isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // Notification behavior
  // ---------------------------------------------------------------------------

  group('notification behavior', () {
    test('every accepted point fires listeners', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      int notifications = 0;
      c.addListener(() => notifications++);

      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(notifications, 1);

      c.updateStroke(
        localDx: 0.6,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(notifications, 2);

      c.endStroke();
      expect(notifications, 3);
    });

    test('duplicate identical point fires listener', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      int notifications = 0;
      c.addListener(() => notifications++);

      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(notifications, 1);

      // Identical point. The evaluator's output is unchanged, but the
      // canvas still needs to repaint, so a notification must fire.
      c.updateStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(notifications, 2);
    });

    test('rejected point fires no listener', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );

      int notifications = 0;
      c.addListener(() => notifications++);

      c.updateStroke(
        localDx: double.nan,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(notifications, 0);
    });

    test('updateStroke after gesture completion fires no listener', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final List<NormalizedPoint> stroke0 = traceStroke(
        firstStrokeOf(kLetterDefinitions['A']!),
      );

      c.startStroke(
        localDx: stroke0.first.x,
        localDy: stroke0.first.y,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      for (int i = 1; i < stroke0.length; i++) {
        c.updateStroke(
          localDx: stroke0[i].x,
          localDy: stroke0[i].y,
          canvasWidth: 1.0,
          canvasHeight: 1.0,
        );
      }
      expect(c.evaluation.strokeEvaluations[0].isComplete, isTrue);

      int notifications = 0;
      c.addListener(() => notifications++);
      c.updateStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(notifications, 0);
    });

    test('endStroke fires exactly once when a gesture was active', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      int notifications = 0;
      c.addListener(() => notifications++);
      c.endStroke();
      expect(notifications, 1);
    });

    test('endStroke on idle controller fires no listener', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      int notifications = 0;
      c.addListener(() => notifications++);
      c.endStroke();
      expect(notifications, 0);
    });

    test('reset on non-empty session fires exactly once', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      int notifications = 0;
      c.addListener(() => notifications++);
      c.reset();
      expect(notifications, 1);
    });

    test('reset on empty session fires no listener', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      int notifications = 0;
      c.addListener(() => notifications++);
      c.reset();
      expect(notifications, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // Full completion
  // ---------------------------------------------------------------------------

  group('full completion', () {
    test('tracing all three strokes in order completes the letter', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final LetterDefinition a = kLetterDefinitions['A']!;
      for (final LetterStroke stroke in a.strokes) {
        runGesture(c, traceStroke(stroke));
      }
      expect(c.isLetterComplete, isTrue);
      expect(c.completedStrokes, 3);
    });

    test('tracing only the first two strokes leaves letter incomplete', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final LetterDefinition a = kLetterDefinitions['A']!;
      runGesture(c, traceStroke(a.strokes[0]));
      runGesture(c, traceStroke(a.strokes[1]));
      expect(c.isLetterComplete, isFalse);
      expect(c.completedStrokes, 2);
      expect(c.activeStrokeIndex, 2);
    });

    test('startStroke after full completion is a no-op', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final LetterDefinition a = kLetterDefinitions['A']!;
      for (final LetterStroke stroke in a.strokes) {
        runGesture(c, traceStroke(stroke));
      }
      expect(c.isLetterComplete, isTrue);

      int notifications = 0;
      c.addListener(() => notifications++);
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      expect(c.isStrokeInProgress, isFalse);
      expect(notifications, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // Reset
  // ---------------------------------------------------------------------------

  group('reset', () {
    test('reset after partial trace clears all state', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final LetterDefinition a = kLetterDefinitions['A']!;
      runGesture(c, traceStroke(a.strokes[0]));
      expect(c.completedStrokes, 1);
      expect(c.userPointsForStroke(0).isNotEmpty, isTrue);

      c.reset();

      expect(c.completedStrokes, 0);
      expect(c.activeStrokeIndex, 0);
      expect(c.isLetterComplete, isFalse);
      expect(c.isStrokeInProgress, isFalse);
      expect(c.userPointsForStroke(0), isEmpty);
      expect(c.userPointsForStroke(1), isEmpty);
      expect(c.userPointsForStroke(2), isEmpty);
    });

    test('reset after full completion returns letter to fresh state', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      final LetterDefinition a = kLetterDefinitions['A']!;
      for (final LetterStroke stroke in a.strokes) {
        runGesture(c, traceStroke(stroke));
      }
      expect(c.isLetterComplete, isTrue);

      c.reset();
      expect(c.isLetterComplete, isFalse);
      expect(c.completedStrokes, 0);
      expect(c.activeStrokeIndex, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // Collection protection
  // ---------------------------------------------------------------------------

  group('collection protection', () {
    test('userPointsForStroke returns an unmodifiable view', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      final List<NormalizedPoint> points = c.userPointsForStroke(0);
      expect(points, isNotEmpty);
      expect(
        () => points.add(const NormalizedPoint(0.9, 0.9)),
        throwsUnsupportedError,
      );
    });

    test('activeStrokeUserPoints returns an unmodifiable view', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      final List<NormalizedPoint> points = c.activeStrokeUserPoints;
      expect(
        () => points.add(const NormalizedPoint(0.9, 0.9)),
        throwsUnsupportedError,
      );
    });

    test('external mutation of a returned list does not affect the '
        'controller', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      c.startStroke(
        localDx: 0.5,
        localDy: 0.5,
        canvasWidth: 1.0,
        canvasHeight: 1.0,
      );
      final int before = c.userPointsForStroke(0).length;
      final List<NormalizedPoint> view = c.userPointsForStroke(0);
      try {
        view.add(const NormalizedPoint(0.9, 0.9));
      } catch (_) {
        // Expected: unmodifiable.
      }
      expect(c.userPointsForStroke(0).length, before);
    });
  });

  // ---------------------------------------------------------------------------
  // Dispose
  // ---------------------------------------------------------------------------

  group('dispose', () {
    test('dispose does not throw', () {
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(kLetterDefinitions['A']!),
      );
      expect(() => c.dispose(), returnsNormally);
    });
  });

  // ---------------------------------------------------------------------------
  // Gesture lock + validity interaction
  // ---------------------------------------------------------------------------

  group('gesture lock + validity interaction', () {
    test(
      'valid letter completes normally after an invalid one was created',
      () {
        // Construct an invalid controller first.
        final LetterTracingController invalid = LetterTracingController(
          letter: LetterDefinition(
            letter: 'A',
            strokes: const <LetterStroke>[],
          ),
        );
        expect(invalid.isLetterValid, isFalse);

        // Construct a valid controller. Its behavior must be unaffected by
        // the earlier invalid instance.
        final LetterTracingController valid = LetterTracingController(
          letter: freshMutableCopy(kLetterDefinitions['A']!),
        );
        expect(valid.isLetterValid, isTrue);

        final LetterDefinition a = kLetterDefinitions['A']!;
        for (final LetterStroke stroke in a.strokes) {
          runGesture(valid, traceStroke(stroke));
        }
        expect(valid.isLetterComplete, isTrue);
        expect(valid.completedStrokes, 3);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Synthetic single-stroke letter sanity
  // ---------------------------------------------------------------------------

  group('synthetic single-stroke letter', () {
    test('one-stroke letter completes after a single trace', () {
      final LetterDefinition single = singleStrokeLetter(
        a: const NormalizedPoint(0.2, 0.5),
        b: const NormalizedPoint(0.8, 0.5),
      );
      final LetterTracingController c = LetterTracingController(
        letter: freshMutableCopy(single),
      );
      expect(c.isLetterValid, isTrue);

      runGesture(c, traceStroke(single.strokes.first));

      expect(c.isLetterComplete, isTrue);
      expect(c.completedStrokes, 1);
    });
  });

  // ---------------------------------------------------------------------------
  // Evaluator constant sanity
  // ---------------------------------------------------------------------------

  group('evaluator constant sanity', () {
    test('kMaxTargetCoordinateMagnitude is positive and finite', () {
      // Locks in that the controller's validity check has a usable bound.
      expect(kMaxTargetCoordinateMagnitude.isFinite, isTrue);
      expect(kMaxTargetCoordinateMagnitude, greaterThan(0.0));
    });
  });
}
