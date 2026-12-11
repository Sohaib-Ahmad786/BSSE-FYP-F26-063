// test/features/learning/tracing/screens/letter_tracing_screen_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/learning/models/child_profile.dart';
import 'package:toddl_ar/features/learning/tracing/models/letter_stroke.dart';
import 'package:toddl_ar/features/learning/tracing/screens/letter_tracing_screen.dart';
import 'package:toddl_ar/features/learning/tracing/widgets/letter_tracing_canvas.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Fixtures and helpers
  // ---------------------------------------------------------------------------

  ChildProfile validChild() {
    return ChildProfile.create(
      id: 'test-child',
      displayName: 'Aisha',
      ageInYears: 3,
    );
  }

  /// Resizes the test viewport to be tall enough that the full
  /// [LetterTracingScreen] (header + hint + square canvas + banner + Reset
  /// button) fits without requiring the test to scroll. Restores the
  /// original viewport on teardown so other tests are unaffected.
  void sizeViewportForFullScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Wraps [child] in a MaterialApp + Scaffold without a fixed-size box,
  /// so the screen lays out against the viewport directly.
  Widget host({required Widget child}) {
    return MaterialApp(home: Scaffold(body: child));
  }

  /// Converts a normalized [NormalizedPoint] to a pixel [Offset] inside
  /// [rect].
  Offset pixelFor(NormalizedPoint p, Rect rect) {
    return Offset(rect.left + p.x * rect.width, rect.top + p.y * rect.height);
  }

  /// Pumps [count] frames at 16 ms each.
  ///
  /// The [LetterTracingScreen] embeds [LetterTracingCanvas], which runs a
  /// continuous pulse animation. `pumpAndSettle()` therefore never
  /// resolves for any test that mounts the screen. Bounded pumping keeps
  /// tests deterministic and avoids `pumpAndSettle timed out`.
  Future<void> pumpFrames(WidgetTester tester, int count) async {
    for (int i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// Pumps a single frame plus a short bounded window so that
  /// `AnimatedContainer` / `AnimatedScale` transitions reach their end
  /// state. 16 frames × 16 ms = 256 ms, comfortably above the 220 ms
  /// banner animation.
  Future<void> pumpAfterInteraction(WidgetTester tester) async {
    await tester.pump();
    await pumpFrames(tester, 16);
  }

  /// Simulates a full drag along [stroke]'s polyline using real pointer
  /// events forwarded through the canvas's `Listener`.
  ///
  /// `tester.startGesture` / `gesture.moveTo` / `gesture.up` synthesize
  /// `PointerDownEvent` / `PointerMoveEvent` / `PointerUpEvent`, all of
  /// which the canvas's raw `Listener` observes directly — no gesture
  /// arena resolution is needed. The trailing settle is replaced with a
  /// bounded frame loop so the pulse animation does not block the test.
  Future<void> dragAlongStroke(
      WidgetTester tester,
      LetterStroke stroke,
      Rect canvasRect,
      ) async {
    final List<NormalizedPoint> points = stroke.points;
    if (points.isEmpty) return;

    final Offset start = pixelFor(points.first, canvasRect);
    final Offset end = pixelFor(points.last, canvasRect);

    final TestGesture gesture = await tester.startGesture(start);
    await tester.pump();

    for (int i = 1; i < points.length; i++) {
      await gesture.moveTo(pixelFor(points[i], canvasRect));
      await tester.pump(const Duration(milliseconds: 4));
    }

    await gesture.moveTo(end);
    await tester.pump();

    await gesture.up();
    await pumpAfterInteraction(tester);
  }

  // ---------------------------------------------------------------------------
  // Tests
  // ---------------------------------------------------------------------------

  group('LetterTracingScreen', () {
    testWidgets('valid Letter A renders with expected content and no error', (
        tester,
        ) async {
      sizeViewportForFullScreen(tester);

      await tester.pumpWidget(
        host(
          child: LetterTracingScreen(child: validChild(), letter: 'A'),
        ),
      );
      await pumpFrames(tester, 2);

      expect(tester.takeException(), isNull);

      expect(find.text("Trace 'A'"), findsOneWidget);
      expect(find.byType(LetterTracingCanvas), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      expect(
        find.text("This is an apple. Apple starts with 'A'."),
        findsOneWidget,
      );
      expect(
        find.text('Start at the green dot and follow the path.'),
        findsOneWidget,
      );

      final Finder resetFinder = find.widgetWithText(OutlinedButton, 'Reset');
      expect(resetFinder, findsOneWidget);
      final OutlinedButton resetButton = tester.widget<OutlinedButton>(
        resetFinder,
      );
      expect(resetButton.onPressed, isNotNull);
    });

    testWidgets('missing letter renders safely without apple', (tester) async {
      sizeViewportForFullScreen(tester);

      await tester.pumpWidget(
        host(
          child: LetterTracingScreen(child: validChild(), letter: 'Q'),
        ),
      );
      await pumpFrames(tester, 2);

      expect(tester.takeException(), isNull);
      expect(find.text("Trace 'Q'"), findsOneWidget);
      expect(find.byType(LetterTracingCanvas), findsOneWidget);

      expect(
        find.byWidgetPredicate(
              (widget) =>
          widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/tracing/english/a_apple.png',
        ),
        findsNothing,
      );
      expect(find.text("Let's trace the letter 'Q'."), findsOneWidget);
      expect(find.text("This letter isn't available yet."), findsOneWidget);

      final Finder resetFinder = find.widgetWithText(OutlinedButton, 'Reset');
      expect(resetFinder, findsOneWidget);
      final OutlinedButton resetButton = tester.widget<OutlinedButton>(
        resetFinder,
      );
      expect(resetButton.onPressed, isNull);
    });

    testWidgets('canvas is inside a 1:1 AspectRatio', (tester) async {
      sizeViewportForFullScreen(tester);

      await tester.pumpWidget(
        host(
          child: LetterTracingScreen(child: validChild(), letter: 'A'),
        ),
      );
      await pumpFrames(tester, 2);

      final Finder aspectFinder = find
          .ancestor(
        of: find.byType(LetterTracingCanvas),
        matching: find.byType(AspectRatio),
      )
          .first;

      final AspectRatio aspect = tester.widget<AspectRatio>(aspectFinder);
      expect(aspect.aspectRatio, 1.0);
    });

    testWidgets('gesture tap on canvas does not break the screen', (
        tester,
        ) async {
      sizeViewportForFullScreen(tester);

      await tester.pumpWidget(
        host(
          child: LetterTracingScreen(child: validChild(), letter: 'A'),
        ),
      );
      await pumpFrames(tester, 2);

      final Rect canvasRect = tester.getRect(
        find.byType(LetterTracingCanvas),
      );
      await tester.tapAt(canvasRect.center);
      await pumpAfterInteraction(tester);

      expect(tester.takeException(), isNull);

      final OutlinedButton resetButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Reset'),
      );
      expect(resetButton.onPressed, isNotNull);
    });

    testWidgets('Reset returns the screen to idle after a partial trace', (
        tester,
        ) async {
      sizeViewportForFullScreen(tester);

      await tester.pumpWidget(
        host(
          child: LetterTracingScreen(child: validChild(), letter: 'A'),
        ),
      );
      await pumpFrames(tester, 2);

      final Rect canvasRect = tester.getRect(
        find.byType(LetterTracingCanvas),
      );

      await tester.dragFrom(
        canvasRect.center.translate(-40, 0),
        const Offset(80, 0),
      );
      await pumpAfterInteraction(tester);

      expect(find.text('Great job! You traced A!'), findsNothing);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Reset'));
      await pumpAfterInteraction(tester);

      expect(
        find.text('Start at the green dot and follow the path.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'completing Letter A via real gestures shows celebration once',
          (tester) async {
        sizeViewportForFullScreen(tester);

        await tester.pumpWidget(
          host(
            child: LetterTracingScreen(child: validChild(), letter: 'A'),
          ),
        );
        await pumpFrames(tester, 2);

        final Rect canvasRect = tester.getRect(
          find.byType(LetterTracingCanvas),
        );

        final LetterDefinition def = kLetterDefinitions['A']!;
        expect(def.strokes.length, 3);

        for (final LetterStroke stroke in def.strokes) {
          await dragAlongStroke(tester, stroke, canvasRect);
        }

        await pumpAfterInteraction(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Great job! You traced A!'), findsOneWidget);
        expect(
          find.text('Start at the green dot and follow the path.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'celebration remains visible after a parent rebuild and once only',
          (tester) async {
        sizeViewportForFullScreen(tester);

        await tester.pumpWidget(
          host(
            child: LetterTracingScreen(child: validChild(), letter: 'A'),
          ),
        );
        await pumpFrames(tester, 2);

        final Rect canvasRect = tester.getRect(
          find.byType(LetterTracingCanvas),
        );
        final LetterDefinition def = kLetterDefinitions['A']!;

        for (final LetterStroke stroke in def.strokes) {
          await dragAlongStroke(tester, stroke, canvasRect);
        }
        await pumpAfterInteraction(tester);

        expect(find.text('Great job! You traced A!'), findsOneWidget);

        await tester.pumpWidget(
          host(
            child: LetterTracingScreen(child: validChild(), letter: 'A'),
          ),
        );
        await pumpAfterInteraction(tester);

        expect(find.text('Great job! You traced A!'), findsOneWidget);
        expect(
          find.text('Start at the green dot and follow the path.'),
          findsNothing,
        );
      },
    );

    testWidgets('Reset from a completed state returns to idle', (tester) async {
      sizeViewportForFullScreen(tester);

      await tester.pumpWidget(
        host(
          child: LetterTracingScreen(child: validChild(), letter: 'A'),
        ),
      );
      await pumpFrames(tester, 2);

      final Rect canvasRect = tester.getRect(
        find.byType(LetterTracingCanvas),
      );
      final LetterDefinition def = kLetterDefinitions['A']!;

      for (final LetterStroke stroke in def.strokes) {
        await dragAlongStroke(tester, stroke, canvasRect);
      }
      await pumpAfterInteraction(tester);

      expect(find.text('Great job! You traced A!'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Reset'));
      await pumpAfterInteraction(tester);

      expect(find.text('Great job! You traced A!'), findsNothing);
      expect(
        find.text('Start at the green dot and follow the path.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('unmounting the screen after use is exception-free', (
        tester,
        ) async {
      sizeViewportForFullScreen(tester);

      await tester.pumpWidget(
        host(
          child: LetterTracingScreen(child: validChild(), letter: 'A'),
        ),
      );
      await pumpFrames(tester, 2);

      final Rect canvasRect = tester.getRect(
        find.byType(LetterTracingCanvas),
      );
      await tester.tapAt(canvasRect.center);
      await pumpAfterInteraction(tester);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SizedBox.shrink())),
      );
      await pumpFrames(tester, 2);

      expect(tester.takeException(), isNull);
    });
  });
}