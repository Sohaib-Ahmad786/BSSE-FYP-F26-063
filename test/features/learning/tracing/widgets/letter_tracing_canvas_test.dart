// test/features/learning/tracing/widgets/letter_tracing_canvas_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/learning/tracing/engine/letter_tracing_controller.dart';
import 'package:toddl_ar/features/learning/tracing/models/letter_stroke.dart';
import 'package:toddl_ar/features/learning/tracing/widgets/letter_tracing_canvas.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Fixtures
  // ---------------------------------------------------------------------------

  /// Returns a fresh mutable copy of [source].
  ///
  /// Used so tests never hand the registry's `const` letter to the canvas
  /// (avoiding any risk of a test mutating shared state, even though the
  /// canvas should never mutate its inputs).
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

  /// A minimal single-stroke horizontal letter for gesture tests.
  LetterDefinition singleStrokeLetter() {
    return LetterDefinition(
      letter: 'A',
      strokes: <LetterStroke>[
        LetterStroke(
          points: const <NormalizedPoint>[
            NormalizedPoint(0.2, 0.5),
            NormalizedPoint(0.4, 0.5),
            NormalizedPoint(0.6, 0.5),
            NormalizedPoint(0.8, 0.5),
          ],
          firstDirection: const NormalizedPoint(1.0, 0.0),
        ),
      ],
    );
  }

  /// Wraps [child] in a MaterialApp + Scaffold with a fixed-size box so
  /// widget tests have a deterministic layout.
  Widget host({required Widget child, Size size = const Size(400, 400)}) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: size.width, height: size.height, child: child),
        ),
      ),
    );
  }

  /// Pumps [count] frames at 16 ms each.
  ///
  /// The [LetterTracingCanvas] pulse animation runs continuously
  /// (`AnimationController.repeat(reverse: true)`), so `pumpAndSettle()`
  /// never resolves for any test that mounts the canvas. This helper
  /// advances a bounded number of frames instead, keeping the test
  /// deterministic while letting the controller's `setState`-driven
  /// rebuilds and the banner's `AnimatedContainer` complete.
  Future<void> pumpFrames(WidgetTester tester, int count) async {
    for (int i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// Pumps a single frame after a controller interaction, plus a short
  /// bounded window for `AnimatedContainer` / `AnimatedScale` transitions
  /// to reach their end state. 16 frames at 16 ms each ≈ 256 ms, which
  /// exceeds the 220 ms banner animation.
  Future<void> pumpAfterInteraction(WidgetTester tester) async {
    await tester.pump();
    await pumpFrames(tester, 16);
  }

  /// Finds the single [CustomPaint] produced by [LetterTracingCanvas] whose
  /// `painter` is non-null.
  ///
  /// Why a descendant + predicate finder rather than `find.byType(...).first`:
  /// the widget tree produced by `host(...)` also contains framework-internal
  /// `CustomPaint` widgets (inside `MaterialApp`, `Scaffold`, etc.), and those
  /// often carry a null `painter`. The `.first` in tree order therefore
  /// reliably selects a framework-internal `CustomPaint`, not the canvas's
  /// painter. Descending from [LetterTracingCanvas] and requiring a non-null
  /// `painter` narrows to the painter this widget actually owns.
  Finder findCanvasPainter() {
    return find.descendant(
      of: find.byType(LetterTracingCanvas),
      matching: find.byWidgetPredicate(
        (Widget w) => w is CustomPaint && w.painter != null,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Basic rendering
  // ---------------------------------------------------------------------------

  group('rendering', () {
    testWidgets('valid letter renders without exceptions', (tester) async {
      final LetterDefinition letter = freshMutableCopy(
        kLetterDefinitions['A']!,
      );
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      expect(tester.takeException(), isNull);
      expect(find.byType(LetterTracingCanvas), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);

      controller.dispose();
    });

    testWidgets('invalid letter renders safely without exceptions', (
      tester,
    ) async {
      final LetterDefinition invalid = LetterDefinition(
        letter: 'A',
        strokes: const <LetterStroke>[],
      );
      final LetterTracingController controller = LetterTracingController(
        letter: invalid,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: invalid, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      expect(tester.takeException(), isNull);
      expect(find.byType(LetterTracingCanvas), findsOneWidget);

      controller.dispose();
    });

    testWidgets('canvas inside a zero-size box does not throw', (tester) async {
      final LetterDefinition letter = freshMutableCopy(
        kLetterDefinitions['A']!,
      );
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          size: const Size(0, 0),
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      expect(tester.takeException(), isNull);

      controller.dispose();
    });
  });

  // ---------------------------------------------------------------------------
  // Gesture forwarding
  // ---------------------------------------------------------------------------

  group('gesture forwarding', () {
    testWidgets('pan start/update/end reaches the controller', (tester) async {
      final LetterDefinition letter = singleStrokeLetter();
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      final Finder canvasFinder = find.byType(LetterTracingCanvas);
      final Offset center = tester.getCenter(canvasFinder);

      // `startGesture` synthesizes a PointerDownEvent that the canvas's
      // raw `Listener.onPointerDown` receives directly. The `Listener`
      // does not participate in the gesture arena, so no `pumpAndSettle`
      // is needed to let the arena resolve — one `pump()` is enough to
      // deliver the controller's `notifyListeners`-driven `setState`.
      final TestGesture gesture = await tester.startGesture(
        center.translate(-120, 0),
      );
      await tester.pump();
      expect(controller.isStrokeInProgress, isTrue);

      await gesture.moveTo(center);
      await tester.pump();
      await gesture.moveTo(center.translate(120, 0));
      await tester.pump();

      await gesture.up();
      await pumpAfterInteraction(tester);

      expect(controller.isStrokeInProgress, isFalse);
      expect(controller.userPointsForStroke(0), isNotEmpty);

      controller.dispose();
    });

    testWidgets('user trace is rendered after a drawing gesture', (
      tester,
    ) async {
      final LetterDefinition letter = singleStrokeLetter();
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      final Finder canvasFinder = find.byType(LetterTracingCanvas);
      final Offset center = tester.getCenter(canvasFinder);

      final TestGesture gesture = await tester.startGesture(
        center.translate(-120, 0),
      );
      await tester.pump();
      await gesture.moveTo(center);
      await tester.pump();
      await gesture.moveTo(center.translate(120, 0));
      await tester.pump();
      await gesture.up();
      await pumpAfterInteraction(tester);

      // The controller recorded points; the canvas must have repainted
      // at least once after the gesture. Assert no exception was thrown
      // during painting, and that the user trace points are recorded.
      expect(tester.takeException(), isNull);
      expect(controller.userPointsForStroke(0), isNotEmpty);

      controller.dispose();
    });
  });

  // ---------------------------------------------------------------------------
  // Completion visual state
  // ---------------------------------------------------------------------------

  group('completion visual state', () {
    testWidgets('completing a stroke updates the canvas without exceptions', (
      tester,
    ) async {
      final LetterDefinition letter = singleStrokeLetter();
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      // Drive the controller directly to completion via its public API.
      // This isolates the canvas's visual-state response from gesture
      // simulation details.
      controller.startStroke(
        localDx: 0.2 * 400.0,
        localDy: 0.5 * 400.0,
        canvasWidth: 400.0,
        canvasHeight: 400.0,
      );
      for (int i = 1; i <= 20; i++) {
        final double x = (0.2 + (0.6 * i / 20)) * 400.0;
        controller.updateStroke(
          localDx: x,
          localDy: 0.5 * 400.0,
          canvasWidth: 400.0,
          canvasHeight: 400.0,
        );
      }
      controller.endStroke();
      await pumpAfterInteraction(tester);

      expect(tester.takeException(), isNull);
      // Letter has one stroke; completing it completes the letter.
      expect(controller.isLetterComplete, isTrue);

      controller.dispose();
    });
  });

  // ---------------------------------------------------------------------------
  // Controller reset
  // ---------------------------------------------------------------------------

  group('controller reset', () {
    testWidgets('reset clears the rendered user trace without exceptions', (
      tester,
    ) async {
      final LetterDefinition letter = singleStrokeLetter();
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      controller.startStroke(
        localDx: 0.2 * 400.0,
        localDy: 0.5 * 400.0,
        canvasWidth: 400.0,
        canvasHeight: 400.0,
      );
      controller.updateStroke(
        localDx: 0.6 * 400.0,
        localDy: 0.5 * 400.0,
        canvasWidth: 400.0,
        canvasHeight: 400.0,
      );
      controller.endStroke();
      await pumpAfterInteraction(tester);

      expect(controller.userPointsForStroke(0), isNotEmpty);

      controller.reset();
      await pumpAfterInteraction(tester);

      expect(tester.takeException(), isNull);
      expect(controller.userPointsForStroke(0), isEmpty);

      controller.dispose();
    });
  });

  // ---------------------------------------------------------------------------
  // Controller notification response
  // ---------------------------------------------------------------------------

  group('controller notification response', () {
    testWidgets('canvas rebuilds when the controller notifies', (tester) async {
      final LetterDefinition letter = singleStrokeLetter();
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      // Locate the CustomPaint whose painter is owned by
      // LetterTracingCanvas. The plain `find.byType(CustomPaint).first`
      // would land on a framework-internal CustomPaint (from MaterialApp /
      // Scaffold) whose painter is null, causing a null-check crash.
      final Finder canvasPainterFinder = findCanvasPainter();
      expect(canvasPainterFinder, findsOneWidget);

      final CustomPaint initialPaint = tester.widget<CustomPaint>(
        canvasPainterFinder,
      );
      expect(initialPaint.painter, isNotNull);
      final CustomPainter initialPainter = initialPaint.painter!;

      // Trigger a controller notification. This calls `setState` inside
      // the canvas, which rebuilds and constructs a new painter instance.
      controller.startStroke(
        localDx: 0.2 * 400.0,
        localDy: 0.5 * 400.0,
        canvasWidth: 400.0,
        canvasHeight: 400.0,
      );
      await pumpAfterInteraction(tester);

      // Re-fetch via the same finder. If the canvas rebuilt as a result of
      // the notification, `CustomPaint.painter` is now a fresh
      // `_LetterTracingPainter` instance, i.e. a different object identity.
      final Finder afterFinder = findCanvasPainter();
      expect(afterFinder, findsOneWidget);
      final CustomPaint afterPaint = tester.widget<CustomPaint>(afterFinder);
      expect(afterPaint.painter, isNotNull);
      expect(identical(afterPaint.painter, initialPainter), isFalse);

      controller.dispose();
    });
  });

  // ---------------------------------------------------------------------------
  // External controller ownership
  // ---------------------------------------------------------------------------

  group('external controller ownership', () {
    testWidgets('canvas does not dispose an externally-supplied controller', (
      tester,
    ) async {
      final LetterDefinition letter = singleStrokeLetter();
      final LetterTracingController controller = LetterTracingController(
        letter: letter,
      );

      await tester.pumpWidget(
        host(
          child: LetterTracingCanvas(letter: letter, controller: controller),
        ),
      );
      await pumpFrames(tester, 2);

      // Replacing the widget with an empty one unmounts the canvas.
      // After unmount, no canvas and no pulse animation are in the tree,
      // so `pump()` + a small bounded window is enough to observe the
      // unmount without needing to settle.
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SizedBox.shrink())),
      );
      await pumpFrames(tester, 2);

      // If the canvas had disposed the controller, calling a method on it
      // would throw. Adding a listener and getting a getter are safe on a
      // disposed ChangeNotifier in current Flutter, so we specifically
      // test that a mutating call still works.
      controller.startStroke(
        localDx: 20.0,
        localDy: 50.0,
        canvasWidth: 100.0,
        canvasHeight: 100.0,
      );

      expect(controller.isStrokeInProgress, isTrue);

      controller.endStroke();

      controller.dispose();
    });

    testWidgets(
      'swapping controllers detaches the old listener and attaches the new',
      (tester) async {
        final LetterDefinition letter = singleStrokeLetter();
        final LetterTracingController first = LetterTracingController(
          letter: letter,
        );
        final LetterTracingController second = LetterTracingController(
          letter: letter,
        );

        await tester.pumpWidget(
          host(
            child: LetterTracingCanvas(letter: letter, controller: first),
          ),
        );
        await pumpFrames(tester, 2);

        await tester.pumpWidget(
          host(
            child: LetterTracingCanvas(letter: letter, controller: second),
          ),
        );
        await pumpFrames(tester, 2);

        // --- Baseline BEFORE notifying `second` --------------------------
        //
        // Capture the painter identity right after the swap completes,
        // before any `notifyListeners` has fired on `second`. This is the
        // reference point for proving that `second`'s listener causes a
        // rebuild.
        final CustomPaint beforeSecondNotify = tester.widget<CustomPaint>(
          findCanvasPainter(),
        );
        expect(beforeSecondNotify.painter, isNotNull);
        final CustomPainter painterBeforeSecondNotify =
            beforeSecondNotify.painter!;

        // --- New listener is attached to `second` ------------------------
        //
        // `startStroke` on `second` triggers `notifyListeners()`. If the
        // canvas is listening to `second`, `_onControllerChanged` fires,
        // `setState` runs, `build()` runs again, and a new painter
        // instance is constructed. The identity change below proves the
        // new listener is attached.
        //
        // IMPORTANT: this uses a single `pump()` (zero time advanced) — NOT
        // `pumpAfterInteraction`. The canvas's pulse animation rebuilds the
        // `AnimatedBuilder`-wrapped `CustomPaint` on every tick, which would
        // produce a new painter instance regardless of the controller, and
        // would make this identity check trivially pass (and the parallel
        // old-listener check trivially fail). With `pump()` (zero duration),
        // the pulse does not tick, so any painter identity change is
        // attributable to the controller's `setState` alone.
        second.startStroke(
          localDx: 0.2 * 400.0,
          localDy: 0.5 * 400.0,
          canvasWidth: 400.0,
          canvasHeight: 400.0,
        );
        second.endStroke();
        await tester.pump();
        expect(tester.takeException(), isNull);

        final CustomPaint afterNewNotify = tester.widget<CustomPaint>(
          findCanvasPainter(),
        );
        expect(afterNewNotify.painter, isNotNull);
        expect(
          identical(afterNewNotify.painter, painterBeforeSecondNotify),
          isFalse,
          reason:
              'New controller listener must be attached: notifying the new '
              'controller must rebuild the canvas and produce a new painter '
              'instance.',
        );

        // This post-notify painter is the baseline for the old-listener
        // detach check below. Any subsequent controller-driven rebuild
        // would change it; a pulse-driven rebuild would also change it,
        // so the old-listener check also uses a single `pump()` to keep
        // the pulse out of the picture.
        final CustomPainter baselinePainter = afterNewNotify.painter!;

        // --- Old listener is detached from `first` -----------------------
        //
        // Trigger `notifyListeners()` on `first` via a valid public mutator.
        // `first` is a fresh, traceable controller with the same
        // `singleStrokeLetter` geometry, so `startStroke` with a valid
        // in-bounds point will call `_recomputeAndNotify()` and therefore
        // `notifyListeners()`. If the canvas is STILL listening to `first`
        // (i.e., the detach was broken), `_onControllerChanged` fires,
        // `setState` runs, and the painter is rebuilt — a new instance.
        // If the detach worked correctly, no rebuild occurs and the painter
        // identity is unchanged.
        //
        // Same reasoning as above: `pump()` (zero duration) is used so the
        // pulse cannot contribute a spurious painter change.
        first.startStroke(
          localDx: 0.2 * 400.0,
          localDy: 0.5 * 400.0,
          canvasWidth: 400.0,
          canvasHeight: 400.0,
        );
        first.endStroke();
        await tester.pump();

        final CustomPaint afterOldNotify = tester.widget<CustomPaint>(
          findCanvasPainter(),
        );
        expect(afterOldNotify.painter, isNotNull);
        expect(
          identical(afterOldNotify.painter, baselinePainter),
          isTrue,
          reason:
              'Old controller listener must be detached: notifying the '
              'replaced controller must not rebuild the canvas or produce '
              'a new painter instance.',
        );

        expect(tester.takeException(), isNull);

        first.dispose();
        second.dispose();
      },
    );
  });
}
