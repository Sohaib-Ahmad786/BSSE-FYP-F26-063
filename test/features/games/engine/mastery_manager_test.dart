// test/features/games/engine/mastery_manager_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/engine/mastery_manager.dart';
import 'package:toddl_ar/features/games/models/level_progress.dart';
import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  final DateTime baseTime = DateTime.utc(2026, 1, 1, 10);

  /// Builds a [LevelProgress] using the actual `const` constructor.
  ///
  /// The model does not enforce its own `validate()` rules on construction,
  /// so deliberately invalid values (e.g. `correctAnswers > totalQuestions`)
  /// are constructible here and are exercised by the "invalid data" tests.
  LevelProgress buildLevelProgress({
    String id = 'lp-1',
    String childId = 'child-1',
    String levelId = 'level-1',
    bool isUnlocked = true,
    bool isCompleted = false,
    bool isMastered = false,
    int bestScore = 0,
    int totalQuestions = 10,
    int correctAnswers = 0,
    int totalAttempts = 0,
    int hintsUsed = 0,
    double bestAccuracy = 0.0,
    int starsEarned = 0,
    DateTime? completedAt,
    DateTime? lastPlayedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final ts = createdAt ?? baseTime;
    return LevelProgress(
      id: id,
      childId: childId,
      levelId: levelId,
      isUnlocked: isUnlocked,
      isCompleted: isCompleted,
      isMastered: isMastered,
      bestScore: bestScore,
      totalQuestions: totalQuestions,
      correctAnswers: correctAnswers,
      totalAttempts: totalAttempts,
      hintsUsed: hintsUsed,
      bestAccuracy: bestAccuracy,
      starsEarned: starsEarned,
      completedAt: completedAt,
      lastPlayedAt: lastPlayedAt,
      createdAt: ts,
      updatedAt: updatedAt ?? ts,
    );
  }

  /// Builds a [LearningProgress] using the actual `const` constructor.
  ///
  /// The model does not enforce its own `validate()` rules on construction,
  /// so invalid `score` / `maxScore` combinations are constructible here.
  LearningProgress buildLearningProgress({
    String id = 'lnp-1',
    String childId = 'child-1',
    LearningActivityType activityType = LearningActivityType.alphabet,
    String activityId = 'level-1',
    int score = 0,
    int maxScore = 10,
    double accuracy = 0.0,
    bool isCompleted = false,
    int starsEarned = 0,
    LearningAttemptStatus status = LearningAttemptStatus.inProgress,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    final ts = createdAt ?? baseTime;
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
      completedAt: completedAt,
    );
  }

  // =========================================================================
  // A. Shared threshold
  // =========================================================================

  group('Shared threshold', () {
    test('masteryThresholdPercentage equals 80.0', () {
      expect(MasteryManager.masteryThresholdPercentage, 80.0);
    });

    test('getMasteryThresholdPercentage() returns 80.0', () {
      const manager = MasteryManager();
      expect(manager.getMasteryThresholdPercentage(), 80.0);
    });

    test('getter and constant return the same value', () {
      const manager = MasteryManager();
      expect(
        manager.getMasteryThresholdPercentage(),
        MasteryManager.masteryThresholdPercentage,
      );
    });

    test('both models are compared against the same constant', () {
      // At exactly the threshold both succeed; one hundredth of a point
      // below the threshold both fail. This proves the two model-specific
      // methods share the single constant.
      const manager = MasteryManager();

      final atThresholdLevel = buildLevelProgress(
        totalQuestions: 10,
        correctAnswers: 8,
      );
      final belowThresholdLevel = buildLevelProgress(
        totalQuestions: 100,
        correctAnswers: 79,
      );
      final atThresholdLearning = buildLearningProgress(
        score: 8,
        maxScore: 10,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: baseTime,
      );
      final belowThresholdLearning = buildLearningProgress(
        score: 79,
        maxScore: 100,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: baseTime,
      );

      expect(manager.isLevelMastered(atThresholdLevel), isTrue);
      expect(manager.isLevelMastered(belowThresholdLevel), isFalse);
      expect(manager.isLearningProgressMastered(atThresholdLearning), isTrue);
      expect(
        manager.isLearningProgressMastered(belowThresholdLearning),
        isFalse,
      );
    });
  });

  // =========================================================================
  // B. LevelProgress — arithmetic
  // =========================================================================

  group('LevelProgress arithmetic', () {
    const manager = MasteryManager();

    test('0 of 10 → 0.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 0),
        ),
        0.0,
      );
    });

    test('5 of 10 → 50.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 5),
        ),
        50.0,
      );
    });

    test('79 of 100 → 79.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 100, correctAnswers: 79),
        ),
        79.0,
      );
    });

    test('8 of 10 → 80.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 8),
        ),
        80.0,
      );
    });

    test('9 of 10 → 90.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 9),
        ),
        90.0,
      );
    });

    test('10 of 10 → 100.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 10),
        ),
        100.0,
      );
    });

    test('1 of 3 → approximately 33.33%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 3, correctAnswers: 1),
        ),
        closeTo(100.0 / 3.0, 1e-9),
      );
    });

    test('2 of 3 → approximately 66.67%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 3, correctAnswers: 2),
        ),
        closeTo(200.0 / 3.0, 1e-9),
      );
    });
  });

  // =========================================================================
  // C. LevelProgress — boundary
  // =========================================================================

  group('LevelProgress boundary', () {
    const manager = MasteryManager();

    test('0% is not mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 0),
        ),
        isFalse,
      );
    });

    test('50% is not mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 5),
        ),
        isFalse,
      );
    });

    test('79% is not mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 100, correctAnswers: 79),
        ),
        isFalse,
      );
    });

    test('exactly 80% is mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 8),
        ),
        isTrue,
      );
    });

    test('90% is mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 9),
        ),
        isTrue,
      );
    });

    test('100% is mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 10, correctAnswers: 10),
        ),
        isTrue,
      );
    });

    test('null progress is not mastered', () {
      expect(manager.isLevelMastered(null), isFalse);
    });
  });

  // =========================================================================
  // D. LevelProgress — invalid data
  // =========================================================================

  group('LevelProgress invalid data', () {
    const manager = MasteryManager();

    test('totalQuestions == 0 returns 0.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 0, correctAnswers: 0),
        ),
        0.0,
      );
    });

    test('totalQuestions == 0 is not mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 0, correctAnswers: 0),
        ),
        isFalse,
      );
    });

    test('negative totalQuestions returns 0.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: -5, correctAnswers: 0),
        ),
        0.0,
      );
    });

    test('negative correctAnswers returns 0.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 10, correctAnswers: -1),
        ),
        0.0,
      );
    });

    test('correctAnswers > totalQuestions returns 0.0%', () {
      expect(
        manager.calculateMasteryPercentage(
          buildLevelProgress(totalQuestions: 5, correctAnswers: 10),
        ),
        0.0,
      );
    });

    test('correctAnswers > totalQuestions is not mastered', () {
      expect(
        manager.isLevelMastered(
          buildLevelProgress(totalQuestions: 5, correctAnswers: 10),
        ),
        isFalse,
      );
    });

    test('returned percentages remain within 0.0–100.0 across inputs', () {
      final samples = <LevelProgress>[
        buildLevelProgress(totalQuestions: 0, correctAnswers: 0),
        buildLevelProgress(totalQuestions: -5, correctAnswers: 0),
        buildLevelProgress(totalQuestions: 10, correctAnswers: -1),
        buildLevelProgress(totalQuestions: 5, correctAnswers: 10),
        buildLevelProgress(totalQuestions: 100, correctAnswers: 79),
        buildLevelProgress(totalQuestions: 10, correctAnswers: 10),
      ];
      for (final p in samples) {
        final v = manager.calculateMasteryPercentage(p);
        expect(v, inInclusiveRange(0.0, 100.0));
      }
    });
  });

  // =========================================================================
  // E. LearningProgress — arithmetic
  // =========================================================================

  group('LearningProgress arithmetic', () {
    const manager = MasteryManager();

    test('0 of 10 → 0.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 0, maxScore: 10),
        ),
        0.0,
      );
    });

    test('5 of 10 → 50.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 5, maxScore: 10),
        ),
        50.0,
      );
    });

    test('79 of 100 → 79.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 79, maxScore: 100),
        ),
        79.0,
      );
    });

    test('8 of 10 → 80.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 8, maxScore: 10),
        ),
        80.0,
      );
    });

    test('9 of 10 → 90.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 9, maxScore: 10),
        ),
        90.0,
      );
    });

    test('10 of 10 → 100.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 10, maxScore: 10),
        ),
        100.0,
      );
    });

    test('1 of 3 → approximately 33.33%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 1, maxScore: 3),
        ),
        closeTo(100.0 / 3.0, 1e-9),
      );
    });

    test('2 of 3 → approximately 66.67%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 2, maxScore: 3),
        ),
        closeTo(200.0 / 3.0, 1e-9),
      );
    });
  });

  // =========================================================================
  // F. LearningProgress — completion gate + boundary
  // =========================================================================

  group('LearningProgress completion gate', () {
    const manager = MasteryManager();

    test('incomplete progress with 100% score is not mastered', () {
      final incomplete = buildLearningProgress(
        score: 10,
        maxScore: 10,
        isCompleted: false,
        // status is left at inProgress, matching isCompleted == false
      );
      expect(manager.isLearningProgressMastered(incomplete), isFalse);
    });

    test('completed progress with 79% score is not mastered', () {
      final below = buildLearningProgress(
        score: 79,
        maxScore: 100,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: baseTime,
      );
      expect(manager.isLearningProgressMastered(below), isFalse);
    });

    test('completed progress with exactly 80% score is mastered', () {
      final at = buildLearningProgress(
        score: 8,
        maxScore: 10,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: baseTime,
      );
      expect(manager.isLearningProgressMastered(at), isTrue);
    });

    test('completed progress with 90% score is mastered', () {
      final above = buildLearningProgress(
        score: 9,
        maxScore: 10,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: baseTime,
      );
      expect(manager.isLearningProgressMastered(above), isTrue);
    });

    test('completed progress with 100% score is mastered', () {
      final full = buildLearningProgress(
        score: 10,
        maxScore: 10,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: baseTime,
      );
      expect(manager.isLearningProgressMastered(full), isTrue);
    });

    test('null progress is not mastered', () {
      expect(manager.isLearningProgressMastered(null), isFalse);
    });
  });

  // =========================================================================
  // G. LearningProgress — invalid data
  // =========================================================================

  group('LearningProgress invalid data', () {
    const manager = MasteryManager();

    test('maxScore == 0 returns 0.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 0, maxScore: 0),
        ),
        0.0,
      );
    });

    test('negative maxScore returns 0.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 0, maxScore: -5),
        ),
        0.0,
      );
    });

    test('negative score returns 0.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: -1, maxScore: 10),
        ),
        0.0,
      );
    });

    test('score > maxScore returns 0.0%', () {
      expect(
        manager.calculateLearningProgressMasteryPercentage(
          buildLearningProgress(score: 15, maxScore: 10),
        ),
        0.0,
      );
    });

    test('score > maxScore is not mastered even if isCompleted is true', () {
      final invalid = buildLearningProgress(
        score: 15,
        maxScore: 10,
        isCompleted: true,
        status: LearningAttemptStatus.completed,
        completedAt: baseTime,
      );
      expect(manager.isLearningProgressMastered(invalid), isFalse);
    });

    test('returned percentages remain within 0.0–100.0 across inputs', () {
      final samples = <LearningProgress>[
        buildLearningProgress(score: 0, maxScore: 0),
        buildLearningProgress(score: 0, maxScore: -5),
        buildLearningProgress(score: -1, maxScore: 10),
        buildLearningProgress(score: 15, maxScore: 10),
        buildLearningProgress(score: 79, maxScore: 100),
        buildLearningProgress(score: 10, maxScore: 10),
      ];
      for (final p in samples) {
        final v = manager.calculateLearningProgressMasteryPercentage(p);
        expect(v, inInclusiveRange(0.0, 100.0));
      }
    });
  });
}