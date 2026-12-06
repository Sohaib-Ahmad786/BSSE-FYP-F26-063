// test/features/games/models/level_progress_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/models/level_progress.dart';

/// Sentinel used to distinguish "argument omitted" from "argument explicitly
/// null" in the [buildProgress] helper.
///
/// Passing `null` for a `DateTime?` parameter would normally collapse both
/// cases into `null`, which makes it impossible for tests to build a model
/// with `completedAt` explicitly set to `null`. By typing the helper
/// parameters as `Object?` and defaulting them to this sentinel, callers can
/// signal "omitted" (leave it alone) versus "explicit null" (pass `null`).
const Object _unset = _Unset();

class _Unset {
  const _Unset();
}

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  final DateTime fixedCreatedAt = DateTime.utc(2024, 1, 1, 10, 0, 0);
  final DateTime fixedUpdatedAt = DateTime.utc(2024, 1, 1, 12, 0, 0);
  final DateTime fixedCompletedAt = DateTime.utc(2024, 1, 1, 11, 0, 0);
  final DateTime fixedLastPlayedAt = DateTime.utc(2024, 1, 1, 11, 30, 0);

  /// Resolves a nullable-date parameter that may be `_unset` (use default),
  /// `null` (explicitly null), or a concrete `DateTime` (use as-is).
  DateTime? resolveDate(Object? value, DateTime defaultValue) {
    if (identical(value, _unset)) return defaultValue;
    return value as DateTime?;
  }

  LevelProgress buildProgress({
    String id = 'progress_01',
    String childId = 'child_01',
    String levelId = 'level_01',
    bool isUnlocked = true,
    bool isCompleted = true,
    bool isMastered = true,
    int bestScore = 9,
    int totalQuestions = 10,
    int correctAnswers = 9,
    int totalAttempts = 12,
    int hintsUsed = 2,
    double bestAccuracy = 90.0,
    int starsEarned = 3,
    Object? completedAt = _unset,
    Object? lastPlayedAt = _unset,
    Object? createdAt = _unset,
    Object? updatedAt = _unset,
  }) {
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
      completedAt: resolveDate(completedAt, fixedCompletedAt),
      lastPlayedAt: resolveDate(lastPlayedAt, fixedLastPlayedAt),
      createdAt: (resolveDate(createdAt, fixedCreatedAt))!,
      updatedAt: (resolveDate(updatedAt, fixedUpdatedAt))!,
    );
  }

  Map<String, dynamic> buildProgressMap({
    String id = 'progress_01',
    String childId = 'child_01',
    String levelId = 'level_01',
    bool isUnlocked = true,
    bool isCompleted = true,
    bool isMastered = true,
    int bestScore = 9,
    int totalQuestions = 10,
    int correctAnswers = 9,
    int totalAttempts = 12,
    int hintsUsed = 2,
    num bestAccuracy = 90.0,
    int starsEarned = 3,
    String? completedAt,
    String? lastPlayedAt,
    String? createdAt,
    String? updatedAt,
  }) {
    return <String, dynamic>{
      'id': id,
      'childId': childId,
      'levelId': levelId,
      'isUnlocked': isUnlocked,
      'isCompleted': isCompleted,
      'isMastered': isMastered,
      'bestScore': bestScore,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'totalAttempts': totalAttempts,
      'hintsUsed': hintsUsed,
      'bestAccuracy': bestAccuracy,
      'starsEarned': starsEarned,
      'completedAt': completedAt ?? fixedCompletedAt.toIso8601String(),
      'lastPlayedAt': lastPlayedAt ?? fixedLastPlayedAt.toIso8601String(),
      'createdAt': createdAt ?? fixedCreatedAt.toIso8601String(),
      'updatedAt': updatedAt ?? fixedUpdatedAt.toIso8601String(),
    };
  }

  // ---------------------------------------------------------------------------
  // Construction
  // ---------------------------------------------------------------------------

  group('LevelProgress — construction', () {
    test('assigns every field from the constructor', () {
      final progress = buildProgress();

      expect(progress.id, 'progress_01');
      expect(progress.childId, 'child_01');
      expect(progress.levelId, 'level_01');
      expect(progress.isUnlocked, isTrue);
      expect(progress.isCompleted, isTrue);
      expect(progress.isMastered, isTrue);
      expect(progress.bestScore, 9);
      expect(progress.totalQuestions, 10);
      expect(progress.correctAnswers, 9);
      expect(progress.totalAttempts, 12);
      expect(progress.hintsUsed, 2);
      expect(progress.bestAccuracy, 90.0);
      expect(progress.starsEarned, 3);
      expect(progress.completedAt!.toUtc(), fixedCompletedAt.toUtc());
      expect(progress.lastPlayedAt!.toUtc(), fixedLastPlayedAt.toUtc());
      expect(progress.createdAt.toUtc(), fixedCreatedAt.toUtc());
      expect(progress.updatedAt.toUtc(), fixedUpdatedAt.toUtc());
    });

    test('applies default values for optional and flag fields', () {
      final progress = LevelProgress(
        id: 'progress_02',
        childId: 'child_02',
        levelId: 'level_02',
        createdAt: fixedCreatedAt,
        updatedAt: fixedUpdatedAt,
      );

      expect(progress.isUnlocked, isFalse);
      expect(progress.isCompleted, isFalse);
      expect(progress.isMastered, isFalse);
      expect(progress.bestScore, 0);
      expect(progress.totalQuestions, 0);
      expect(progress.correctAnswers, 0);
      expect(progress.totalAttempts, 0);
      expect(progress.hintsUsed, 0);
      expect(progress.bestAccuracy, 0.0);
      expect(progress.starsEarned, 0);
      expect(progress.completedAt, isNull);
      expect(progress.lastPlayedAt, isNull);
    });

    test('accepts explicit null completedAt and lastPlayedAt', () {
      final progress = buildProgress(
        isCompleted: false,
        isMastered: false,
        completedAt: null,
        lastPlayedAt: null,
      );

      expect(progress.completedAt, isNull);
      expect(progress.lastPlayedAt, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // toMap
  // ---------------------------------------------------------------------------

  group('LevelProgress — toMap', () {
    test('serializes every field with the expected keys', () {
      final map = buildProgress().toMap();

      expect(map['id'], 'progress_01');
      expect(map['childId'], 'child_01');
      expect(map['levelId'], 'level_01');
      expect(map['isUnlocked'], isTrue);
      expect(map['isCompleted'], isTrue);
      expect(map['isMastered'], isTrue);
      expect(map['bestScore'], 9);
      expect(map['totalQuestions'], 10);
      expect(map['correctAnswers'], 9);
      expect(map['totalAttempts'], 12);
      expect(map['hintsUsed'], 2);
      expect(map['bestAccuracy'], 90.0);
      expect(map['starsEarned'], 3);
      expect(map['completedAt'], fixedCompletedAt.toIso8601String());
      expect(map['lastPlayedAt'], fixedLastPlayedAt.toIso8601String());
      expect(map['createdAt'], fixedCreatedAt.toIso8601String());
      expect(map['updatedAt'], fixedUpdatedAt.toIso8601String());
    });

    test('writes null for explicitly null nullable dates', () {
      final map = buildProgress(
        isCompleted: false,
        isMastered: false,
        completedAt: null,
        lastPlayedAt: null,
      ).toMap();

      expect(map.containsKey('completedAt'), isTrue);
      expect(map['completedAt'], isNull);
      expect(map.containsKey('lastPlayedAt'), isTrue);
      expect(map['lastPlayedAt'], isNull);
    });

    test('serializes dates as ISO 8601 strings', () {
      final map = buildProgress().toMap();

      expect(map['createdAt'], isA<String>());
      expect(map['updatedAt'], isA<String>());
      expect(
        DateTime.parse(map['createdAt'] as String).toUtc(),
        fixedCreatedAt.toUtc(),
      );
      expect(
        DateTime.parse(map['updatedAt'] as String).toUtc(),
        fixedUpdatedAt.toUtc(),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // fromMap
  // ---------------------------------------------------------------------------

  group('LevelProgress — fromMap', () {
    test('reconstructs a valid model from a complete map', () {
      final map = buildProgressMap();

      final progress = LevelProgress.fromMap(map);

      expect(progress.id, 'progress_01');
      expect(progress.childId, 'child_01');
      expect(progress.levelId, 'level_01');
      expect(progress.isUnlocked, isTrue);
      expect(progress.isCompleted, isTrue);
      expect(progress.isMastered, isTrue);
      expect(progress.bestScore, 9);
      expect(progress.totalQuestions, 10);
      expect(progress.correctAnswers, 9);
      expect(progress.totalAttempts, 12);
      expect(progress.hintsUsed, 2);
      expect(progress.bestAccuracy, 90.0);
      expect(progress.starsEarned, 3);
      expect(progress.completedAt!.toUtc(), fixedCompletedAt.toUtc());
      expect(progress.lastPlayedAt!.toUtc(), fixedLastPlayedAt.toUtc());
      expect(progress.createdAt.toUtc(), fixedCreatedAt.toUtc());
      expect(progress.updatedAt.toUtc(), fixedUpdatedAt.toUtc());
    });

    test('accepts null completedAt and lastPlayedAt', () {
      final map = buildProgressMap();
      map['completedAt'] = null;
      map['lastPlayedAt'] = null;

      final progress = LevelProgress.fromMap(map);

      expect(progress.completedAt, isNull);
      expect(progress.lastPlayedAt, isNull);
    });

    test('accepts integral double values for integer fields', () {
      final map = buildProgressMap();
      map['bestScore'] = 9.0;
      map['totalQuestions'] = 10.0;
      map['correctAnswers'] = 9.0;
      map['totalAttempts'] = 12.0;
      map['hintsUsed'] = 2.0;
      map['starsEarned'] = 3.0;

      final progress = LevelProgress.fromMap(map);

      expect(progress.bestScore, 9);
      expect(progress.totalQuestions, 10);
      expect(progress.correctAnswers, 9);
      expect(progress.totalAttempts, 12);
      expect(progress.hintsUsed, 2);
      expect(progress.starsEarned, 3);
    });

    test('accepts an integer for bestAccuracy', () {
      final map = buildProgressMap(bestAccuracy: 90);

      expect(LevelProgress.fromMap(map).bestAccuracy, 90.0);
    });

    test('accepts a double for bestAccuracy', () {
      final map = buildProgressMap(bestAccuracy: 89.5);

      expect(LevelProgress.fromMap(map).bestAccuracy, 89.5);
    });

    test('normalizes positive infinity bestAccuracy to 0.0', () {
      // `_parseDouble` rejects non-finite numbers, so `fromMap` falls back to
      // 0.0 for +∞.
      final map = buildProgressMap(bestAccuracy: double.infinity);

      expect(LevelProgress.fromMap(map).bestAccuracy, 0.0);
    });

    test('normalizes negative infinity bestAccuracy to 0.0', () {
      // `_parseDouble` rejects non-finite numbers, so `fromMap` falls back to
      // 0.0 for −∞.
      final map = buildProgressMap(bestAccuracy: double.negativeInfinity);

      expect(LevelProgress.fromMap(map).bestAccuracy, 0.0);
    });

    test('normalizes NaN bestAccuracy to 0.0', () {
      // `_parseDouble` rejects non-finite numbers, so `fromMap` falls back to
      // 0.0 for NaN.
      final map = buildProgressMap(bestAccuracy: double.nan);

      expect(LevelProgress.fromMap(map).bestAccuracy, 0.0);
    });

    test('defaults missing numeric fields to 0', () {
      final map = buildProgressMap();
      map.remove('bestScore');
      map.remove('totalQuestions');
      map.remove('correctAnswers');
      map.remove('totalAttempts');
      map.remove('hintsUsed');
      map.remove('starsEarned');
      map.remove('bestAccuracy');

      final progress = LevelProgress.fromMap(map);

      expect(progress.bestScore, 0);
      expect(progress.totalQuestions, 0);
      expect(progress.correctAnswers, 0);
      expect(progress.totalAttempts, 0);
      expect(progress.hintsUsed, 0);
      expect(progress.starsEarned, 0);
      expect(progress.bestAccuracy, 0.0);
    });

    test('coerces non-numeric values to defaults', () {
      final map = buildProgressMap();
      map['bestScore'] = 'nine';
      map['bestAccuracy'] = 'ninety';

      final progress = LevelProgress.fromMap(map);

      expect(progress.bestScore, 0);
      expect(progress.bestAccuracy, 0.0);
    });

    test('throws FormatException for an empty id', () {
      final map = buildProgressMap(id: '');
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for an empty childId', () {
      final map = buildProgressMap(childId: '');
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for an empty levelId', () {
      final map = buildProgressMap(levelId: '');
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-bool isUnlocked', () {
      final map = buildProgressMap();
      map['isUnlocked'] = 'yes';
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-bool isCompleted', () {
      final map = buildProgressMap();
      map['isCompleted'] = 1;
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-bool isMastered', () {
      final map = buildProgressMap();
      map['isMastered'] = 'true';
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string createdAt', () {
      final map = buildProgressMap();
      map['createdAt'] = 1700000000000;
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a malformed createdAt', () {
      final map = buildProgressMap();
      map['createdAt'] = 'not-a-date';
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a missing createdAt', () {
      final map = buildProgressMap();
      map.remove('createdAt');
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a missing updatedAt', () {
      final map = buildProgressMap();
      map.remove('updatedAt');
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException when a required field is missing', () {
      final map = buildProgressMap();
      map.remove('childId');
      expect(() => LevelProgress.fromMap(map), throwsA(isA<FormatException>()));
    });
  });

  // ---------------------------------------------------------------------------
  // Round-trip
  // ---------------------------------------------------------------------------

  group('LevelProgress — round-trip', () {
    test('toMap / fromMap preserves every field', () {
      final original = buildProgress();
      final restored = LevelProgress.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.childId, original.childId);
      expect(restored.levelId, original.levelId);
      expect(restored.isUnlocked, original.isUnlocked);
      expect(restored.isCompleted, original.isCompleted);
      expect(restored.isMastered, original.isMastered);
      expect(restored.bestScore, original.bestScore);
      expect(restored.totalQuestions, original.totalQuestions);
      expect(restored.correctAnswers, original.correctAnswers);
      expect(restored.totalAttempts, original.totalAttempts);
      expect(restored.hintsUsed, original.hintsUsed);
      expect(restored.bestAccuracy, original.bestAccuracy);
      expect(restored.starsEarned, original.starsEarned);
      expect(restored.completedAt!.toUtc(), original.completedAt!.toUtc());
      expect(restored.lastPlayedAt!.toUtc(), original.lastPlayedAt!.toUtc());
      expect(restored.createdAt.toUtc(), original.createdAt.toUtc());
      expect(restored.updatedAt.toUtc(), original.updatedAt.toUtc());
    });

    test('round-trip preserves explicitly null nullable dates', () {
      final original = buildProgress(
        isCompleted: false,
        isMastered: false,
        completedAt: null,
        lastPlayedAt: null,
      );
      // Preconditions: the source model really has null dates.
      expect(original.completedAt, isNull);
      expect(original.lastPlayedAt, isNull);

      final restored = LevelProgress.fromMap(original.toMap());

      expect(restored.completedAt, isNull);
      expect(restored.lastPlayedAt, isNull);
    });

    test('round-trip preserves the UTC instant of created/updated dates', () {
      final original = buildProgress(
        createdAt: DateTime.utc(2023, 6, 15, 8, 30, 0),
        updatedAt: DateTime.utc(2023, 6, 15, 9, 45, 0),
      );

      final restored = LevelProgress.fromMap(original.toMap());

      expect(restored.createdAt.toUtc(), original.createdAt.toUtc());
      expect(restored.updatedAt.toUtc(), original.updatedAt.toUtc());
    });
  });

  // ---------------------------------------------------------------------------
  // validate
  // ---------------------------------------------------------------------------

  group('LevelProgress — validate', () {
    test('returns an empty list for a valid record', () {
      expect(buildProgress().validate(), isEmpty);
    });

    test('flags an empty id', () {
      expect(buildProgress(id: '').validate(), isNotEmpty);
    });

    test('flags an empty childId', () {
      expect(buildProgress(childId: '').validate(), isNotEmpty);
    });

    test('flags an empty levelId', () {
      expect(buildProgress(levelId: '').validate(), isNotEmpty);
    });

    test('flags a negative bestScore', () {
      expect(buildProgress(bestScore: -1).validate(), isNotEmpty);
    });

    test('flags negative totalQuestions', () {
      expect(buildProgress(totalQuestions: -1).validate(), isNotEmpty);
    });

    test('flags negative correctAnswers', () {
      expect(
        buildProgress(correctAnswers: -1, bestScore: 0).validate(),
        isNotEmpty,
      );
    });

    test('flags negative totalAttempts', () {
      expect(buildProgress(totalAttempts: -1).validate(), isNotEmpty);
    });

    test('flags negative hintsUsed', () {
      expect(buildProgress(hintsUsed: -1).validate(), isNotEmpty);
    });

    test('flags negative starsEarned', () {
      expect(buildProgress(starsEarned: -1).validate(), isNotEmpty);
    });

    test('flags bestAccuracy below 0', () {
      expect(buildProgress(bestAccuracy: -0.1).validate(), isNotEmpty);
    });

    test('flags bestAccuracy above 100', () {
      expect(buildProgress(bestAccuracy: 100.1).validate(), isNotEmpty);
    });

    test('flags NaN bestAccuracy', () {
      expect(buildProgress(bestAccuracy: double.nan).validate(), isNotEmpty);
    });

    test('flags positive infinity bestAccuracy', () {
      expect(
        buildProgress(bestAccuracy: double.infinity).validate(),
        isNotEmpty,
      );
    });

    test('flags negative infinity bestAccuracy', () {
      expect(
        buildProgress(bestAccuracy: double.negativeInfinity).validate(),
        isNotEmpty,
      );
    });

    test('accepts boundary bestAccuracy values 0.0 and 100.0', () {
      expect(buildProgress(bestAccuracy: 0.0).validate(), isEmpty);
      expect(buildProgress(bestAccuracy: 100.0).validate(), isEmpty);
    });

    test('flags correctAnswers greater than totalQuestions', () {
      expect(
        buildProgress(
          totalQuestions: 5,
          correctAnswers: 6,
          bestScore: 5,
        ).validate(),
        isNotEmpty,
      );
    });

    test('flags bestScore greater than totalQuestions', () {
      expect(
        buildProgress(
          totalQuestions: 5,
          correctAnswers: 4,
          bestScore: 6,
        ).validate(),
        isNotEmpty,
      );
    });

    test('flags isCompleted == true with explicitly null completedAt', () {
      expect(
        buildProgress(
          isCompleted: true,
          completedAt: null,
          lastPlayedAt: null,
        ).validate(),
        isNotEmpty,
      );
    });

    test('flags isMastered == true while isCompleted == false', () {
      expect(
        buildProgress(
          isCompleted: false,
          isMastered: true,
          completedAt: null,
          lastPlayedAt: null,
        ).validate(),
        isNotEmpty,
      );
    });

    test('accepts isMastered == true when isCompleted == true', () {
      expect(buildProgress().validate(), isEmpty);
    });

    test('reports every problem for a fully invalid record', () {
      final errors = LevelProgress(
        id: '',
        childId: '',
        levelId: '',
        isUnlocked: false,
        isCompleted: true,
        isMastered: true,
        bestScore: -1,
        totalQuestions: -1,
        correctAnswers: -1,
        totalAttempts: -1,
        hintsUsed: -1,
        bestAccuracy: -1,
        starsEarned: -1,
        completedAt: null,
        lastPlayedAt: null,
        createdAt: fixedCreatedAt,
        updatedAt: fixedUpdatedAt,
      ).validate();

      expect(errors.length, greaterThanOrEqualTo(10));
    });
  });

  // ---------------------------------------------------------------------------
  // isValid
  // ---------------------------------------------------------------------------

  group('LevelProgress — isValid', () {
    test('returns true for a valid record', () {
      expect(buildProgress().isValid, isTrue);
    });

    test('returns false for an empty id', () {
      expect(buildProgress(id: '').isValid, isFalse);
    });

    test('returns false for NaN bestAccuracy', () {
      expect(buildProgress(bestAccuracy: double.nan).isValid, isFalse);
    });

    test('returns false for isMastered without isCompleted', () {
      expect(
        buildProgress(
          isCompleted: false,
          isMastered: true,
          completedAt: null,
          lastPlayedAt: null,
        ).isValid,
        isFalse,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // toString
  // ---------------------------------------------------------------------------

  group('LevelProgress — toString', () {
    test('includes identifying fields', () {
      final text = buildProgress().toString();
      expect(text, contains('progress_01'));
      expect(text, contains('child_01'));
      expect(text, contains('level_01'));
      expect(text, contains('isUnlocked: true'));
      expect(text, contains('isCompleted: true'));
      expect(text, contains('isMastered: true'));
      expect(text, contains('bestScore: 9'));
    });
  });
}
