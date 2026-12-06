// test/features/games/services/game_progress_service_test.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/models/game_result.dart';
import 'package:toddl_ar/features/games/services/game_progress_service.dart';
import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';
import 'package:toddl_ar/features/learning/progress/repositories/learning_progress_repository.dart';

// ---------------------------------------------------------------------------
// Firebase fakes
// ---------------------------------------------------------------------------

/// Minimal stand-in for [FirebaseFirestore] used only to satisfy the superclass
/// constructor. Every call is routed through [noSuchMethod]; the fake
/// repository overrides all methods the service actually uses, so this never
/// gets exercised at runtime.
class _FakeFirebaseFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '_FakeFirebaseFirestore.${invocation.memberName} should not be '
    'called in unit tests.',
  );
}

/// Minimal stand-in for [FirebaseAuth] used only to satisfy the superclass
/// constructor. Any call throws so a test that accidentally relies on real
/// auth fails loudly instead of hanging.
class _FakeFirebaseAuth implements FirebaseAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '_FakeFirebaseAuth.${invocation.memberName} should not be called '
    'in unit tests.',
  );
}

// ---------------------------------------------------------------------------
// Test-only GameResult subclass
// ---------------------------------------------------------------------------

/// Test-only [GameResult] whose [validate] always returns an empty list.
///
/// Used to isolate the service-level `isCompleted` / `completedAt` guards from
/// the model's own validation. Production code is not modified.
class _AlwaysValidGameResult extends GameResult {
  _AlwaysValidGameResult({
    required super.id,
    required super.childId,
    required super.levelId,
    required super.totalQuestions,
    required super.correctAnswers,
    required super.wrongAnswers,
    required super.score,
    required super.accuracy,
    required super.totalAttempts,
    required super.hintsUsed,
    required super.starsEarned,
    required super.isCompleted,
    required super.isPassed,
    required super.startedAt,
    super.completedAt,
  });

  @override
  List<String> validate() => const <String>[];
}

// ---------------------------------------------------------------------------
// Fake repository
// ---------------------------------------------------------------------------

/// In-memory fake of [LearningProgressRepository] that mirrors the observable
/// behaviour of the real implementation closely enough for the service's
/// unit tests:
///
/// * `createProgress` assigns its own auto-generated document id (the
///   caller-supplied `progress.id` is **not** used as the stored id), exactly
///   as the real repository does via `collectionRef.doc()`.
/// * `getAllProgress` returns only the records stored for the requested child,
///   matching the real repository's per-child scoping.
/// * Optional callbacks allow individual tests to inject `FirebaseException`
///   or [ProgressRepositoryException] on demand.
///
/// Real Firebase services are never touched: the superclass is constructed
/// with [_FakeFirebaseFirestore] and [_FakeFirebaseAuth] instances that throw
/// on any use.
class _FakeLearningProgressRepository extends LearningProgressRepository {
  _FakeLearningProgressRepository()
    : super(firestore: _FakeFirebaseFirestore(), auth: _FakeFirebaseAuth());

  final List<LearningProgress> stored = <LearningProgress>[];
  int createCallCount = 0;
  String? lastChildIdForCreate;
  LearningProgress? lastProgressForCreate;
  String? lastChildIdForGetAll;

  /// Invoked at the top of [createProgress]; can throw to simulate failures.
  void Function()? onCreate;

  /// Invoked at the top of [getAllProgress]; can throw to simulate failures.
  void Function()? onGetAll;

  int _autoIdCounter = 0;

  @override
  Future<LearningProgress> createProgress({
    required String childId,
    required LearningProgress progress,
  }) async {
    onCreate?.call();
    createCallCount++;
    lastChildIdForCreate = childId;
    lastProgressForCreate = progress;

    // Mirror the real repository: generate an id and rebuild the model with
    // it, ignoring `progress.id`.
    final generatedId = 'auto-${_autoIdCounter++}';
    final recordWithId = LearningProgress(
      id: generatedId,
      childId: progress.childId,
      activityType: progress.activityType,
      activityId: progress.activityId,
      score: progress.score,
      maxScore: progress.maxScore,
      accuracy: progress.accuracy,
      isCompleted: progress.isCompleted,
      starsEarned: progress.starsEarned,
      status: progress.status,
      createdAt: progress.createdAt,
      updatedAt: progress.updatedAt,
      completedAt: progress.completedAt,
    );
    stored.add(recordWithId);
    return recordWithId;
  }

  @override
  Future<List<LearningProgress>> getAllProgress({
    required String childId,
  }) async {
    onGetAll?.call();
    lastChildIdForGetAll = childId;
    final scoped = stored
        .where((p) => p.childId == childId)
        .toList(growable: false);
    return List<LearningProgress>.unmodifiable(scoped);
  }
}

// ---------------------------------------------------------------------------
// Test suite
// ---------------------------------------------------------------------------

void main() {
  final DateTime baseNow = DateTime.utc(2026, 1, 1, 10);

  GameResult buildResult({
    String id = 'session-1',
    String childId = 'child-1',
    String levelId = 'level-1',
    int totalQuestions = 10,
    int? correctAnswers,
    int? wrongAnswers,
    int score = 8,
    double? accuracy,
    int totalAttempts = 12,
    int hintsUsed = 1,
    int starsEarned = 3,
    bool isCompleted = true,
    bool isPassed = true,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    // Derive correctAnswers / wrongAnswers from score when not supplied, so
    // that every test fixture is internally consistent by default. Callers
    // that need intentionally invalid data construct GameResult directly.
    final resolvedCorrect = correctAnswers ?? score;
    final resolvedWrong = wrongAnswers ?? (totalQuestions - resolvedCorrect);
    final started = startedAt ?? baseNow;
    return GameResult(
      id: id,
      childId: childId,
      levelId: levelId,
      totalQuestions: totalQuestions,
      correctAnswers: resolvedCorrect,
      wrongAnswers: resolvedWrong,
      score: score,
      accuracy: accuracy ?? (score / totalQuestions) * 100.0,
      totalAttempts: totalAttempts,
      hintsUsed: hintsUsed,
      starsEarned: starsEarned,
      isCompleted: isCompleted,
      isPassed: isPassed,
      startedAt: started,
      completedAt: isCompleted ? (completedAt ?? baseNow) : completedAt,
    );
  }

  LearningProgress buildProgress({
    String id = 'p-1',
    String childId = 'child-1',
    LearningActivityType activityType = LearningActivityType.alphabet,
    String activityId = 'level-1',
    int score = 8,
    int maxScore = 10,
    double accuracy = 80.0,
    bool isCompleted = true,
    int starsEarned = 3,
    LearningAttemptStatus status = LearningAttemptStatus.completed,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    final ts = createdAt ?? baseNow;
    return LearningProgress(
      id: id,
      childId: childId,
      activityType: activityType,
      activityId: activityId,
      score: score,
      maxScore: maxScore,
      accuracy: accuracy,
      isCompleted: isCompleted,
      starsEarned: starsEarned,
      status: status,
      createdAt: ts,
      updatedAt: updatedAt ?? ts,
      completedAt: completedAt ?? (isCompleted ? ts : null),
    );
  }

  // =========================================================================
  // A. Service initialization
  // =========================================================================

  group('Service initialization', () {
    test('constructor accepts a repository', () {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);
      expect(service.repository, same(repo));
    });
  });

  // =========================================================================
  // B. saveGameResult validation
  // =========================================================================

  group('saveGameResult validation', () {
    test('valid completed result is saved', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      final outcome = await service.saveGameResult(buildResult());

      expect(outcome.isSaved, isTrue);
      expect(outcome.progress, isNotNull);
      expect(repo.createCallCount, 1);
    });

    test('invalid GameResult is rejected with validation details', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      // score > totalQuestions => invalid per GameResult.validate().
      final invalid = GameResult(
        id: 's',
        childId: 'c',
        levelId: 'l',
        totalQuestions: 5,
        correctAnswers: 5,
        wrongAnswers: 0,
        score: 6,
        accuracy: 120.0,
        totalAttempts: 5,
        hintsUsed: 0,
        starsEarned: 0,
        isCompleted: true,
        isPassed: true,
        startedAt: baseNow,
        completedAt: baseNow,
      );

      await expectLater(
        () => service.saveGameResult(invalid),
        throwsA(
          isA<GameProgressException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('GameResult is invalid'),
              contains('Score must not exceed total questions'),
            ),
          ),
        ),
      );
      expect(repo.createCallCount, 0);
    });

    test('incomplete result is rejected', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      final incomplete = buildResult(
        isCompleted: false,
        isPassed: false,
        completedAt: null,
      );

      await expectLater(
        () => service.saveGameResult(incomplete),
        throwsA(
          isA<GameProgressException>().having(
            (e) => e.message,
            'message',
            contains('not completed'),
          ),
        ),
      );
      expect(repo.createCallCount, 0);
    });

    test('completed result with null completedAt is rejected by the '
        'service-level guard', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      // _AlwaysValidGameResult overrides validate() to return an empty list,
      // so the service-level completedAt guard is what is being exercised
      // here, not GameResult.validate().
      final missingCompletedAt = _AlwaysValidGameResult(
        id: 's',
        childId: 'c',
        levelId: 'l',
        totalQuestions: 10,
        correctAnswers: 8,
        wrongAnswers: 2,
        score: 8,
        accuracy: 80.0,
        totalAttempts: 10,
        hintsUsed: 0,
        starsEarned: 3,
        isCompleted: true,
        isPassed: true,
        startedAt: baseNow,
        completedAt: null,
      );

      await expectLater(
        () => service.saveGameResult(missingCompletedAt),
        throwsA(
          isA<GameProgressException>().having(
            (e) => e.message,
            'message',
            contains(
              'GameResult is marked completed but has no completedAt '
              'timestamp',
            ),
          ),
        ),
      );
      expect(repo.createCallCount, 0);
    });

    test('totalQuestions == 0 is rejected', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      final zeroQuestions = GameResult(
        id: 's',
        childId: 'c',
        levelId: 'l',
        totalQuestions: 0,
        correctAnswers: 0,
        wrongAnswers: 0,
        score: 0,
        accuracy: 0.0,
        totalAttempts: 0,
        hintsUsed: 0,
        starsEarned: 0,
        isCompleted: true,
        isPassed: false,
        startedAt: baseNow,
        completedAt: baseNow,
      );

      await expectLater(
        () => service.saveGameResult(zeroQuestions),
        throwsA(
          isA<GameProgressException>().having(
            (e) => e.message,
            'message',
            contains('totalQuestions must be > 0'),
          ),
        ),
      );
      expect(repo.createCallCount, 0);
    });

    test('accuracy mismatch greater than 0.5 is rejected', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      // score 8 / 10 => 80.0, but result claims 81.0 (delta 1.0 > 0.5).
      final mismatched = buildResult(score: 8, accuracy: 81.0);

      await expectLater(
        () => service.saveGameResult(mismatched),
        throwsA(
          isA<GameProgressException>().having(
            (e) => e.message,
            'message',
            contains('does not match'),
          ),
        ),
      );
      expect(repo.createCallCount, 0);
    });

    test('accuracy difference within 0.5 is accepted', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      // score 8 / 10 => 80.0, result claims 80.4 (delta 0.4 <= 0.5).
      final withinTolerance = buildResult(score: 8, accuracy: 80.4);

      final outcome = await service.saveGameResult(withinTolerance);
      expect(outcome.isSaved, isTrue);
      expect(repo.createCallCount, 1);
      // The value is passed through unchanged, not recomputed.
      expect(repo.lastProgressForCreate!.accuracy, 80.4);
    });
  });

  // =========================================================================
  // C. Progress mapping
  // =========================================================================

  group('Progress mapping', () {
    test('childId maps correctly', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(childId: 'child-42'));

      expect(repo.lastChildIdForCreate, 'child-42');
      expect(repo.lastProgressForCreate!.childId, 'child-42');
    });

    test('levelId maps to activityId', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(levelId: 'level-xyz'));

      expect(repo.lastProgressForCreate!.activityId, 'level-xyz');
    });

    test('score maps correctly', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(totalQuestions: 10, score: 7));

      expect(repo.lastProgressForCreate!.score, 7);
    });

    test('totalQuestions maps to maxScore', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(totalQuestions: 20, score: 10));

      expect(repo.lastProgressForCreate!.maxScore, 20);
    });

    test('accuracy is preserved', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(totalQuestions: 4, score: 3));

      // 3 / 4 => 75.0, stored unchanged.
      expect(repo.lastProgressForCreate!.accuracy, 75.0);
    });

    test('activityType is alphabet', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult());

      expect(
        repo.lastProgressForCreate!.activityType,
        LearningActivityType.alphabet,
      );
    });

    test('starsEarned is preserved', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(starsEarned: 2));

      expect(repo.lastProgressForCreate!.starsEarned, 2);
    });

    test('passed result maps to completed status', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(isPassed: true));

      final p = repo.lastProgressForCreate!;
      expect(p.status, LearningAttemptStatus.completed);
      expect(p.isCompleted, isTrue);
      expect(p.completedAt, isNotNull);
    });

    test(
      'failed but completed result maps to failed status and isCompleted false',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);

        await service.saveGameResult(
          buildResult(totalQuestions: 10, score: 3, isPassed: false),
        );

        final p = repo.lastProgressForCreate!;
        expect(p.status, LearningAttemptStatus.failed);
        expect(p.isCompleted, isFalse);
      },
    );

    test('failed result stores completedAt as null', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(
        buildResult(totalQuestions: 10, score: 3, isPassed: false),
      );

      expect(repo.lastProgressForCreate!.completedAt, isNull);
    });

    test(
      'createdAt and updatedAt use the result completedAt timestamp',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        final completedAt = DateTime.utc(2026, 3, 15, 14, 30);

        await service.saveGameResult(buildResult(completedAt: completedAt));

        final p = repo.lastProgressForCreate!;
        expect(p.createdAt, completedAt.toUtc());
        expect(p.updatedAt, completedAt.toUtc());
      },
    );
  });

  // =========================================================================
  // D. Repository interaction
  // =========================================================================

  group('Repository interaction', () {
    test('createProgress is called exactly once for a valid save', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult());

      expect(repo.createCallCount, 1);
    });

    test('correct childId is passed to the repository', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      await service.saveGameResult(buildResult(childId: 'kid-9'));

      expect(repo.lastChildIdForCreate, 'kid-9');
    });

    test(
      'mapped LearningProgress record is passed to the repository',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);

        await service.saveGameResult(
          buildResult(
            childId: 'c',
            levelId: 'l',
            score: 4,
            totalQuestions: 5,
            starsEarned: 1,
          ),
        );

        final p = repo.lastProgressForCreate!;
        expect(p.childId, 'c');
        expect(p.activityId, 'l');
        expect(p.activityType, LearningActivityType.alphabet);
        expect(p.score, 4);
        expect(p.maxScore, 5);
        expect(p.starsEarned, 1);
      },
    );

    test(
      'returned progress reflects repository-generated document id',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);

        final outcome = await service.saveGameResult(
          buildResult(id: 'session-1'),
        );

        // The repository ignores the caller id and generates its own; the
        // service returns whatever the repository gave back.
        expect(outcome.progress, isNotNull);
        expect(outcome.progress!.id, isNot('session-1'));
        expect(outcome.progress!.id, startsWith('auto-'));
      },
    );

    test(
      'calling saveGameResult twice produces two repository writes',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);

        final result = buildResult();
        final first = await service.saveGameResult(result);
        final second = await service.saveGameResult(result);

        expect(first.isSaved, isTrue);
        expect(second.isSaved, isTrue);
        expect(repo.createCallCount, 2);
        expect(repo.stored.length, 2);
        // Two distinct documents, since the repository auto-generates ids.
        expect(repo.stored[0].id, isNot(repo.stored[1].id));
      },
    );
  });

  // =========================================================================
  // E. Exception handling
  // =========================================================================

  group('Exception handling', () {
    test(
      'FirebaseException from createProgress propagates unchanged',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        final firebaseError = FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
        );
        repo.onCreate = () => throw firebaseError;

        await expectLater(
          () => service.saveGameResult(buildResult()),
          throwsA(same(firebaseError)),
        );
      },
    );

    test(
      'ProgressRepositoryException from createProgress is wrapped',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        final repositoryError = ProgressRepositoryException(
          'child does not exist',
        );
        repo.onCreate = () => throw repositoryError;

        await expectLater(
          () => service.saveGameResult(buildResult()),
          throwsA(
            isA<GameProgressException>()
                .having(
                  (e) => e.message,
                  'message',
                  contains('Failed to save game-progress record'),
                )
                .having((e) => e.cause, 'cause', same(repositoryError)),
          ),
        );
      },
    );

    test('LearningProgress.create ArgumentError is wrapped when reached '
        'through a save that passes service-side validation', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);

      // starsEarned = 5 passes GameResult.validate() (>= 0) but violates
      // LearningProgress's 0..3 constraint, so LearningProgress.create throws
      // ArgumentError, which the service must wrap.
      final tooManyStars = buildResult(starsEarned: 5);

      await expectLater(
        () => service.saveGameResult(tooManyStars),
        throwsA(
          isA<GameProgressException>()
              .having(
                (e) => e.message,
                'message',
                contains('LearningProgress.create rejected the mapped record'),
              )
              .having((e) => e.cause, 'cause', isA<ArgumentError>()),
        ),
      );
      expect(repo.createCallCount, 0);
    });
  });

  // =========================================================================
  // F. Retrieval
  // =========================================================================

  group('Retrieval', () {
    test('getGameProgressForChild returns only alphabet progress', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);
      repo.stored.addAll([
        buildProgress(id: 'p1', activityType: LearningActivityType.alphabet),
        buildProgress(id: 'p2', activityType: LearningActivityType.counting),
        buildProgress(
          id: 'p3',
          activityType: LearningActivityType.letterTracing,
        ),
        buildProgress(id: 'p4', activityType: LearningActivityType.alphabet),
      ]);

      final result = await service.getGameProgressForChild('child-1');

      expect(result.map((p) => p.id), ['p1', 'p4']);
      expect(
        result.every((p) => p.activityType == LearningActivityType.alphabet),
        isTrue,
      );
    });

    test(
      'getGameProgressForChild returns only records for the given child',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        repo.stored.addAll([
          buildProgress(id: 'p1', childId: 'child-1'),
          buildProgress(id: 'p2', childId: 'child-2'),
          buildProgress(id: 'p3', childId: 'child-1'),
        ]);

        final result = await service.getGameProgressForChild('child-1');

        expect(result.map((p) => p.id), ['p1', 'p3']);
      },
    );

    test(
      'getGameProgressForChild returns empty list when no records match',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        repo.stored.add(
          buildProgress(activityType: LearningActivityType.counting),
        );

        final result = await service.getGameProgressForChild('child-1');
        expect(result, isEmpty);
      },
    );

    test(
      'getGameProgressForChild returns empty list when repository empty',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);

        final result = await service.getGameProgressForChild('child-1');
        expect(result, isEmpty);
      },
    );

    test(
      'getGameProgressForLevel returns only records matching levelId',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        repo.stored.addAll([
          buildProgress(id: 'p1', activityId: 'level-1'),
          buildProgress(id: 'p2', activityId: 'level-2'),
          buildProgress(id: 'p3', activityId: 'level-1'),
        ]);

        final result = await service.getGameProgressForLevel(
          childId: 'child-1',
          levelId: 'level-1',
        );

        expect(result.map((p) => p.id), ['p1', 'p3']);
      },
    );

    test(
      'getGameProgressForLevel returns empty list when no records match',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        repo.stored.add(buildProgress(id: 'p1', activityId: 'level-1'));

        final result = await service.getGameProgressForLevel(
          childId: 'child-1',
          levelId: 'missing',
        );
        expect(result, isEmpty);
      },
    );

    test('getGameProgressForLevel excludes non-alphabet records even at same level', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);
      repo.stored.addAll([
        buildProgress(id: 'p1', activityId: 'level-1'),
        buildProgress(
          id: 'p2',
          activityId: 'level-1',
          activityType: LearningActivityType.counting,
        ),
      ]);

      final result = await service.getGameProgressForLevel(
        childId: 'child-1',
        levelId: 'level-1',
      );
      expect(result.map((p) => p.id), ['p1']);
    });

    test(
      'FirebaseException from getAllProgress propagates unchanged',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        final firebaseError = FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unavailable',
        );
        repo.onGetAll = () => throw firebaseError;

        await expectLater(
          () => service.getGameProgressForChild('child-1'),
          throwsA(same(firebaseError)),
        );
      },
    );

    test(
      'ProgressRepositoryException from getAllProgress is wrapped',
      () async {
        final repo = _FakeLearningProgressRepository();
        final service = GameProgressService(repository: repo);
        final repositoryError = ProgressRepositoryException(
          'child does not exist',
        );
        repo.onGetAll = () => throw repositoryError;

        await expectLater(
          () => service.getGameProgressForChild('child-1'),
          throwsA(
            isA<GameProgressException>()
                .having(
                  (e) => e.message,
                  'message',
                  contains('Failed to load game-progress records'),
                )
                .having((e) => e.cause, 'cause', same(repositoryError)),
          ),
        );
      },
    );

    test('getGameProgressForLevel wraps ProgressRepositoryException from '
        'getAllProgress', () async {
      final repo = _FakeLearningProgressRepository();
      final service = GameProgressService(repository: repo);
      repo.onGetAll = () => throw ProgressRepositoryException('boom');

      await expectLater(
        () => service.getGameProgressForLevel(
          childId: 'child-1',
          levelId: 'level-1',
        ),
        throwsA(
          isA<GameProgressException>().having(
            (e) => e.message,
            'message',
            contains('Failed to load game-progress records'),
          ),
        ),
      );
    });
  });
}
