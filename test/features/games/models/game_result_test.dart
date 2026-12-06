import 'package:flutter_test/flutter_test.dart';
import 'package:toddl_ar/features/games/models/game_result.dart';

const Object _unsetCompletedAt = Object();

void main() {
  final DateTime testStartedAt = DateTime.utc(2026, 1, 1, 10);
  final DateTime testCompletedAt = DateTime.utc(2026, 1, 1, 10, 5);

  GameResult buildGameResult({
    String id = 'result-1',
    String childId = 'child-1',
    String levelId = 'level-1',
    int totalQuestions = 10,
    int correctAnswers = 8,
    int wrongAnswers = 2,
    int score = 8,
    double accuracy = 80.0,
    int totalAttempts = 10,
    int hintsUsed = 1,
    int starsEarned = 3,
    bool isCompleted = true,
    bool isPassed = true,
    DateTime? startedAt,
    DateTime? completedAt,
    bool useCompletedAt = true,
  }) {
    return GameResult(
      id: id,
      childId: childId,
      levelId: levelId,
      totalQuestions: totalQuestions,
      correctAnswers: correctAnswers,
      wrongAnswers: wrongAnswers,
      score: score,
      accuracy: accuracy,
      totalAttempts: totalAttempts,
      hintsUsed: hintsUsed,
      starsEarned: starsEarned,
      isCompleted: isCompleted,
      isPassed: isPassed,
      startedAt: startedAt ?? testStartedAt,
      completedAt: useCompletedAt ? (completedAt ?? testCompletedAt) : null,
    );
  }

  Map<String, dynamic> buildValidMap({
    dynamic id = 'result-1',
    dynamic childId = 'child-1',
    dynamic levelId = 'level-1',
    dynamic totalQuestions = 10,
    dynamic correctAnswers = 8,
    dynamic wrongAnswers = 2,
    dynamic score = 8,
    dynamic accuracy = 80.0,
    dynamic totalAttempts = 10,
    dynamic hintsUsed = 1,
    dynamic starsEarned = 3,
    dynamic isCompleted = true,
    dynamic isPassed = true,
    dynamic startedAt,
    Object? completedAt = _unsetCompletedAt,
    bool includeCompletedAt = true,
  }) {
    final map = <String, dynamic>{
      'id': id,
      'childId': childId,
      'levelId': levelId,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'wrongAnswers': wrongAnswers,
      'score': score,
      'accuracy': accuracy,
      'totalAttempts': totalAttempts,
      'hintsUsed': hintsUsed,
      'starsEarned': starsEarned,
      'isCompleted': isCompleted,
      'isPassed': isPassed,
      'startedAt': startedAt ?? testStartedAt.toIso8601String(),
    };
    if (includeCompletedAt) {
      if (identical(completedAt, _unsetCompletedAt)) {
        map['completedAt'] = testCompletedAt.toIso8601String();
      } else {
        map['completedAt'] = completedAt;
      }
    }
    return map;
  }

  int readIntField(GameResult result, String field) {
    switch (field) {
      case 'totalQuestions':
        return result.totalQuestions;
      case 'correctAnswers':
        return result.correctAnswers;
      case 'wrongAnswers':
        return result.wrongAnswers;
      case 'score':
        return result.score;
      case 'totalAttempts':
        return result.totalAttempts;
      case 'hintsUsed':
        return result.hintsUsed;
      case 'starsEarned':
        return result.starsEarned;
      default:
        throw ArgumentError('Unknown int field: $field');
    }
  }

  group('Constructor', () {
    test('creates a GameResult with valid values', () {
      final result = buildGameResult();
      expect(result, isNotNull);
    });

    test('assigns all fields correctly', () {
      final result = buildGameResult(
        id: 'r-1',
        childId: 'c-1',
        levelId: 'l-1',
        totalQuestions: 12,
        correctAnswers: 9,
        wrongAnswers: 3,
        score: 9,
        accuracy: 75.0,
        totalAttempts: 14,
        hintsUsed: 2,
        starsEarned: 4,
        isCompleted: true,
        isPassed: true,
        startedAt: testStartedAt,
        completedAt: testCompletedAt,
      );
      expect(result.id, 'r-1');
      expect(result.childId, 'c-1');
      expect(result.levelId, 'l-1');
      expect(result.totalQuestions, 12);
      expect(result.correctAnswers, 9);
      expect(result.wrongAnswers, 3);
      expect(result.score, 9);
      expect(result.accuracy, 75.0);
      expect(result.totalAttempts, 14);
      expect(result.hintsUsed, 2);
      expect(result.starsEarned, 4);
      expect(result.isCompleted, isTrue);
      expect(result.isPassed, isTrue);
      expect(result.startedAt, testStartedAt);
      expect(result.completedAt, testCompletedAt);
    });

    test('optional completedAt defaults to null', () {
      final result = buildGameResult(
        isCompleted: false,
        isPassed: false,
        useCompletedAt: false,
      );
      expect(result.completedAt, isNull);
    });

    test('explicit completedAt is stored correctly', () {
      final result = buildGameResult(completedAt: testCompletedAt);
      expect(result.completedAt, testCompletedAt);
    });

    test('supports a valid in-progress result', () {
      final result = buildGameResult(
        isCompleted: false,
        isPassed: false,
        useCompletedAt: false,
      );
      expect(result.isCompleted, isFalse);
      expect(result.isPassed, isFalse);
      expect(result.completedAt, isNull);
      expect(result.validate(), isEmpty);
    });
  });

  group('toMap()', () {
    test('contains all expected keys', () {
      final result = buildGameResult();
      final map = result.toMap();
      expect(
        map.keys,
        containsAll([
          'id',
          'childId',
          'levelId',
          'totalQuestions',
          'correctAnswers',
          'wrongAnswers',
          'score',
          'accuracy',
          'totalAttempts',
          'hintsUsed',
          'starsEarned',
          'isCompleted',
          'isPassed',
          'startedAt',
          'completedAt',
        ]),
      );
    });

    test('serializes all values correctly', () {
      final result = buildGameResult(
        id: 'r-2',
        childId: 'c-2',
        levelId: 'l-2',
        totalQuestions: 10,
        correctAnswers: 7,
        wrongAnswers: 3,
        score: 7,
        accuracy: 70.0,
        totalAttempts: 11,
        hintsUsed: 1,
        starsEarned: 2,
        isCompleted: true,
        isPassed: true,
      );
      final map = result.toMap();
      expect(map['id'], 'r-2');
      expect(map['childId'], 'c-2');
      expect(map['levelId'], 'l-2');
      expect(map['totalQuestions'], 10);
      expect(map['correctAnswers'], 7);
      expect(map['wrongAnswers'], 3);
      expect(map['score'], 7);
      expect(map['accuracy'], 70.0);
      expect(map['totalAttempts'], 11);
      expect(map['hintsUsed'], 1);
      expect(map['starsEarned'], 2);
      expect(map['isCompleted'], isTrue);
      expect(map['isPassed'], isTrue);
    });

    test('serializes DateTime values as ISO 8601 strings', () {
      final result = buildGameResult();
      final map = result.toMap();
      expect(map['startedAt'], testStartedAt.toIso8601String());
      expect(map['completedAt'], testCompletedAt.toIso8601String());
    });

    test('null completedAt remains null', () {
      final result = buildGameResult(
        isCompleted: false,
        isPassed: false,
        useCompletedAt: false,
      );
      final map = result.toMap();
      expect(map['completedAt'], isNull);
    });

    test('non-null completedAt is serialized correctly', () {
      final result = buildGameResult(completedAt: testCompletedAt);
      final map = result.toMap();
      expect(map['completedAt'], testCompletedAt.toIso8601String());
    });

    test('no model field is missing from the resulting map', () {
      final result = buildGameResult();
      final map = result.toMap();
      expect(map.length, 15);
    });
  });

  group('fromMap()', () {
    test('successfully creates a model from a valid map', () {
      final result = GameResult.fromMap(buildValidMap());
      expect(result, isNotNull);
    });

    test('correctly restores every field', () {
      final map = buildValidMap(
        id: 'r-3',
        childId: 'c-3',
        levelId: 'l-3',
        totalQuestions: 10,
        correctAnswers: 6,
        wrongAnswers: 4,
        score: 6,
        accuracy: 60.0,
        totalAttempts: 12,
        hintsUsed: 3,
        starsEarned: 1,
        isCompleted: true,
        isPassed: false,
        startedAt: testStartedAt.toIso8601String(),
        completedAt: testCompletedAt.toIso8601String(),
      );
      final result = GameResult.fromMap(map);
      expect(result.id, 'r-3');
      expect(result.childId, 'c-3');
      expect(result.levelId, 'l-3');
      expect(result.totalQuestions, 10);
      expect(result.correctAnswers, 6);
      expect(result.wrongAnswers, 4);
      expect(result.score, 6);
      expect(result.accuracy, 60.0);
      expect(result.totalAttempts, 12);
      expect(result.hintsUsed, 3);
      expect(result.starsEarned, 1);
      expect(result.isCompleted, isTrue);
      expect(result.isPassed, isFalse);
      expect(result.startedAt, testStartedAt);
      expect(result.completedAt, testCompletedAt);
    });

    test('correctly parses integer values', () {
      final result = GameResult.fromMap(buildValidMap(totalQuestions: 10));
      expect(result.totalQuestions, 10);
    });

    test('accepts integral double values for integer fields', () {
      final result = GameResult.fromMap(buildValidMap(totalQuestions: 5.0));
      expect(result.totalQuestions, 5);
    });

    test('correctly parses accuracy', () {
      final result = GameResult.fromMap(buildValidMap(accuracy: 85.5));
      expect(result.accuracy, 85.5);
    });

    test('correctly parses startedAt', () {
      final result = GameResult.fromMap(
        buildValidMap(startedAt: testStartedAt.toIso8601String()),
      );
      expect(result.startedAt, testStartedAt);
    });

    test('correctly parses completedAt', () {
      final result = GameResult.fromMap(
        buildValidMap(completedAt: testCompletedAt.toIso8601String()),
      );
      expect(result.completedAt, testCompletedAt);
    });

    test('accepts null completedAt', () {
      final result = GameResult.fromMap(buildValidMap(completedAt: null));
      expect(result.completedAt, isNull);
    });

    test('accepts missing completedAt', () {
      final result = GameResult.fromMap(
        buildValidMap(includeCompletedAt: false),
      );
      expect(result.completedAt, isNull);
    });

    test('returns null for malformed optional completedAt', () {
      final result = GameResult.fromMap(
        buildValidMap(completedAt: 'not-a-date'),
      );
      expect(result.completedAt, isNull);
    });
  });

  group('fromMap() Invalid IDs', () {
    final idFields = ['id', 'childId', 'levelId'];

    for (final field in idFields) {
      group(field, () {
        test('missing value throws FormatException', () {
          final map = buildValidMap();
          map.remove(field);
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });

        test('null value throws FormatException', () {
          expect(
            () => GameResult.fromMap(
              buildValidMap().map((key, value) {
                return MapEntry(key, key == field ? null : value);
              }),
            ),
            throwsFormatException,
          );
        });

        test('empty string throws FormatException', () {
          expect(
            () => GameResult.fromMap(
              buildValidMap().map((key, value) {
                return MapEntry(key, key == field ? '' : value);
              }),
            ),
            throwsFormatException,
          );
        });

        test('wrong data type throws FormatException', () {
          expect(
            () => GameResult.fromMap(
              buildValidMap().map((key, value) {
                return MapEntry(key, key == field ? 123 : value);
              }),
            ),
            throwsFormatException,
          );
        });
      });
    }
  });

  group('fromMap() Invalid Boolean Values', () {
    final boolFields = ['isCompleted', 'isPassed'];

    for (final field in boolFields) {
      group(field, () {
        test('missing value throws FormatException', () {
          final map = buildValidMap();
          map.remove(field);
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });

        test('null value throws FormatException', () {
          expect(
            () => GameResult.fromMap(
              buildValidMap().map((key, value) {
                return MapEntry(key, key == field ? null : value);
              }),
            ),
            throwsFormatException,
          );
        });

        test('wrong data type throws FormatException', () {
          expect(
            () => GameResult.fromMap(
              buildValidMap().map((key, value) {
                return MapEntry(key, key == field ? 'true' : value);
              }),
            ),
            throwsFormatException,
          );
        });
      });
    }
  });

  group('fromMap() Integer Parsing', () {
    final intFields = [
      'totalQuestions',
      'correctAnswers',
      'wrongAnswers',
      'score',
      'totalAttempts',
      'hintsUsed',
      'starsEarned',
    ];

    for (final field in intFields) {
      group(field, () {
        test('valid integer is parsed', () {
          final map = buildValidMap();
          map[field] = 3;
          final parsed = GameResult.fromMap(map);
          expect(readIntField(parsed, field), 3);
        });

        test('valid integral double is parsed', () {
          final map = buildValidMap();
          map[field] = 4.0;
          final parsed = GameResult.fromMap(map);
          expect(readIntField(parsed, field), 4);
        });

        test('non-integral double throws FormatException', () {
          final map = buildValidMap();
          map[field] = 3.5;
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });

        test('string instead of number throws FormatException', () {
          final map = buildValidMap();
          map[field] = '5';
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });

        test('null throws FormatException', () {
          final map = buildValidMap();
          map[field] = null;
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });

        test('NaN throws FormatException', () {
          final map = buildValidMap();
          map[field] = double.nan;
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });

        test('positive infinity throws FormatException', () {
          final map = buildValidMap();
          map[field] = double.infinity;
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });

        test('negative infinity throws FormatException', () {
          final map = buildValidMap();
          map[field] = double.negativeInfinity;
          expect(() => GameResult.fromMap(map), throwsFormatException);
        });
      });
    }
  });

  group('fromMap() Accuracy Parsing', () {
    test('accuracy 0.0 is parsed', () {
      final result = GameResult.fromMap(buildValidMap(accuracy: 0.0));
      expect(result.accuracy, 0.0);
    });

    test('accuracy 50.5 is parsed', () {
      final result = GameResult.fromMap(buildValidMap(accuracy: 50.5));
      expect(result.accuracy, 50.5);
    });

    test('accuracy 100.0 is parsed', () {
      final result = GameResult.fromMap(buildValidMap(accuracy: 100.0));
      expect(result.accuracy, 100.0);
    });

    test('integer accuracy such as 85 is parsed', () {
      final result = GameResult.fromMap(buildValidMap(accuracy: 85));
      expect(result.accuracy, 85.0);
    });

    test('negative accuracy is parsed (validity via validate())', () {
      final result = GameResult.fromMap(buildValidMap(accuracy: -5.0));
      expect(result.accuracy, -5.0);
    });

    test('accuracy above 100 is parsed (validity via validate())', () {
      final result = GameResult.fromMap(buildValidMap(accuracy: 105.0));
      expect(result.accuracy, 105.0);
    });

    test('string instead of number throws FormatException', () {
      expect(
        () => GameResult.fromMap(buildValidMap(accuracy: '80')),
        throwsFormatException,
      );
    });

    test('null throws FormatException', () {
      expect(
        () => GameResult.fromMap(buildValidMap(accuracy: null)),
        throwsFormatException,
      );
    });

    test('NaN throws FormatException', () {
      expect(
        () => GameResult.fromMap(buildValidMap(accuracy: double.nan)),
        throwsFormatException,
      );
    });

    test('positive infinity throws FormatException', () {
      expect(
        () => GameResult.fromMap(buildValidMap(accuracy: double.infinity)),
        throwsFormatException,
      );
    });

    test('negative infinity throws FormatException', () {
      expect(
        () => GameResult.fromMap(
          buildValidMap(accuracy: double.negativeInfinity),
        ),
        throwsFormatException,
      );
    });
  });

  group('fromMap() Date Parsing', () {
    test('valid startedAt is parsed', () {
      final result = GameResult.fromMap(
        buildValidMap(startedAt: testStartedAt.toIso8601String()),
      );
      expect(result.startedAt, testStartedAt);
    });

    test('missing startedAt throws FormatException', () {
      final map = buildValidMap();
      map.remove('startedAt');
      expect(() => GameResult.fromMap(map), throwsFormatException);
    });

    test('null startedAt throws FormatException', () {
      expect(
        () => GameResult.fromMap(
          buildValidMap(startedAt: null).map((key, value) {
            return MapEntry(key, key == 'startedAt' ? null : value);
          }),
        ),
        throwsFormatException,
      );
    });

    test('invalid date string throws FormatException', () {
      expect(
        () => GameResult.fromMap(buildValidMap(startedAt: 'not-a-date')),
        throwsFormatException,
      );
    });

    test('wrong data type throws FormatException', () {
      expect(
        () => GameResult.fromMap(buildValidMap(startedAt: 12345)),
        throwsFormatException,
      );
    });

    test('null completedAt is accepted', () {
      final result = GameResult.fromMap(buildValidMap(completedAt: null));
      expect(result.completedAt, isNull);
    });

    test('invalid optional completedAt becomes null', () {
      final result = GameResult.fromMap(buildValidMap(completedAt: 'bad-date'));
      expect(result.completedAt, isNull);
    });
  });

  group('Round-trip Serialization', () {
    test('all fields remain equal after toMap() then fromMap()', () {
      final original = buildGameResult(
        id: 'r-rt',
        childId: 'c-rt',
        levelId: 'l-rt',
        totalQuestions: 10,
        correctAnswers: 8,
        wrongAnswers: 2,
        score: 8,
        accuracy: 80.0,
        totalAttempts: 12,
        hintsUsed: 2,
        starsEarned: 3,
        isCompleted: true,
        isPassed: true,
        startedAt: testStartedAt,
        completedAt: testCompletedAt,
      );
      final restored = GameResult.fromMap(original.toMap());
      expect(restored.id, original.id);
      expect(restored.childId, original.childId);
      expect(restored.levelId, original.levelId);
      expect(restored.totalQuestions, original.totalQuestions);
      expect(restored.correctAnswers, original.correctAnswers);
      expect(restored.wrongAnswers, original.wrongAnswers);
      expect(restored.score, original.score);
      expect(restored.accuracy, original.accuracy);
      expect(restored.totalAttempts, original.totalAttempts);
      expect(restored.hintsUsed, original.hintsUsed);
      expect(restored.starsEarned, original.starsEarned);
      expect(restored.isCompleted, original.isCompleted);
      expect(restored.isPassed, original.isPassed);
    });

    test('date values preserve their original instants', () {
      final original = buildGameResult(
        startedAt: testStartedAt,
        completedAt: testCompletedAt,
      );
      final restored = GameResult.fromMap(original.toMap());
      expect(restored.startedAt.isAtSameMomentAs(original.startedAt), isTrue);
      expect(
        restored.completedAt!.isAtSameMomentAs(original.completedAt!),
        isTrue,
      );
    });

    test('nullable completedAt remains null after round-trip', () {
      final original = buildGameResult(
        isCompleted: false,
        isPassed: false,
        useCompletedAt: false,
      );
      final restored = GameResult.fromMap(original.toMap());
      expect(restored.completedAt, isNull);
    });
  });

  group('validate() — Valid Results', () {
    test('fully valid completed result returns empty error list', () {
      final result = buildGameResult();
      expect(result.validate(), isEmpty);
    });

    test('valid in-progress result returns empty error list', () {
      final result = buildGameResult(
        isCompleted: false,
        isPassed: false,
        useCompletedAt: false,
      );
      expect(result.validate(), isEmpty);
    });

    test('accuracy 0.0 is accepted', () {
      final result = buildGameResult(accuracy: 0.0);
      expect(result.validate(), isEmpty);
    });

    test('accuracy 100.0 is accepted', () {
      final result = buildGameResult(accuracy: 100.0);
      expect(result.validate(), isEmpty);
    });

    test('zero-valued counters are accepted', () {
      final result = buildGameResult(
        totalQuestions: 0,
        correctAnswers: 0,
        wrongAnswers: 0,
        score: 0,
        accuracy: 0.0,
        totalAttempts: 0,
        hintsUsed: 0,
        starsEarned: 0,
        isCompleted: false,
        isPassed: false,
        useCompletedAt: false,
      );
      expect(result.validate(), isEmpty);
    });

    test('score equal to totalQuestions is accepted', () {
      final result = buildGameResult(score: 10, totalQuestions: 10);
      expect(result.validate(), isEmpty);
    });
  });

  group('validate() — Invalid IDs', () {
    test('empty id returns error', () {
      final result = buildGameResult(id: '');
      final errors = result.validate();
      expect(errors, isNotEmpty);
    });

    test('empty childId returns error', () {
      final result = buildGameResult(childId: '');
      final errors = result.validate();
      expect(errors, isNotEmpty);
    });

    test('empty levelId returns error', () {
      final result = buildGameResult(levelId: '');
      final errors = result.validate();
      expect(errors, isNotEmpty);
    });
  });

  group('validate() — Negative Values', () {
    test('negative totalQuestions returns error', () {
      final result = buildGameResult(totalQuestions: -1);
      expect(result.validate(), isNotEmpty);
    });

    test('negative correctAnswers returns error', () {
      final result = buildGameResult(correctAnswers: -1);
      expect(result.validate(), isNotEmpty);
    });

    test('negative wrongAnswers returns error', () {
      final result = buildGameResult(wrongAnswers: -1);
      expect(result.validate(), isNotEmpty);
    });

    test('negative score returns error', () {
      final result = buildGameResult(score: -1);
      expect(result.validate(), isNotEmpty);
    });

    test('negative totalAttempts returns error', () {
      final result = buildGameResult(totalAttempts: -1);
      expect(result.validate(), isNotEmpty);
    });

    test('negative hintsUsed returns error', () {
      final result = buildGameResult(hintsUsed: -1);
      expect(result.validate(), isNotEmpty);
    });

    test('negative starsEarned returns error', () {
      final result = buildGameResult(starsEarned: -1);
      expect(result.validate(), isNotEmpty);
    });
  });

  group('validate() — Score Boundaries', () {
    test('score equal to totalQuestions is valid', () {
      final result = buildGameResult(score: 10, totalQuestions: 10);
      expect(result.validate(), isEmpty);
    });

    test('score less than totalQuestions is valid', () {
      final result = buildGameResult(score: 5, totalQuestions: 10);
      expect(result.validate(), isEmpty);
    });

    test('score greater than totalQuestions is invalid', () {
      final result = buildGameResult(score: 11, totalQuestions: 10);
      expect(result.validate(), isNotEmpty);
    });

    test('negative score is invalid', () {
      final result = buildGameResult(score: -1);
      expect(result.validate(), isNotEmpty);
    });
  });

  group('validate() — Accuracy Boundaries', () {
    test('0.0 is valid', () {
      final result = buildGameResult(accuracy: 0.0);
      expect(result.validate(), isEmpty);
    });

    test('100.0 is valid', () {
      final result = buildGameResult(accuracy: 100.0);
      expect(result.validate(), isEmpty);
    });

    test('negative accuracy is invalid', () {
      final result = buildGameResult(accuracy: -0.1);
      expect(result.validate(), isNotEmpty);
    });

    test('accuracy greater than 100 is invalid', () {
      final result = buildGameResult(accuracy: 100.1);
      expect(result.validate(), isNotEmpty);
    });

    test('double.nan is invalid', () {
      final result = buildGameResult(accuracy: double.nan);
      expect(result.validate(), isNotEmpty);
    });

    test('double.infinity is invalid', () {
      final result = buildGameResult(accuracy: double.infinity);
      expect(result.validate(), isNotEmpty);
    });

    test('double.negativeInfinity is invalid', () {
      final result = buildGameResult(accuracy: double.negativeInfinity);
      expect(result.validate(), isNotEmpty);
    });
  });

  group('validate() — Answer Counts', () {
    test('correct answers greater than total questions is invalid', () {
      final result = buildGameResult(correctAnswers: 11, totalQuestions: 10);
      expect(result.validate(), isNotEmpty);
    });

    test('wrong answers greater than total questions is invalid', () {
      final result = buildGameResult(wrongAnswers: 11, totalQuestions: 10);
      expect(result.validate(), isNotEmpty);
    });

    test('correct + wrong answers greater than total questions is invalid', () {
      final result = buildGameResult(
        correctAnswers: 6,
        wrongAnswers: 6,
        totalQuestions: 10,
      );
      expect(result.validate(), isNotEmpty);
    });

    test('correct + wrong answers equal to total questions is valid', () {
      final result = buildGameResult(
        correctAnswers: 5,
        wrongAnswers: 5,
        totalQuestions: 10,
      );
      expect(result.validate(), isEmpty);
    });

    test('correct + wrong answers less than total questions is valid', () {
      final result = buildGameResult(
        correctAnswers: 3,
        wrongAnswers: 3,
        totalQuestions: 10,
      );
      expect(result.validate(), isEmpty);
    });
  });

  group('validate() — Completion Rules', () {
    test('completed result with non-null completedAt is valid', () {
      final result = buildGameResult(
        isCompleted: true,
        completedAt: testCompletedAt,
      );
      expect(result.validate(), isEmpty);
    });

    test('completed result with null completedAt is invalid', () {
      final result = buildGameResult(
        isCompleted: true,
        isPassed: false,
        useCompletedAt: false,
      );
      expect(result.validate(), isNotEmpty);
    });

    test('in-progress result with null completedAt is valid', () {
      final result = buildGameResult(
        isCompleted: false,
        isPassed: false,
        useCompletedAt: false,
      );
      expect(result.validate(), isEmpty);
    });

    test('passed result that is not completed is invalid', () {
      final result = buildGameResult(
        isCompleted: false,
        isPassed: true,
        useCompletedAt: false,
      );
      expect(result.validate(), isNotEmpty);
    });

    test(
      'passed and completed result is valid when all other fields are valid',
      () {
        final result = buildGameResult(
          isCompleted: true,
          isPassed: true,
          completedAt: testCompletedAt,
        );
        expect(result.validate(), isEmpty);
      },
    );
  });

  group('isValid', () {
    test('returns true for a valid result', () {
      final result = buildGameResult();
      expect(result.isValid, isTrue);
    });

    test('returns false for an invalid result', () {
      final result = buildGameResult(id: '');
      expect(result.isValid, isFalse);
    });

    test('matches the result of validate().isEmpty', () {
      final valid = buildGameResult();
      final invalid = buildGameResult(score: 11);
      expect(valid.isValid, valid.validate().isEmpty);
      expect(invalid.isValid, invalid.validate().isEmpty);
    });
  });

  group('toString()', () {
    test('returns a non-empty string', () {
      final result = buildGameResult();
      expect(result.toString(), isNotEmpty);
    });

    test('includes id, childId, levelId, score, accuracy, isCompleted and isPassed', () {
      final result = buildGameResult(
        id: 'r-str',
        childId: 'c-str',
        levelId: 'l-str',
        score: 7,
        accuracy: 70.0,
        isCompleted: true,
        isPassed: true,
      );
      final text = result.toString();
      expect(text, contains('r-str'));
      expect(text, contains('c-str'));
      expect(text, contains('l-str'));
      expect(text, contains('7'));
      expect(text, contains('70'));
      expect(text, contains('isCompleted: true'));
      expect(text, contains('isPassed: true'));
    });

    test('does not throw an exception', () {
      final result = buildGameResult();
      expect(() => result.toString(), returnsNormally);
    });
  });
}
