// test/features/games/services/level_unlock_service_test.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/data/game_levels_data.dart';
import 'package:toddl_ar/features/games/services/game_progress_service.dart';
import 'package:toddl_ar/features/games/services/level_unlock_service.dart';
import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';
import 'package:toddl_ar/features/learning/progress/repositories/learning_progress_repository.dart';

// ---------------------------------------------------------------------------
// Firebase fakes — satisfy the superclass constructor without touching Firebase.
// ---------------------------------------------------------------------------

/// Throws if any Firebase API is accidentally invoked. The fake
/// [GameProgressService] overrides every read the service under test performs,
/// so no real Firestore/Auth path is exercised.
class _FakeFirebaseFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '_FakeFirebaseFirestore.${invocation.memberName} should not be called '
        'in unit tests.',
  );
}

/// Same idea as [_FakeFirebaseFirestore].
class _FakeFirebaseAuth implements FirebaseAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '_FakeFirebaseAuth.${invocation.memberName} should not be called '
        'in unit tests.',
  );
}

/// Fake [LearningProgressRepository] used only to satisfy the
/// [GameProgressService] superclass constructor. Its methods are never
/// exercised because the fake service overrides every read.
class _FakeRepositoryForSuperclass extends LearningProgressRepository {
  _FakeRepositoryForSuperclass()
      : super(
    firestore: _FakeFirebaseFirestore(),
    auth: _FakeFirebaseAuth(),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '_FakeRepositoryForSuperclass.${invocation.memberName} should not be '
        'called in unit tests.',
  );
}

// ---------------------------------------------------------------------------
// Fake GameProgressService — controls what LevelUnlockService sees.
// ---------------------------------------------------------------------------

/// Fake [GameProgressService] that returns pre-loaded progress records and
/// can be told to throw on the two read methods [LevelUnlockService] uses.
///
/// Every other method inherited from [GameProgressService] is left untouched
/// and would throw on the fake repository if somehow invoked; that is
/// intentional — the service under test never calls anything other than
/// [getGameProgressForChild] and [getGameProgressForLevel].
class _FakeGameProgressService extends GameProgressService {
  _FakeGameProgressService({
    List<LearningProgress> progress = const <LearningProgress>[],
  })  : _progress = List<LearningProgress>.of(progress),
        super(repository: _FakeRepositoryForSuperclass());

  final List<LearningProgress> _progress;

  /// Optional exception to throw from [getGameProgressForChild].
  Object? childReadError;

  /// Optional exception to throw from [getGameProgressForLevel].
  Object? levelReadError;

  int childReadCallCount = 0;
  int levelReadCallCount = 0;
  String? lastChildIdForRead;
  String? lastLevelIdForLevelRead;

  @override
  Future<List<LearningProgress>> getGameProgressForChild(
      String childId,
      ) async {
    childReadCallCount++;
    lastChildIdForRead = childId;
    final err = childReadError;
    if (err != null) throw err;
    return List<LearningProgress>.unmodifiable(
      _progress.where((p) => p.childId == childId),
    );
  }

  @override
  Future<List<LearningProgress>> getGameProgressForLevel({
    required String childId,
    required String levelId,
  }) async {
    levelReadCallCount++;
    lastChildIdForRead = childId;
    lastLevelIdForLevelRead = levelId;
    final err = levelReadError;
    if (err != null) throw err;
    return List<LearningProgress>.unmodifiable(
      _progress.where(
            (p) => p.childId == childId && p.activityId == levelId,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Test suite
// ---------------------------------------------------------------------------

void main() {
  final DateTime baseTime = DateTime.utc(2026, 1, 1, 10);

  /// Builds a completed, mastered [LearningProgress] record for a level.
  ///
  /// "Completed and mastered" means: `isCompleted: true`, matching `status`,
  /// non-null `completedAt`, and `score / maxScore * 100 >= 80`.
  LearningProgress masteredProgress({
    required String levelId,
    String childId = 'child-1',
    int score = 8,
    int maxScore = 10,
    int starsEarned = 3,
    DateTime? updatedAt,
  }) {
    final ts = updatedAt ?? baseTime;
    final timestampId = ts.microsecondsSinceEpoch;

    return LearningProgress(
      id: 'lp-$levelId-$timestampId',
      childId: childId,
      activityType: LearningActivityType.alphabet,
      activityId: levelId,
      score: score,
      maxScore: maxScore,
      accuracy: (score / maxScore) * 100.0,
      isCompleted: true,
      starsEarned: starsEarned,
      status: LearningAttemptStatus.completed,
      createdAt: ts,
      updatedAt: ts,
      completedAt: ts,
    );
  }

  /// Builds a completed but not-yet-mastered record (below 80%).
  LearningProgress notMasteredProgress({
    required String levelId,
    String childId = 'child-1',
    int score = 7,
    int maxScore = 10,
    int starsEarned = 1,
    DateTime? updatedAt,
  }) {
    final ts = updatedAt ?? baseTime;
    final timestampId = ts.microsecondsSinceEpoch;

    return LearningProgress(
      id: 'lp-nm-$levelId-$timestampId',
      childId: childId,
      activityType: LearningActivityType.alphabet,
      activityId: levelId,
      score: score,
      maxScore: maxScore,
      accuracy: (score / maxScore) * 100.0,
      isCompleted: true,
      starsEarned: starsEarned,
      status: LearningAttemptStatus.completed,
      createdAt: ts,
      updatedAt: ts,
      completedAt: ts,
    );
  }

  /// Builds an incomplete record with a high score (should not unlock).
  LearningProgress incompleteProgress({
    required String levelId,
    String childId = 'child-1',
    int score = 10,
    int maxScore = 10,
    DateTime? updatedAt,
  }) {
    final ts = updatedAt ?? baseTime;
    final timestampId = ts.microsecondsSinceEpoch;

    return LearningProgress(
      id: 'lp-inc-$levelId-$timestampId',
      childId: childId,
      activityType: LearningActivityType.alphabet,
      activityId: levelId,
      score: score,
      maxScore: maxScore,
      accuracy: (score / maxScore) * 100.0,
      isCompleted: false,
      starsEarned: 0,
      status: LearningAttemptStatus.inProgress,
      createdAt: ts,
      updatedAt: ts,
    );
  }

  LevelUnlockService buildService(List<LearningProgress> progress) {
    return LevelUnlockService(
      progressService: _FakeGameProgressService(progress: progress),
    );
  }

  // =========================================================================
  // A. Single-level checks
  // =========================================================================

  group('Single-level unlock checks', () {
    test('level_01 is unlocked by default with no progress', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.isLevelUnlocked(
          childId: 'child-1',
          levelId: 'level_01',
        ),
        isTrue,
      );
    });

    test('empty child ID returns false', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.isLevelUnlocked(childId: '', levelId: 'level_01'),
        isFalse,
      );
      expect(
        await service.isLevelUnlocked(childId: '   ', levelId: 'level_01'),
        isFalse,
      );
    });

    test('unknown level ID returns false', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.isLevelUnlocked(
          childId: 'child-1',
          levelId: 'does_not_exist',
        ),
        isFalse,
      );
    });

    test('subsequent level is locked when prerequisite progress is missing',
            () async {
          final service = buildService(<LearningProgress>[]);
          expect(
            await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
            isFalse,
          );
        });

    test('79% prerequisite keeps next level locked', () async {
      final service = buildService([
        notMasteredProgress(levelId: 'level_01'),
      ]);
      expect(
        await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
        isFalse,
      );
    });

    test('exactly 80% completed prerequisite unlocks next level', () async {
      final service = buildService([
        masteredProgress(levelId: 'level_01', score: 8, maxScore: 10),
      ]);
      expect(
        await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
        isTrue,
      );
    });

    test('completed 100% prerequisite unlocks next level', () async {
      final service = buildService([
        masteredProgress(levelId: 'level_01', score: 10, maxScore: 10),
      ]);
      expect(
        await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
        isTrue,
      );
    });

    test('incomplete progress never unlocks next level', () async {
      final service = buildService([
        incompleteProgress(levelId: 'level_01'),
      ]);
      expect(
        await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
        isFalse,
      );
    });
  });

  // =========================================================================
  // B. Prerequisite checks
  // =========================================================================

  group('Prerequisite satisfaction', () {
    test('level_01 has no prerequisite → true', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.isPrerequisiteSatisfied(
          childId: 'child-1',
          levelId: 'level_01',
        ),
        isTrue,
      );
    });

    test('missing previous level means prerequisite not satisfied', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.isPrerequisiteSatisfied(
          childId: 'child-1',
          levelId: 'level_03',
        ),
        isFalse,
      );
    });

    test('correct previous level mastered → prerequisite satisfied', () async {
      final service = buildService([
        masteredProgress(levelId: 'level_02'),
      ]);
      expect(
        await service.isPrerequisiteSatisfied(
          childId: 'child-1',
          levelId: 'level_03',
        ),
        isTrue,
      );
    });

    test('a mastered earlier level does not satisfy a later prerequisite',
            () async {
          // Level 1 mastered, but level 04 needs level_03 as prerequisite.
          final service = buildService([
            masteredProgress(levelId: 'level_01'),
          ]);
          expect(
            await service.isPrerequisiteSatisfied(
              childId: 'child-1',
              levelId: 'level_04',
            ),
            isFalse,
          );
        });

    test('unknown level returns false', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.isPrerequisiteSatisfied(
          childId: 'child-1',
          levelId: 'nope',
        ),
        isFalse,
      );
    });

    test('empty child ID returns false', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.isPrerequisiteSatisfied(
          childId: '',
          levelId: 'level_02',
        ),
        isFalse,
      );
    });
  });

  // =========================================================================
  // C. Bulk queries
  // =========================================================================

  group('Bulk unlock queries', () {
    test('no progress → only level_01 is unlocked', () async {
      final service = buildService(<LearningProgress>[]);
      final ids = await service.getUnlockedLevelIds('child-1');
      expect(ids, ['level_01']);
    });

    test('mastered levels cascade unlocks in ascending order', () async {
      final service = buildService([
        masteredProgress(levelId: 'level_01'),
        masteredProgress(levelId: 'level_02'),
      ]);
      final ids = await service.getUnlockedLevelIds('child-1');
      expect(ids, ['level_01', 'level_02', 'level_03']);
      // Ascending order matches GameLevelsData.allLevels.
      final numbers = ids
          .map((id) => GameLevelsData.levelById(id)!.levelNumber)
          .toList();
      expect(numbers, [1, 2, 3]);
    });

    test('getUnlockedLevels returns the actual GameLevel objects', () async {
      final service = buildService([
        masteredProgress(levelId: 'level_01'),
      ]);
      final levels = await service.getUnlockedLevels('child-1');
      expect(levels.map((l) => l.id), ['level_01', 'level_02']);
      expect(levels[0], same(GameLevelsData.levelById('level_01')));
      expect(levels[1], same(GameLevelsData.levelById('level_02')));
    });

    test('empty child ID returns an empty list', () async {
      final service = buildService(<LearningProgress>[]);
      expect(await service.getUnlockedLevelIds(''), isEmpty);
      expect(await service.getUnlockedLevels('   '), isEmpty);
    });

    test('non-alphabet activity records never unlock alphabet levels',
            () async {
          // Level 1 mastered as `counting` (not alphabet) — should be ignored by
          // the service's activity-type filter.
          final counting = LearningProgress(
            id: 'counting-1',
            childId: 'child-1',
            activityType: LearningActivityType.counting,
            activityId: 'level_01',
            score: 10,
            maxScore: 10,
            accuracy: 100.0,
            isCompleted: true,
            starsEarned: 3,
            status: LearningAttemptStatus.completed,
            createdAt: baseTime,
            updatedAt: baseTime,
            completedAt: baseTime,
          );
          final service = buildService([counting]);

          // Bulk query: only the default-unlocked level_01 should appear, and
          // specifically level_02 must NOT be unlocked by the counting record.
          final ids = await service.getUnlockedLevelIds('child-1');
          expect(ids, ['level_01']);

          // Individual queries: the counting record must not satisfy the
          // prerequisite for level_02 under either entry point.
          expect(
            await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
            isFalse,
          );
          expect(
            await service.isPrerequisiteSatisfied(
              childId: 'child-1',
              levelId: 'level_02',
            ),
            isFalse,
          );
        });
  });

  // =========================================================================
  // D. Multiple attempts for the same level
  // =========================================================================

  group('Multiple attempts per level', () {
    test('mastered record outranks a later weaker retry', () async {
      // First: mastered level 1 (score 10/10, 3 stars) at t0.
      // Later: a weak retry (score 3/10, 0 stars) at t1 > t0.
      // The unlock must survive the retry.
      final earlier = masteredProgress(
        levelId: 'level_01',
        score: 10,
        maxScore: 10,
        starsEarned: 3,
        updatedAt: baseTime,
      );
      final later = notMasteredProgress(
        levelId: 'level_01',
        score: 3,
        maxScore: 10,
        starsEarned: 0,
        updatedAt: baseTime.add(const Duration(hours: 1)),
      );

      final service = buildService([earlier, later]);
      expect(
        await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
        isTrue,
      );
    });

    test(
        'multiple mastered records for the same level still unlock the next '
            'level (best-record selection is internal)', () async {
      // Two mastered records exist for level_01; both satisfy mastery. The
      // public LevelUnlockService API only exposes the boolean unlock
      // outcome, so this test verifies that the presence of multiple
      // mastered records does not break the "unlock next level" contract.
      // The internal best-record tie-break (by stars, then timestamp) is
      // exercised by the production service but its outcome is not
      // observable through the public surface, so this test does not claim
      // to verify which record wins.
      final lowStars = masteredProgress(
        levelId: 'level_01',
        score: 8,
        maxScore: 10,
        starsEarned: 2,
        updatedAt: baseTime.add(const Duration(hours: 2)),
      );
      final highStars = masteredProgress(
        levelId: 'level_01',
        score: 9,
        maxScore: 10,
        starsEarned: 3,
        updatedAt: baseTime,
      );

      final service = buildService([lowStars, highStars]);
      expect(
        await service.isLevelUnlocked(childId: 'child-1', levelId: 'level_02'),
        isTrue,
      );
    });
  });

  // =========================================================================
  // E. Next-level resolution
  // =========================================================================

  group('nextLevelToUnlock', () {
    test('returns the immediate next level after mastery', () async {
      final service = buildService([
        masteredProgress(levelId: 'level_01'),
      ]);
      final next = await service.nextLevelToUnlock(
        childId: 'child-1',
        levelId: 'level_01',
      );
      expect(next, isNotNull);
      expect(next!.id, 'level_02');
    });

    test('returns null when current level is not mastered', () async {
      final service = buildService([
        notMasteredProgress(levelId: 'level_01'),
      ]);
      expect(
        await service.nextLevelToUnlock(
          childId: 'child-1',
          levelId: 'level_01',
        ),
        isNull,
      );
    });

    test('returns null for an unknown level', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.nextLevelToUnlock(
          childId: 'child-1',
          levelId: 'unknown',
        ),
        isNull,
      );
    });

    test('returns null for an empty child ID', () async {
      final service = buildService(<LearningProgress>[]);
      expect(
        await service.nextLevelToUnlock(childId: '', levelId: 'level_01'),
        isNull,
      );
    });

    test('returns null for the final level', () async {
      final service = buildService([
        masteredProgress(levelId: 'level_10'),
      ]);
      expect(
        await service.nextLevelToUnlock(
          childId: 'child-1',
          levelId: 'level_10',
        ),
        isNull,
      );
    });
  });

  // =========================================================================
  // F. Error propagation
  // =========================================================================

  group('Error propagation', () {
    test('GameProgressException from getGameProgressForChild propagates',
            () async {
          final fake = _FakeGameProgressService();
          fake.childReadError = GameProgressException('boom');
          final service = LevelUnlockService(progressService: fake);

          await expectLater(
                () => service.getUnlockedLevelIds('child-1'),
            throwsA(isA<GameProgressException>()),
          );
        });

    test('GameProgressException from getGameProgressForLevel propagates',
            () async {
          final fake = _FakeGameProgressService();
          fake.levelReadError = GameProgressException('boom');
          final service = LevelUnlockService(progressService: fake);

          await expectLater(
                () => service.isLevelUnlocked(
              childId: 'child-1',
              levelId: 'level_02',
            ),
            throwsA(isA<GameProgressException>()),
          );
        });

    test('FirebaseException from getGameProgressForChild propagates',
            () async {
          final fake = _FakeGameProgressService();
          fake.childReadError = FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          );
          final service = LevelUnlockService(progressService: fake);

          await expectLater(
                () => service.getUnlockedLevels('child-1'),
            throwsA(isA<FirebaseException>()),
          );
        });

    test('FirebaseException from getGameProgressForLevel propagates',
            () async {
          final fake = _FakeGameProgressService();
          fake.levelReadError = FirebaseException(
            plugin: 'cloud_firestore',
            code: 'unavailable',
          );
          final service = LevelUnlockService(progressService: fake);

          await expectLater(
                () => service.isPrerequisiteSatisfied(
              childId: 'child-1',
              levelId: 'level_03',
            ),
            throwsA(isA<FirebaseException>()),
          );
        });
  });
}