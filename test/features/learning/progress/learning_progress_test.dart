// test/features/learning/progress/learning_progress_test.dart
//
// Unit tests for lib/features/learning/progress/models/learning_progress.dart
//
// Run with:
//   flutter test test/features/learning/progress/learning_progress_test.dart
//
// If your pubspec.yaml declares a package `name:` other than `toddl_ar`,
// update the single import below to match. Nothing else depends on the
// package name.

import 'package:flutter_test/flutter_test.dart';
import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';

void main() {
  // =====================================================================
  // Shared fixtures — deterministic, UTC, and chronologically valid.
  // =====================================================================

  // t0 (created) < t1 (completed) < t2 (updated)
  final DateTime t0 = DateTime.utc(2025, 1, 10, 8, 0, 0);
  final DateTime t1 = DateTime.utc(2025, 1, 10, 8, 30, 0);
  final DateTime t2 = DateTime.utc(2025, 1, 10, 9, 0, 0);

  /// Minimal valid in-progress record (no completion metadata).
  LearningProgress inProgress({
    String id = 'p1',
    String childId = 'c1',
    LearningActivityType activityType = LearningActivityType.alphabet,
    String activityId = 'a1',
    int score = 5,
    int maxScore = 10,
    double? accuracy,
    int starsEarned = 2,
  }) {
    return LearningProgress.create(
      id: id,
      childId: childId,
      activityType: activityType,
      activityId: activityId,
      score: score,
      maxScore: maxScore,
      accuracy: accuracy,
      starsEarned: starsEarned,
      isCompleted: false,
      status: LearningAttemptStatus.inProgress,
      now: t0,
    );
  }

  /// Minimal valid completed record.
  ///
  /// `create()` always sets `createdAt == updatedAt`, so it cannot express
  /// the required ordering `createdAt < completedAt < updatedAt`. We build
  /// an in-progress record at `t0` and transition it via `copyWith` to a
  /// completed record with `completedAt = t1` and `updatedAt = t2`.
  LearningProgress completed({
    String id = 'p2',
    int score = 9,
    int maxScore = 10,
    int starsEarned = 3,
  }) {
    return LearningProgress.create(
      id: id,
      childId: 'c1',
      activityType: LearningActivityType.letterTracing,
      activityId: 'a2',
      score: score,
      maxScore: maxScore,
      starsEarned: starsEarned,
      isCompleted: false,
      status: LearningAttemptStatus.inProgress,
      now: t0,
    ).copyWith(
      isCompleted: true,
      status: LearningAttemptStatus.completed,
      completedAt: t1,
      updatedAt: t2,
    );
  }

  // =====================================================================
  // LearningActivityType
  // =====================================================================

  group('LearningActivityType', () {
    test('every value has the expected storage key', () {
      expect(LearningActivityType.alphabet.storageKey, 'alphabet');
      expect(LearningActivityType.letterTracing.storageKey, 'letter_tracing');
      expect(LearningActivityType.counting.storageKey, 'counting');
      expect(LearningActivityType.arLearning.storageKey, 'ar_learning');
    });

    test('fromStorageKey restores every value', () {
      expect(
        LearningActivityType.fromStorageKey('alphabet'),
        LearningActivityType.alphabet,
      );
      expect(
        LearningActivityType.fromStorageKey('letter_tracing'),
        LearningActivityType.letterTracing,
      );
      expect(
        LearningActivityType.fromStorageKey('counting'),
        LearningActivityType.counting,
      );
      expect(
        LearningActivityType.fromStorageKey('ar_learning'),
        LearningActivityType.arLearning,
      );
    });

    test('fromStorageKey returns null for unknown or null keys', () {
      expect(LearningActivityType.fromStorageKey(null), isNull);
      expect(LearningActivityType.fromStorageKey(''), isNull);
      expect(LearningActivityType.fromStorageKey('bogus'), isNull);
      expect(LearningActivityType.fromStorageKey('Alphabet'), isNull);
    });

    test('storage key -> enum -> storage key round-trips', () {
      for (final v in LearningActivityType.values) {
        final round = LearningActivityType.fromStorageKey(v.storageKey);
        expect(round, v);
        expect(round!.storageKey, v.storageKey);
      }
    });
  });

  // =====================================================================
  // LearningAttemptStatus
  // =====================================================================

  group('LearningAttemptStatus', () {
    test('every value has the expected storage key', () {
      expect(LearningAttemptStatus.inProgress.storageKey, 'in_progress');
      expect(LearningAttemptStatus.completed.storageKey, 'completed');
      expect(LearningAttemptStatus.failed.storageKey, 'failed');
    });

    test('fromStorageKey restores every value', () {
      expect(
        LearningAttemptStatus.fromStorageKey('in_progress'),
        LearningAttemptStatus.inProgress,
      );
      expect(
        LearningAttemptStatus.fromStorageKey('completed'),
        LearningAttemptStatus.completed,
      );
      expect(
        LearningAttemptStatus.fromStorageKey('failed'),
        LearningAttemptStatus.failed,
      );
    });

    test('fromStorageKey returns null for unknown or null keys', () {
      expect(LearningAttemptStatus.fromStorageKey(null), isNull);
      expect(LearningAttemptStatus.fromStorageKey(''), isNull);
      expect(LearningAttemptStatus.fromStorageKey('done'), isNull);
      expect(LearningAttemptStatus.fromStorageKey('Completed'), isNull);
    });

    test('storage key -> enum -> storage key round-trips', () {
      for (final v in LearningAttemptStatus.values) {
        final round = LearningAttemptStatus.fromStorageKey(v.storageKey);
        expect(round, v);
        expect(round!.storageKey, v.storageKey);
      }
    });
  });

  // =====================================================================
  // LearningProgress.create
  // =====================================================================

  group('LearningProgress.create', () {
    test('produces a valid in-progress record with defaults', () {
      final p = LearningProgress.create(
        id: 'p1',
        childId: 'c1',
        activityType: LearningActivityType.alphabet,
        activityId: 'a1',
        score: 5,
        maxScore: 10,
        now: t0,
      );

      expect(p.id, 'p1');
      expect(p.childId, 'c1');
      expect(p.activityType, LearningActivityType.alphabet);
      expect(p.activityId, 'a1');
      expect(p.score, 5);
      expect(p.maxScore, 10);
      expect(p.accuracy, 50.0);
      expect(p.isCompleted, false);
      expect(p.starsEarned, 0);
      expect(p.status, LearningAttemptStatus.inProgress);
      expect(p.createdAt, t0);
      expect(p.updatedAt, t0);
      expect(p.completedAt, isNull);
    });

    test('calculates accuracy correctly when no accuracy is supplied', () {
      final p = LearningProgress.create(
        id: 'p1',
        childId: 'c1',
        activityType: LearningActivityType.counting,
        activityId: 'a1',
        score: 3,
        maxScore: 4,
        now: t0,
      );
      expect(p.accuracy, 75.0);
    });

    test('preserves explicitly supplied accuracy', () {
      final p = LearningProgress.create(
        id: 'p1',
        childId: 'c1',
        activityType: LearningActivityType.alphabet,
        activityId: 'a1',
        score: 5,
        maxScore: 10,
        accuracy: 42.5,
        now: t0,
      );
      expect(p.accuracy, 42.5);
    });

    test('trims id, childId and activityId', () {
      final p = LearningProgress.create(
        id: '  p1  ',
        childId: '  c1  ',
        activityType: LearningActivityType.alphabet,
        activityId: '  a1  ',
        score: 1,
        maxScore: 2,
        now: t0,
      );
      expect(p.id, 'p1');
      expect(p.childId, 'c1');
      expect(p.activityId, 'a1');
    });

    test('normalises timestamps to UTC', () {
      final localNow = DateTime(2025, 1, 10, 12, 0, 0); // local, no .utc
      final p = LearningProgress.create(
        id: 'p1',
        childId: 'c1',
        activityType: LearningActivityType.alphabet,
        activityId: 'a1',
        score: 1,
        maxScore: 2,
        now: localNow,
      );
      expect(p.createdAt.isUtc, isTrue);
      expect(p.updatedAt.isUtc, isTrue);
      expect(p.createdAt, localNow.toUtc());
    });

    test('completed record defaults completedAt to now when none supplied', () {
      final p = LearningProgress.create(
        id: 'p1',
        childId: 'c1',
        activityType: LearningActivityType.alphabet,
        activityId: 'a1',
        score: 1,
        maxScore: 2,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        now: t0,
      );
      expect(p.isCompleted, isTrue);
      expect(p.completedAt, t0);
    });

    test('completed record accepts an explicit completedAt within bounds', () {
      final p = completed();
      expect(p.completedAt, t1);
      expect(p.updatedAt, t2);
      expect(p.createdAt.isBefore(t1), isTrue);
      expect(t1.isBefore(t2), isTrue);
    });

    // -- Rejections ----------------------------------------------------

    test('throws ArgumentError for empty id', () {
      expect(
        () => LearningProgress.create(
          id: '   ',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: 1,
          maxScore: 2,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError for empty childId', () {
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: '',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: 1,
          maxScore: 2,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError for empty activityId', () {
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: '   ',
          score: 1,
          maxScore: 2,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test(
      'throws ArgumentError for maxScore <= 0 (before accuracy computation)',
      () {
        expect(
          () => LearningProgress.create(
            id: 'p1',
            childId: 'c1',
            activityType: LearningActivityType.alphabet,
            activityId: 'a1',
            score: 0,
            maxScore: 0,
            now: t0,
          ),
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.message.toString(),
              'message',
              contains('maxScore'),
            ),
          ),
        );
      },
    );

    test('throws ArgumentError for negative score', () {
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: -1,
          maxScore: 10,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError when score > maxScore', () {
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: 11,
          maxScore: 10,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError when accuracy is NaN', () {
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: 1,
          maxScore: 2,
          accuracy: double.nan,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError when accuracy is +Infinity', () {
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: 1,
          maxScore: 2,
          accuracy: double.infinity,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError when stars > 3', () {
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: 1,
          maxScore: 2,
          starsEarned: 4,
          now: t0,
        ),
        throwsArgumentError,
      );
    });

    test(
      'throws ArgumentError when isCompleted=true but status != completed',
      () {
        expect(
          () => LearningProgress.create(
            id: 'p1',
            childId: 'c1',
            activityType: LearningActivityType.alphabet,
            activityId: 'a1',
            score: 1,
            maxScore: 2,
            isCompleted: true,
            status: LearningAttemptStatus.inProgress,
            now: t0,
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'throws ArgumentError when status=completed but isCompleted=false',
      () {
        expect(
          () => LearningProgress.create(
            id: 'p1',
            childId: 'c1',
            activityType: LearningActivityType.alphabet,
            activityId: 'a1',
            score: 1,
            maxScore: 2,
            isCompleted: false,
            status: LearningAttemptStatus.completed,
            now: t0,
          ),
          throwsArgumentError,
        );
      },
    );

    test('throws ArgumentError when completedAt is later than updatedAt', () {
      final future = t0.add(const Duration(hours: 2));
      expect(
        () => LearningProgress.create(
          id: 'p1',
          childId: 'c1',
          activityType: LearningActivityType.alphabet,
          activityId: 'a1',
          score: 1,
          maxScore: 2,
          isCompleted: true,
          status: LearningAttemptStatus.completed,
          completedAt: future,
          now: t0,
        ),
        throwsArgumentError,
      );
    });
  });

  // =====================================================================
  // validate()
  // =====================================================================

  group('LearningProgress.validate', () {
    test('returns empty map for a valid in-progress record', () {
      final p = inProgress();
      final errors = LearningProgress.validate(
        id: p.id,
        childId: p.childId,
        activityId: p.activityId,
        score: p.score,
        maxScore: p.maxScore,
        accuracy: p.accuracy,
        starsEarned: p.starsEarned,
        isCompleted: p.isCompleted,
        status: p.status,
        createdAt: p.createdAt,
        updatedAt: p.updatedAt,
        completedAt: p.completedAt,
      );
      expect(errors, isEmpty);
    });

    test('reports id/childId/activityId errors individually', () {
      final errors = LearningProgress.validate(
        id: ' ',
        childId: '',
        activityId: '\t',
        score: 0,
        maxScore: 1,
        accuracy: 0,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );
      expect(errors.containsKey('id'), isTrue);
      expect(errors.containsKey('childId'), isTrue);
      expect(errors.containsKey('activityId'), isTrue);
    });

    test('reports negative score', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: -1,
        maxScore: 10,
        accuracy: 0,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );
      expect(errors['score'], isNotNull);
    });

    test('reports maxScore <= 0', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 0,
        maxScore: 0,
        accuracy: 0,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );
      expect(errors['maxScore'], isNotNull);
    });

    test('reports score > maxScore', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 11,
        maxScore: 10,
        accuracy: 0,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );
      expect(errors['score'], isNotNull);
    });

    test('accepts score == maxScore', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 10,
        maxScore: 10,
        accuracy: 100,
        starsEarned: 3,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );
      expect(errors, isEmpty);
    });

    test('reports accuracy < 0 and > 100', () {
      Map<String, String> check(double accuracy) => LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 0,
        maxScore: 1,
        accuracy: accuracy,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );

      expect(check(-0.01)['accuracy'], isNotNull);
      expect(check(100.01)['accuracy'], isNotNull);
      expect(check(0)['accuracy'], isNull);
      expect(check(100)['accuracy'], isNull);
      expect(check(50.5)['accuracy'], isNull);
    });

    test('reports NaN / Infinity accuracy', () {
      Map<String, String> check(double accuracy) => LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 0,
        maxScore: 1,
        accuracy: accuracy,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );

      expect(check(double.nan)['accuracy'], isNotNull);
      expect(check(double.infinity)['accuracy'], isNotNull);
      expect(check(double.negativeInfinity)['accuracy'], isNotNull);
    });

    test('reports stars out of range', () {
      Map<String, String> check(int stars) => LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 0,
        maxScore: 1,
        accuracy: 0,
        starsEarned: stars,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t0,
        completedAt: null,
      );

      expect(check(-1)['starsEarned'], isNotNull);
      expect(check(4)['starsEarned'], isNotNull);
      expect(check(0)['starsEarned'], isNull);
      expect(check(1)['starsEarned'], isNull);
      expect(check(2)['starsEarned'], isNull);
      expect(check(3)['starsEarned'], isNull);
    });

    test('rejects isCompleted true with inProgress status', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 1,
        isCompleted: true,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t1,
        completedAt: t1,
      );
      expect(errors['status'], isNotNull);
    });

    test('rejects completed status with isCompleted false', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 1,
        isCompleted: false,
        status: LearningAttemptStatus.completed,
        createdAt: t0,
        updatedAt: t1,
        completedAt: t1,
      );
      expect(errors['isCompleted'], isNotNull);
    });

    test('rejects failed status with isCompleted true', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 1,
        isCompleted: true,
        status: LearningAttemptStatus.failed,
        createdAt: t0,
        updatedAt: t1,
        completedAt: t1,
      );
      expect(errors['status'], isNotNull);
    });

    test('rejects completed record with null completedAt', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 1,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        createdAt: t0,
        updatedAt: t1,
        completedAt: null,
      );
      expect(errors['completedAt'], isNotNull);
    });

    test('rejects not-completed record with non-null completedAt', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t0,
        updatedAt: t1,
        completedAt: t1,
      );
      expect(errors['completedAt'], isNotNull);
    });

    test('rejects updatedAt < createdAt', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 0,
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        createdAt: t2,
        updatedAt: t1,
        completedAt: null,
      );
      expect(errors['updatedAt'], isNotNull);
    });

    test('rejects completedAt < createdAt', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 3,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        createdAt: t1,
        updatedAt: t2,
        completedAt: t0,
      );
      expect(errors['completedAt'], isNotNull);
    });

    test('rejects completedAt > updatedAt', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 3,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        createdAt: t0,
        updatedAt: t1,
        completedAt: t2,
      );
      expect(errors['completedAt'], isNotNull);
    });

    test('accepts createdAt == completedAt == updatedAt', () {
      final errors = LearningProgress.validate(
        id: 'p',
        childId: 'c',
        activityId: 'a',
        score: 1,
        maxScore: 2,
        accuracy: 50,
        starsEarned: 3,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        createdAt: t0,
        updatedAt: t0,
        completedAt: t0,
      );
      expect(errors, isEmpty);
    });
  });

  // =====================================================================
  // toMap
  // =====================================================================

  group('LearningProgress.toMap', () {
    test('omits id and completedAt for an in-progress record', () {
      final map = inProgress().toMap();

      expect(map.containsKey('id'), isFalse);
      expect(map.containsKey('completedAt'), isFalse);
      expect(map['childId'], 'c1');
      expect(map['activityType'], 'alphabet');
      expect(map['activityId'], 'a1');
      expect(map['score'], 5);
      expect(map['maxScore'], 10);
      expect(map['accuracy'], 50.0);
      expect(map['isCompleted'], false);
      expect(map['starsEarned'], 2);
      expect(map['status'], 'in_progress');
    });

    test('serialises timestamps as ISO-8601 UTC strings', () {
      final map = inProgress().toMap();

      final createdAt = map['createdAt'] as String;
      final updatedAt = map['updatedAt'] as String;
      expect(createdAt, t0.toIso8601String());
      expect(updatedAt, t0.toIso8601String());
      expect(createdAt.endsWith('Z'), isTrue);
      expect(updatedAt.endsWith('Z'), isTrue);
    });

    test('includes completedAt when present', () {
      final map = completed().toMap();
      expect(map.containsKey('completedAt'), isTrue);
      expect(map['completedAt'], t1.toIso8601String());
    });

    test('values have expected runtime types', () {
      final map = completed().toMap();
      expect(map['childId'], isA<String>());
      expect(map['activityType'], isA<String>());
      expect(map['activityId'], isA<String>());
      expect(map['score'], isA<int>());
      expect(map['maxScore'], isA<int>());
      expect(map['accuracy'], isA<double>());
      expect(map['isCompleted'], isA<bool>());
      expect(map['starsEarned'], isA<int>());
      expect(map['status'], isA<String>());
      expect(map['createdAt'], isA<String>());
      expect(map['updatedAt'], isA<String>());
      expect(map['completedAt'], isA<String>());
    });
  });

  // =====================================================================
  // fromMap
  // =====================================================================

  group('LearningProgress.fromMap', () {
    test('round-trips a valid in-progress record', () {
      final original = inProgress();
      final round = LearningProgress.fromMap(original.id, original.toMap());
      expect(round, original);
    });

    test('round-trips a valid completed record', () {
      final original = completed();
      final round = LearningProgress.fromMap(original.id, original.toMap());
      expect(round, original);
    });

    test('accepts integer accuracy (coerced to double)', () {
      final map = {
        'childId': 'c1',
        'activityType': 'alphabet',
        'activityId': 'a1',
        'score': 1,
        'maxScore': 2,
        'accuracy': 50,
        'isCompleted': false,
        'starsEarned': 0,
        'status': 'in_progress',
        'createdAt': t0.toIso8601String(),
        'updatedAt': t0.toIso8601String(),
      };
      final p = LearningProgress.fromMap('p1', map);
      expect(p.accuracy, 50.0);
    });

    test('throws FormatException on unknown activityType', () {
      final map = completed().toMap()..['activityType'] = 'bogus';
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('throws FormatException on unknown status', () {
      final map = completed().toMap()..['status'] = 'bogus';
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('throws FormatException when a required field is missing', () {
      final map = completed().toMap()..remove('score');
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('throws FormatException when a field has the wrong type', () {
      final map = completed().toMap()..['score'] = 'not-an-int';
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('throws FormatException for a malformed timestamp', () {
      final map = completed().toMap()..['createdAt'] = 'not-a-timestamp';
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('throws FormatException when score > maxScore', () {
      final map = completed().toMap()
        ..['score'] = 99
        ..['maxScore'] = 10;
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('throws FormatException for inconsistent completion state', () {
      final map = completed().toMap()..['isCompleted'] = false;
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('throws FormatException when completedAt > updatedAt', () {
      final map = completed().toMap()
        ..['completedAt'] = t2
            .add(const Duration(minutes: 1))
            .toIso8601String();
      expect(() => LearningProgress.fromMap('p1', map), throwsFormatException);
    });

    test('reads a completed record with valid completedAt', () {
      final map = completed().toMap();
      final p = LearningProgress.fromMap('p2', map);
      expect(p.completedAt, t1);
      expect(p.isCompleted, isTrue);
    });

    test('normalises offset ISO-8601 timestamps to UTC via fromMap', () {
      // Start from a valid in-progress map so only the timestamps we care
      // about are mutated.
      final map = inProgress().toMap();
      // Both fields describe the same instant as 2025-01-10T08:00:00Z but
      // are written with an explicit +05:00 offset. Using an identical value
      // keeps `updatedAt >= createdAt`, so the record remains valid.
      map['createdAt'] = '2025-01-10T13:00:00+05:00';
      map['updatedAt'] = '2025-01-10T13:00:00+05:00';

      final p = LearningProgress.fromMap('p1', map);

      expect(p.createdAt.isUtc, isTrue);
      expect(p.updatedAt.isUtc, isTrue);
      expect(p.createdAt, DateTime.utc(2025, 1, 10, 8, 0, 0));
      expect(p.updatedAt, DateTime.utc(2025, 1, 10, 8, 0, 0));
    });
  });

  // =====================================================================
  // copyWith
  // =====================================================================

  group('LearningProgress.copyWith', () {
    test(
      'returns an equal record when only updatedAt is resupplied unchanged',
      () {
        final p = inProgress();
        final copy = p.copyWith(updatedAt: t0);
        expect(copy, p);
      },
    );

    test('preserves identity fields', () {
      final p = inProgress();
      final copy = p.copyWith(score: 8, updatedAt: t1);
      expect(copy.id, p.id);
      expect(copy.childId, p.childId);
      expect(copy.activityType, p.activityType);
      expect(copy.activityId, p.activityId);
      expect(copy.createdAt, p.createdAt);
    });

    test('recalculates accuracy when score changes and accuracy omitted', () {
      final p = inProgress(score: 5, maxScore: 10);
      final copy = p.copyWith(score: 8, updatedAt: t1);
      expect(copy.score, 8);
      expect(copy.accuracy, 80.0);
    });

    test(
      'recalculates accuracy when maxScore changes and accuracy omitted',
      () {
        final p = inProgress(score: 5, maxScore: 10);
        final copy = p.copyWith(maxScore: 20, updatedAt: t1);
        expect(copy.maxScore, 20);
        expect(copy.accuracy, 25.0);
      },
    );

    test('recalculates accuracy when both score and maxScore change', () {
      final p = inProgress(score: 5, maxScore: 10);
      final copy = p.copyWith(score: 8, maxScore: 20, updatedAt: t1);
      expect(copy.accuracy, 40.0);
    });

    test('explicit accuracy wins over recalculation', () {
      final p = inProgress(score: 5, maxScore: 10);
      final copy = p.copyWith(score: 8, accuracy: 90.0, updatedAt: t1);
      expect(copy.accuracy, 90.0);
    });

    test('preserves accuracy when neither score nor maxScore changes', () {
      final p = inProgress(score: 5, maxScore: 10);
      final copy = p.copyWith(starsEarned: 3, updatedAt: t1);
      expect(copy.accuracy, 50.0);
    });

    test('updates stars, status, isCompleted independently', () {
      final p = inProgress();
      final done = p.copyWith(
        starsEarned: 3,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: t1,
        updatedAt: t2,
      );
      expect(done.starsEarned, 3);
      expect(done.isCompleted, isTrue);
      expect(done.status, LearningAttemptStatus.completed);
      expect(done.completedAt, t1);
      expect(done.updatedAt, t2);
    });

    test('preserves completedAt when parameter is omitted', () {
      final c = completed();
      final copy = c.copyWith(score: 8, updatedAt: t2);
      expect(copy.completedAt, c.completedAt);
    });

    test('clears completedAt when null is explicitly passed', () {
      final c = completed();
      final cleared = c.copyWith(
        isCompleted: false,
        status: LearningAttemptStatus.inProgress,
        completedAt: null,
        updatedAt: t2,
      );
      expect(cleared.completedAt, isNull);
    });

    test('throws when score exceeds maxScore after copy', () {
      final p = inProgress(score: 5, maxScore: 10);
      expect(() => p.copyWith(score: 11, updatedAt: t1), throwsArgumentError);
    });

    test('throws when accuracy falls out of range', () {
      final p = inProgress();
      expect(
        () => p.copyWith(accuracy: 101, updatedAt: t1),
        throwsArgumentError,
      );
    });

    test('throws when maxScore becomes <= 0', () {
      final p = inProgress();
      expect(() => p.copyWith(maxScore: 0, updatedAt: t1), throwsArgumentError);
    });

    test('throws when updatedAt < createdAt', () {
      final p = inProgress();
      expect(
        () => p.copyWith(updatedAt: t0.subtract(const Duration(seconds: 1))),
        throwsArgumentError,
      );
    });

    test('throws when completion set without completedAt', () {
      final p = inProgress();
      expect(
        () => p.copyWith(
          isCompleted: true,
          status: LearningAttemptStatus.completed,
          updatedAt: t1,
        ),
        throwsArgumentError,
      );
    });

    test('original record is unchanged after copyWith', () {
      final p = inProgress();
      final originalAccuracy = p.accuracy;
      final originalScore = p.score;
      p.copyWith(score: 9, updatedAt: t1);
      expect(p.score, originalScore);
      expect(p.accuracy, originalAccuracy);
      expect(p.updatedAt, t0);
    });
  });

  // =====================================================================
  // Equality / hashCode / toString
  // =====================================================================

  group('LearningProgress equality', () {
    test('two records with identical values are equal', () {
      final a = inProgress();
      final b = inProgress();
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('records with different ids are not equal', () {
      final a = inProgress(id: 'p1');
      final b = inProgress(id: 'p2');
      expect(a, isNot(b));
    });

    test('records differing in a single field are not equal', () {
      final a = inProgress(score: 5);
      final b = inProgress(score: 6);
      expect(a, isNot(b));
    });

    test('toString includes key fields', () {
      final s = completed().toString();
      expect(s, contains('p2'));
      expect(s, contains('c1'));
      expect(s, contains('letter_tracing'));
      expect(s, contains('completed'));
    });
  });

  // =====================================================================
  // Edge cases
  // =====================================================================

  group('Edge cases', () {
    test('score == 0 produces accuracy 0', () {
      final p = inProgress(score: 0, maxScore: 10);
      expect(p.accuracy, 0.0);
    });

    test('score == maxScore produces accuracy 100', () {
      final p = inProgress(score: 10, maxScore: 10, starsEarned: 3);
      expect(p.accuracy, 100.0);
    });

    test('null completedAt is preserved through toMap/fromMap', () {
      final p = inProgress();
      final round = LearningProgress.fromMap(p.id, p.toMap());
      expect(round.completedAt, isNull);
    });

    test('min and max stars are accepted', () {
      for (final stars in [0, 3]) {
        final p = inProgress(starsEarned: stars);
        expect(p.starsEarned, stars);
      }
    });
  });
}
