// test/features/learning/tracing/widgets/letter_tracing_canvas_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/learning/tracing/engine/letter_tracing_controller.dart';
import 'package:toddl_ar/features/learning/tracing/models/letter_stroke.dart';
import 'package:toddl_ar/features/learning/tracing/widgets/letter_tracing_canvas.dart';

/// Test-only subclass of [LetterTracingController] that exposes the
/// protected [ChangeNotifier.hasListeners] getter under a public name.
///
/// `hasListeners` is annotated `@protected`, so client code (including
/// widget tests) cannot read it directly without triggering
/// `invalid_use_of_protected_member`. Reading it from within a subclass is
/// the documented, analyzer-clean way to observe listener presence, and
/// this subclass is used exclusively from widget tests.
///
/// The subclass **adds no behavior** to [LetterTracingController]: it does
/// not override any method, does not touch any state, and does not
/// interfere with the canvas. It only re-exposes one boolean.
class _ObservableLetterTracingController extends LetterTracingController {
  _ObservableLetterTracingController({required super.letter});

  /// True when at least one listener is attached to this controller.
  ///
  /// Forwards to the protected [ChangeNotifier.hasListeners]. Callers of
  /// this getter only need to know whether the canvas is currently
  /// registered as a listener on this controller.
  bool get canvasListenerAttached => hasListeners;
}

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
        final _ObservableLetterTracingController first =
            _ObservableLetterTracingController(letter: letter);
        final _ObservableLetterTracingController second =
            _ObservableLetterTracingController(letter: letter);

        // Initially: no listeners on either controller.
        expect(first.canvasListenerAttached, isFalse);
        expect(second.canvasListenerAttached, isFalse);

        // --- Mount the canvas with `first` --------------------------------
        await tester.pumpWidget(
          host(
            child: LetterTracingCanvas(letter: letter, controller: first),
          ),
        );
        await pumpFrames(tester, 2);

        // `initState` must have attached the canvas's listener to `first`,
        // and must not have touched `second`.
        expect(
          first.canvasListenerAttached,
          isTrue,
          reason:
              'Canvas initState must attach a listener to the initially '
              'supplied controller.',
        );
        expect(
          second.canvasListenerAttached,
          isFalse,
          reason:
              'Canvas must not attach a listener to a controller it was '
              'never given.',
        );

        // --- Swap the canvas from `first` to `second` ---------------------
        await tester.pumpWidget(
          host(
            child: LetterTracingCanvas(letter: letter, controller: second),
          ),
        );
        await pumpFrames(tester, 2);

        // `didUpdateWidget` must have removed the old listener and added
        // the new one. Both are checked via the subclass's public
        // `canvasListenerAttached` getter, which forwards to the
        // protected `hasListeners` from *inside* the subclass — the
        // legitimate place to access it. The assertion therefore cannot
        // be contaminated by the canvas's pulse animation (which does not
        // touch either controller).
        expect(
          first.canvasListenerAttached,
          isFalse,
          reason:
              'Canvas didUpdateWidget must detach its listener from the '
              'replaced controller.',
        );
        expect(
          second.canvasListenerAttached,
          isTrue,
          reason:
              'Canvas didUpdateWidget must attach its listener to the new '
              'controller.',
        );

        // Sanity: mutating `first` (which no longer has listeners) must not
        // throw. This is a behavior smoke check, not a rebuild assertion.
        first.startStroke(
          localDx: 0.2 * 400.0,
          localDy: 0.5 * 400.0,
          canvasWidth: 400.0,
          canvasHeight: 400.0,
        );
        first.endStroke();
        await pumpFrames(tester, 2);
        expect(tester.takeException(), isNull);

        // Sanity: mutating `second` (which is currently attached) must not
        // throw either.
        second.startStroke(
          localDx: 0.2 * 400.0,
          localDy: 0.5 * 400.0,
          canvasWidth: 400.0,
          canvasHeight: 400.0,
        );
        second.endStroke();
        await pumpFrames(tester, 2);
        expect(tester.takeException(), isNull);

        // --- Unmount the canvas -------------------------------------------
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: SizedBox.shrink())),
        );
        await pumpFrames(tester, 2);

        // `dispose` must have detached the canvas's listener from the
        // currently attached controller (`second`).
        expect(
          second.canvasListenerAttached,
          isFalse,
          reason:
              'Canvas dispose must detach its listener from the currently '
              'attached controller.',
        );

        first.dispose();
        second.dispose();
      },
    );
  });
}
