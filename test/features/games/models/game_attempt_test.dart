// test/features/games/models/game_attempt_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/models/game_attempt.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  final DateTime fixedAttemptedAt = DateTime.utc(2024, 1, 1, 12, 30, 0);
  final String fixedAttemptedAtIso = fixedAttemptedAt.toIso8601String();

  GameAttempt buildAttempt({
    String id = 'att_001',
    String childId = 'child_01',
    String levelId = 'level_01',
    String questionId = 'q_apple_01',
    String? selectedOptionId = 'opt_apple',
    bool isCorrect = true,
    int attemptNumber = 1,
    int hintsUsed = 0,
    int? responseTimeMs = 2500,
    DateTime? attemptedAt,
  }) {
    return GameAttempt(
      id: id,
      childId: childId,
      levelId: levelId,
      questionId: questionId,
      selectedOptionId: selectedOptionId,
      isCorrect: isCorrect,
      attemptNumber: attemptNumber,
      hintsUsed: hintsUsed,
      responseTimeMs: responseTimeMs,
      attemptedAt: attemptedAt ?? fixedAttemptedAt,
    );
  }

  Map<String, dynamic> buildAttemptMap({
    String id = 'att_001',
    String childId = 'child_01',
    String levelId = 'level_01',
    String questionId = 'q_apple_01',
    String? selectedOptionId = 'opt_apple',
    bool isCorrect = true,
    int attemptNumber = 1,
    int hintsUsed = 0,
    int? responseTimeMs = 2500,
    String? attemptedAt,
  }) {
    return <String, dynamic>{
      'id': id,
      'childId': childId,
      'levelId': levelId,
      'questionId': questionId,
      'selectedOptionId': selectedOptionId,
      'isCorrect': isCorrect,
      'attemptNumber': attemptNumber,
      'hintsUsed': hintsUsed,
      'responseTimeMs': responseTimeMs,
      'attemptedAt': attemptedAt ?? fixedAttemptedAtIso,
    };
  }

  // ---------------------------------------------------------------------------
  // GameAttempt — construction
  // ---------------------------------------------------------------------------

  group('GameAttempt — construction', () {
    test('assigns every field from the constructor', () {
      final attempt = buildAttempt();

      expect(attempt.id, 'att_001');
      expect(attempt.childId, 'child_01');
      expect(attempt.levelId, 'level_01');
      expect(attempt.questionId, 'q_apple_01');
      expect(attempt.selectedOptionId, 'opt_apple');
      expect(attempt.isCorrect, isTrue);
      expect(attempt.attemptNumber, 1);
      expect(attempt.hintsUsed, 0);
      expect(attempt.responseTimeMs, 2500);
      expect(attempt.attemptedAt.toUtc(), fixedAttemptedAt.toUtc());
    });

    test('accepts a null selectedOptionId', () {
      final attempt = buildAttempt(selectedOptionId: null);
      expect(attempt.selectedOptionId, isNull);
    });

    test('accepts a null responseTimeMs', () {
      final attempt = buildAttempt(responseTimeMs: null);
      expect(attempt.responseTimeMs, isNull);
    });

    test('hintsUsed defaults to 0 when omitted', () {
      final attempt = GameAttempt(
        id: 'att_002',
        childId: 'child_01',
        levelId: 'level_01',
        questionId: 'q_apple_01',
        selectedOptionId: 'opt_apple',
        isCorrect: true,
        attemptNumber: 1,
        attemptedAt: fixedAttemptedAt,
      );
      expect(attempt.hintsUsed, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // GameAttempt — toMap
  // ---------------------------------------------------------------------------

  group('GameAttempt — toMap', () {
    test('serializes every field with the expected keys', () {
      final attempt = buildAttempt();

      final map = attempt.toMap();

      expect(map['id'], 'att_001');
      expect(map['childId'], 'child_01');
      expect(map['levelId'], 'level_01');
      expect(map['questionId'], 'q_apple_01');
      expect(map['selectedOptionId'], 'opt_apple');
      expect(map['isCorrect'], isTrue);
      expect(map['attemptNumber'], 1);
      expect(map['hintsUsed'], 0);
      expect(map['responseTimeMs'], 2500);
      expect(map['attemptedAt'], fixedAttemptedAtIso);
    });

    test('serializes attemptedAt as an ISO 8601 string', () {
      final map = buildAttempt().toMap();
      expect(map['attemptedAt'], isA<String>());
      expect(
        DateTime.parse(map['attemptedAt'] as String).toUtc(),
        fixedAttemptedAt.toUtc(),
      );
    });

    test('writes null selectedOptionId', () {
      final map = buildAttempt(selectedOptionId: null).toMap();
      expect(map.containsKey('selectedOptionId'), isTrue);
      expect(map['selectedOptionId'], isNull);
    });

    test('writes null responseTimeMs', () {
      final map = buildAttempt(responseTimeMs: null).toMap();
      expect(map.containsKey('responseTimeMs'), isTrue);
      expect(map['responseTimeMs'], isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // GameAttempt — fromMap
  // ---------------------------------------------------------------------------

  group('GameAttempt — fromMap', () {
    test('reconstructs an attempt from a full map', () {
      final map = buildAttemptMap();

      final attempt = GameAttempt.fromMap(map);

      expect(attempt.id, 'att_001');
      expect(attempt.childId, 'child_01');
      expect(attempt.levelId, 'level_01');
      expect(attempt.questionId, 'q_apple_01');
      expect(attempt.selectedOptionId, 'opt_apple');
      expect(attempt.isCorrect, isTrue);
      expect(attempt.attemptNumber, 1);
      expect(attempt.hintsUsed, 0);
      expect(attempt.responseTimeMs, 2500);
      expect(attempt.attemptedAt.toUtc(), fixedAttemptedAt.toUtc());
    });

    test('accepts a null selectedOptionId', () {
      final map = buildAttemptMap(selectedOptionId: null);
      expect(GameAttempt.fromMap(map).selectedOptionId, isNull);
    });

    test('accepts a null responseTimeMs', () {
      final map = buildAttemptMap(responseTimeMs: null);
      expect(GameAttempt.fromMap(map).responseTimeMs, isNull);
    });

    test('accepts a missing hintsUsed and defaults to 0', () {
      final map = buildAttemptMap();
      map.remove('hintsUsed');
      expect(GameAttempt.fromMap(map).hintsUsed, 0);
    });

    test('accepts a double-valued attemptNumber that is integral', () {
      final map = buildAttemptMap();
      map['attemptNumber'] = 1.0;
      expect(GameAttempt.fromMap(map).attemptNumber, 1);
    });

    test('accepts a double-valued hintsUsed that is integral', () {
      final map = buildAttemptMap();
      map['hintsUsed'] = 2.0;
      expect(GameAttempt.fromMap(map).hintsUsed, 2);
    });

    test('accepts a double-valued responseTimeMs that is integral', () {
      final map = buildAttemptMap();
      map['responseTimeMs'] = 3000.0;
      expect(GameAttempt.fromMap(map).responseTimeMs, 3000);
    });

    test('coerces a non-string selectedOptionId to null', () {
      final map = buildAttemptMap();
      map['selectedOptionId'] = 42;
      expect(GameAttempt.fromMap(map).selectedOptionId, isNull);
    });

    test('coerces a non-numeric responseTimeMs to null', () {
      final map = buildAttemptMap();
      map['responseTimeMs'] = 'fast';
      expect(GameAttempt.fromMap(map).responseTimeMs, isNull);
    });

    test('coerces a non-numeric hintsUsed to 0', () {
      final map = buildAttemptMap();
      map['hintsUsed'] = 'many';
      expect(GameAttempt.fromMap(map).hintsUsed, 0);
    });

    test('throws FormatException for an empty id', () {
      final map = buildAttemptMap(id: '');
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for an empty childId', () {
      final map = buildAttemptMap(childId: '');
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for an empty levelId', () {
      final map = buildAttemptMap(levelId: '');
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for an empty questionId', () {
      final map = buildAttemptMap(questionId: '');
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string id', () {
      final map = buildAttemptMap();
      map['id'] = 123;
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-bool isCorrect', () {
      final map = buildAttemptMap();
      map['isCorrect'] = 'true';
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-numeric attemptNumber', () {
      final map = buildAttemptMap();
      map['attemptNumber'] = '1';
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-integral attemptNumber', () {
      final map = buildAttemptMap();
      map['attemptNumber'] = 1.5;
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a missing attemptedAt', () {
      final map = buildAttemptMap();
      map.remove('attemptedAt');
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string attemptedAt', () {
      final map = buildAttemptMap();
      map['attemptedAt'] = 1700000000000;
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a malformed attemptedAt', () {
      final map = buildAttemptMap();
      map['attemptedAt'] = 'not-a-date';
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException when a required field is missing', () {
      final map = buildAttemptMap();
      map.remove('childId');
      expect(() => GameAttempt.fromMap(map), throwsA(isA<FormatException>()));
    });
  });

  // ---------------------------------------------------------------------------
  // GameAttempt — round-trip
  // ---------------------------------------------------------------------------

  group('GameAttempt — round-trip', () {
    test('toMap / fromMap preserves every field', () {
      final original = buildAttempt(
        isCorrect: false,
        attemptNumber: 2,
        hintsUsed: 1,
        responseTimeMs: 4200,
      );

      final restored = GameAttempt.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.childId, original.childId);
      expect(restored.levelId, original.levelId);
      expect(restored.questionId, original.questionId);
      expect(restored.selectedOptionId, original.selectedOptionId);
      expect(restored.isCorrect, original.isCorrect);
      expect(restored.attemptNumber, original.attemptNumber);
      expect(restored.hintsUsed, original.hintsUsed);
      expect(restored.responseTimeMs, original.responseTimeMs);
      expect(restored.attemptedAt.toUtc(), original.attemptedAt.toUtc());
    });

    test('round-trip preserves null optional fields', () {
      final original = buildAttempt(
        selectedOptionId: null,
        responseTimeMs: null,
      );

      final restored = GameAttempt.fromMap(original.toMap());

      expect(restored.selectedOptionId, isNull);
      expect(restored.responseTimeMs, isNull);
    });

    test('round-trip preserves the same instant for local attemptedAt', () {
      final local = DateTime(2024, 6, 1, 9, 15, 30);
      final original = buildAttempt(attemptedAt: local);
      final restored = GameAttempt.fromMap(original.toMap());
      expect(restored.attemptedAt.toUtc(), local.toUtc());
    });
  });

  // ---------------------------------------------------------------------------
  // GameAttempt — validate
  // ---------------------------------------------------------------------------

  group('GameAttempt — validate', () {
    test('returns an empty list for a valid attempt', () {
      expect(buildAttempt().validate(), isEmpty);
    });

    test('flags an empty id', () {
      expect(buildAttempt(id: '').validate(), isNotEmpty);
    });

    test('flags an empty childId', () {
      expect(buildAttempt(childId: '').validate(), isNotEmpty);
    });

    test('flags an empty levelId', () {
      expect(buildAttempt(levelId: '').validate(), isNotEmpty);
    });

    test('flags an empty questionId', () {
      expect(buildAttempt(questionId: '').validate(), isNotEmpty);
    });

    test('flags an empty selectedOptionId when provided', () {
      expect(buildAttempt(selectedOptionId: '').validate(), isNotEmpty);
    });

    test('accepts a null selectedOptionId', () {
      expect(buildAttempt(selectedOptionId: null).validate(), isEmpty);
    });

    test('flags a non-positive attemptNumber', () {
      expect(buildAttempt(attemptNumber: 0).validate(), isNotEmpty);
      expect(buildAttempt(attemptNumber: -1).validate(), isNotEmpty);
    });

    test('flags a negative hintsUsed', () {
      expect(buildAttempt(hintsUsed: -1).validate(), isNotEmpty);
    });

    test('accepts zero hintsUsed', () {
      expect(buildAttempt(hintsUsed: 0).validate(), isEmpty);
    });

    test('flags a negative responseTimeMs when provided', () {
      expect(buildAttempt(responseTimeMs: -100).validate(), isNotEmpty);
    });

    test('accepts a null responseTimeMs', () {
      expect(buildAttempt(responseTimeMs: null).validate(), isEmpty);
    });

    test('accepts zero responseTimeMs', () {
      expect(buildAttempt(responseTimeMs: 0).validate(), isEmpty);
    });

    test('reports every problem for a fully invalid attempt', () {
      final errors = GameAttempt(
        id: '',
        childId: '',
        levelId: '',
        questionId: '',
        selectedOptionId: '',
        isCorrect: false,
        attemptNumber: 0,
        hintsUsed: -1,
        responseTimeMs: -5,
        attemptedAt: fixedAttemptedAt,
      ).validate();

      expect(errors.length, greaterThanOrEqualTo(8));
    });
  });

  // ---------------------------------------------------------------------------
  // GameAttempt — isValid
  // ---------------------------------------------------------------------------

  group('GameAttempt — isValid', () {
    test('returns true for a valid attempt', () {
      expect(buildAttempt().isValid, isTrue);
    });

    test('returns false for an invalid attempt', () {
      expect(buildAttempt(id: '').isValid, isFalse);
    });

    test('returns false for a negative responseTimeMs', () {
      expect(buildAttempt(responseTimeMs: -1).isValid, isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // GameAttempt — toString
  // ---------------------------------------------------------------------------

  group('GameAttempt — toString', () {
    test('includes the key identifying fields', () {
      final text = buildAttempt().toString();
      expect(text, contains('att_001'));
      expect(text, contains('child_01'));
      expect(text, contains('level_01'));
      expect(text, contains('q_apple_01'));
      expect(text, contains('true'));
      expect(text, contains('attemptNumber: 1'));
    });
  });
}
