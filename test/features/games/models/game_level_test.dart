// test/features/games/models/game_level_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/models/game_level.dart';
import 'package:toddl_ar/features/games/models/game_question.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  GameLevel buildLevel({
    String id = 'level_01',
    String titleEn = 'Picture Match',
    String titleUr = 'تصویر ملائیں',
    String descriptionEn = 'Match pictures with letters.',
    String descriptionUr = 'تصویروں کو حروف سے ملائیں۔',
    int levelNumber = 1,
    GameQuestionType questionType = GameQuestionType.pictureMatch,
    int totalQuestions = 10,
    int passingPercentage = 80,
    GameDifficulty difficulty = GameDifficulty.easy,
    int minAge = 3,
    int maxAge = 6,
    bool isFinalAssessment = false,
    int? requiredStars,
    String? prerequisiteLevelId,
  }) {
    return GameLevel(
      id: id,
      titleEn: titleEn,
      titleUr: titleUr,
      descriptionEn: descriptionEn,
      descriptionUr: descriptionUr,
      levelNumber: levelNumber,
      questionType: questionType,
      totalQuestions: totalQuestions,
      passingPercentage: passingPercentage,
      difficulty: difficulty,
      minAge: minAge,
      maxAge: maxAge,
      isFinalAssessment: isFinalAssessment,
      requiredStars: requiredStars,
      prerequisiteLevelId: prerequisiteLevelId,
    );
  }

  Map<String, dynamic> buildLevelMap({
    String id = 'level_01',
    String titleEn = 'Picture Match',
    String titleUr = 'تصویر ملائیں',
    String descriptionEn = 'Match pictures with letters.',
    String descriptionUr = 'تصویروں کو حروف سے ملائیں۔',
    int levelNumber = 1,
    String questionType = 'pictureMatch',
    int totalQuestions = 10,
    int passingPercentage = 80,
    String difficulty = 'easy',
    int minAge = 3,
    int maxAge = 6,
    bool isFinalAssessment = false,
    int? requiredStars,
    String? prerequisiteLevelId,
  }) {
    return <String, dynamic>{
      'id': id,
      'titleEn': titleEn,
      'titleUr': titleUr,
      'descriptionEn': descriptionEn,
      'descriptionUr': descriptionUr,
      'levelNumber': levelNumber,
      'questionType': questionType,
      'totalQuestions': totalQuestions,
      'passingPercentage': passingPercentage,
      'difficulty': difficulty,
      'minAge': minAge,
      'maxAge': maxAge,
      'isFinalAssessment': isFinalAssessment,
      'requiredStars': requiredStars,
      'prerequisiteLevelId': prerequisiteLevelId,
    };
  }

  // ---------------------------------------------------------------------------
  // GameDifficulty
  // ---------------------------------------------------------------------------

  group('GameDifficulty', () {
    test('exposes exactly easy, medium, hard', () {
      expect(GameDifficulty.values, <GameDifficulty>[
        GameDifficulty.easy,
        GameDifficulty.medium,
        GameDifficulty.hard,
      ]);
    });

    test('names are stable (Firestore storage contract)', () {
      expect(GameDifficulty.easy.name, 'easy');
      expect(GameDifficulty.medium.name, 'medium');
      expect(GameDifficulty.hard.name, 'hard');
    });
  });

  // ---------------------------------------------------------------------------
  // GameLevel — construction
  // ---------------------------------------------------------------------------

  group('GameLevel — construction', () {
    test('assigns every field from the constructor', () {
      final level = buildLevel(
        requiredStars: 5,
        prerequisiteLevelId: 'level_00',
      );

      expect(level.id, 'level_01');
      expect(level.titleEn, 'Picture Match');
      expect(level.titleUr, 'تصویر ملائیں');
      expect(level.descriptionEn, 'Match pictures with letters.');
      expect(level.descriptionUr, 'تصویروں کو حروف سے ملائیں۔');
      expect(level.levelNumber, 1);
      expect(level.questionType, GameQuestionType.pictureMatch);
      expect(level.totalQuestions, 10);
      expect(level.passingPercentage, 80);
      expect(level.difficulty, GameDifficulty.easy);
      expect(level.minAge, 3);
      expect(level.maxAge, 6);
      expect(level.isFinalAssessment, isFalse);
      expect(level.requiredStars, 5);
      expect(level.prerequisiteLevelId, 'level_00');
    });

    test('passingPercentage defaults to 80', () {
      final level = GameLevel(
        id: 'level_01',
        titleEn: 'Title',
        titleUr: 'عنوان',
        descriptionEn: 'Description.',
        descriptionUr: 'تفصیل۔',
        levelNumber: 1,
        questionType: GameQuestionType.pictureMatch,
        totalQuestions: 10,
        difficulty: GameDifficulty.easy,
        minAge: 3,
        maxAge: 6,
        isFinalAssessment: false,
      );

      expect(level.passingPercentage, 80);
    });

    test('requiredStars and prerequisiteLevelId default to null', () {
      final level = buildLevel();
      expect(level.requiredStars, isNull);
      expect(level.prerequisiteLevelId, isNull);
    });

    test('supports every GameQuestionType value', () {
      for (final type in GameQuestionType.values) {
        final level = buildLevel(questionType: type);
        expect(level.questionType, type);
      }
    });

    test('supports every GameDifficulty value', () {
      for (final difficulty in GameDifficulty.values) {
        final level = buildLevel(difficulty: difficulty);
        expect(level.difficulty, difficulty);
      }
    });

    test('supports const construction', () {
      const level = GameLevel(
        id: 'level_const',
        titleEn: 'Title',
        titleUr: 'عنوان',
        descriptionEn: 'Description.',
        descriptionUr: 'تفصیل۔',
        levelNumber: 1,
        questionType: GameQuestionType.mixedChallenge,
        totalQuestions: 5,
        difficulty: GameDifficulty.medium,
        minAge: 3,
        maxAge: 6,
        isFinalAssessment: false,
      );
      expect(level.id, 'level_const');
    });
  });

  // ---------------------------------------------------------------------------
  // GameLevel — toMap
  // ---------------------------------------------------------------------------

  group('GameLevel — toMap', () {
    test('serializes every field with the expected keys', () {
      final level = buildLevel(
        requiredStars: 5,
        prerequisiteLevelId: 'level_00',
        isFinalAssessment: true,
      );

      final map = level.toMap();

      expect(map['id'], 'level_01');
      expect(map['titleEn'], 'Picture Match');
      expect(map['titleUr'], 'تصویر ملائیں');
      expect(map['descriptionEn'], 'Match pictures with letters.');
      expect(map['descriptionUr'], 'تصویروں کو حروف سے ملائیں۔');
      expect(map['levelNumber'], 1);
      expect(map['questionType'], 'pictureMatch');
      expect(map['totalQuestions'], 10);
      expect(map['passingPercentage'], 80);
      expect(map['difficulty'], 'easy');
      expect(map['minAge'], 3);
      expect(map['maxAge'], 6);
      expect(map['isFinalAssessment'], isTrue);
      expect(map['requiredStars'], 5);
      expect(map['prerequisiteLevelId'], 'level_00');
    });

    test('serializes enum values by name', () {
      for (final type in GameQuestionType.values) {
        final map = buildLevel(questionType: type).toMap();
        expect(map['questionType'], type.name);
      }
      for (final difficulty in GameDifficulty.values) {
        final map = buildLevel(difficulty: difficulty).toMap();
        expect(map['difficulty'], difficulty.name);
      }
    });

    test('writes null optional fields', () {
      final map = buildLevel().toMap();

      expect(map.containsKey('requiredStars'), isTrue);
      expect(map['requiredStars'], isNull);
      expect(map.containsKey('prerequisiteLevelId'), isTrue);
      expect(map['prerequisiteLevelId'], isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // GameLevel — fromMap
  // ---------------------------------------------------------------------------

  group('GameLevel — fromMap', () {
    test('reconstructs a level from a full map', () {
      final map = buildLevelMap(
        requiredStars: 5,
        prerequisiteLevelId: 'level_00',
        isFinalAssessment: true,
      );

      final level = GameLevel.fromMap(map);

      expect(level.id, 'level_01');
      expect(level.titleEn, 'Picture Match');
      expect(level.titleUr, 'تصویر ملائیں');
      expect(level.descriptionEn, 'Match pictures with letters.');
      expect(level.descriptionUr, 'تصویروں کو حروف سے ملائیں۔');
      expect(level.levelNumber, 1);
      expect(level.questionType, GameQuestionType.pictureMatch);
      expect(level.totalQuestions, 10);
      expect(level.passingPercentage, 80);
      expect(level.difficulty, GameDifficulty.easy);
      expect(level.minAge, 3);
      expect(level.maxAge, 6);
      expect(level.isFinalAssessment, isTrue);
      expect(level.requiredStars, 5);
      expect(level.prerequisiteLevelId, 'level_00');
    });

    test('falls back to mixedChallenge for an unknown questionType', () {
      final map = buildLevelMap(questionType: 'someFutureType');
      expect(
        GameLevel.fromMap(map).questionType,
        GameQuestionType.mixedChallenge,
      );
    });

    test('falls back to mixedChallenge for a non-string questionType', () {
      final map = buildLevelMap();
      map['questionType'] = 42;
      expect(
        GameLevel.fromMap(map).questionType,
        GameQuestionType.mixedChallenge,
      );
    });

    test('falls back to easy for an unknown difficulty', () {
      final map = buildLevelMap(difficulty: 'impossible');
      expect(GameLevel.fromMap(map).difficulty, GameDifficulty.easy);
    });

    test('falls back to easy for a non-string difficulty', () {
      final map = buildLevelMap();
      map['difficulty'] = 99;
      expect(GameLevel.fromMap(map).difficulty, GameDifficulty.easy);
    });

    test('coerces wrong-typed optional fields to null', () {
      final map = buildLevelMap();
      map['requiredStars'] = 'five';
      map['prerequisiteLevelId'] = 42;

      final level = GameLevel.fromMap(map);

      expect(level.requiredStars, isNull);
      expect(level.prerequisiteLevelId, isNull);
    });

    test('throws FormatException for an empty id', () {
      final map = buildLevelMap(id: '');
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string id', () {
      final map = buildLevelMap();
      map['id'] = 123;
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string titleEn', () {
      final map = buildLevelMap();
      map['titleEn'] = 123;
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string titleUr', () {
      final map = buildLevelMap();
      map['titleUr'] = false;
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string descriptionEn', () {
      final map = buildLevelMap();
      map['descriptionEn'] = 42;
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string descriptionUr', () {
      final map = buildLevelMap();
      map['descriptionUr'] = <String>[];
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-int levelNumber', () {
      final map = buildLevelMap();
      map['levelNumber'] = '1';
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-int totalQuestions', () {
      final map = buildLevelMap();
      map['totalQuestions'] = 10.5;
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-int passingPercentage', () {
      final map = buildLevelMap();
      map['passingPercentage'] = null;
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-int minAge', () {
      final map = buildLevelMap();
      map['minAge'] = '3';
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-int maxAge', () {
      final map = buildLevelMap();
      map['maxAge'] = true;
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-bool isFinalAssessment', () {
      final map = buildLevelMap();
      map['isFinalAssessment'] = 'yes';
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException when a required field is missing', () {
      final map = buildLevelMap();
      map.remove('titleEn');
      expect(() => GameLevel.fromMap(map), throwsA(isA<FormatException>()));
    });
  });

  // ---------------------------------------------------------------------------
  // GameLevel — round-trip
  // ---------------------------------------------------------------------------

  group('GameLevel — round-trip', () {
    test('toMap / fromMap preserves every field', () {
      final original = buildLevel(
        difficulty: GameDifficulty.hard,
        questionType: GameQuestionType.letterHunt,
        isFinalAssessment: true,
        requiredStars: 10,
        prerequisiteLevelId: 'level_19',
      );

      final restored = GameLevel.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.titleEn, original.titleEn);
      expect(restored.titleUr, original.titleUr);
      expect(restored.descriptionEn, original.descriptionEn);
      expect(restored.descriptionUr, original.descriptionUr);
      expect(restored.levelNumber, original.levelNumber);
      expect(restored.questionType, original.questionType);
      expect(restored.totalQuestions, original.totalQuestions);
      expect(restored.passingPercentage, original.passingPercentage);
      expect(restored.difficulty, original.difficulty);
      expect(restored.minAge, original.minAge);
      expect(restored.maxAge, original.maxAge);
      expect(restored.isFinalAssessment, original.isFinalAssessment);
      expect(restored.requiredStars, original.requiredStars);
      expect(restored.prerequisiteLevelId, original.prerequisiteLevelId);
    });

    test('round-trip preserves null optional fields', () {
      final original = buildLevel();

      final restored = GameLevel.fromMap(original.toMap());

      expect(restored.requiredStars, isNull);
      expect(restored.prerequisiteLevelId, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // GameLevel — validate
  // ---------------------------------------------------------------------------

  group('GameLevel — validate', () {
    test('returns an empty list for a valid level', () {
      expect(buildLevel().validate(), isEmpty);
    });

    test('flags an empty id', () {
      expect(buildLevel(id: '').validate(), isNotEmpty);
    });

    test('flags an empty titleEn', () {
      expect(buildLevel(titleEn: '').validate(), isNotEmpty);
    });

    test('flags an empty titleUr', () {
      expect(buildLevel(titleUr: '').validate(), isNotEmpty);
    });

    test('flags a non-positive levelNumber', () {
      expect(buildLevel(levelNumber: 0).validate(), isNotEmpty);
      expect(buildLevel(levelNumber: -3).validate(), isNotEmpty);
    });

    test('flags a non-positive totalQuestions', () {
      expect(buildLevel(totalQuestions: 0).validate(), isNotEmpty);
      expect(buildLevel(totalQuestions: -1).validate(), isNotEmpty);
    });

    test('flags a passingPercentage below 1', () {
      expect(buildLevel(passingPercentage: 0).validate(), isNotEmpty);
      expect(buildLevel(passingPercentage: -10).validate(), isNotEmpty);
    });

    test('flags a passingPercentage above 100', () {
      expect(buildLevel(passingPercentage: 101).validate(), isNotEmpty);
    });

    test('accepts passingPercentage of 1 and 100', () {
      expect(buildLevel(passingPercentage: 1).validate(), isEmpty);
      expect(buildLevel(passingPercentage: 100).validate(), isEmpty);
    });

    test('flags a negative minAge', () {
      expect(buildLevel(minAge: -1).validate(), isNotEmpty);
    });

    test('flags a negative maxAge', () {
      expect(buildLevel(maxAge: -1).validate(), isNotEmpty);
    });

    test('flags minAge greater than maxAge', () {
      expect(buildLevel(minAge: 7, maxAge: 6).validate(), isNotEmpty);
    });

    test('accepts minAge equal to maxAge', () {
      expect(buildLevel(minAge: 4, maxAge: 4).validate(), isEmpty);
    });

    test('flags a negative requiredStars', () {
      expect(buildLevel(requiredStars: -1).validate(), isNotEmpty);
    });

    test('accepts requiredStars of zero', () {
      expect(buildLevel(requiredStars: 0).validate(), isEmpty);
    });

    test('flags a prerequisiteLevelId equal to the level id', () {
      expect(
        buildLevel(id: 'level_01', prerequisiteLevelId: 'level_01').validate(),
        isNotEmpty,
      );
    });

    test('accepts a prerequisiteLevelId different from the level id', () {
      expect(
        buildLevel(id: 'level_02', prerequisiteLevelId: 'level_01').validate(),
        isEmpty,
      );
    });

    test('accepts a null prerequisiteLevelId', () {
      expect(buildLevel(prerequisiteLevelId: null).validate(), isEmpty);
    });

    test('reports every problem at once for a fully invalid level', () {
      final errors = buildLevel(
        id: '',
        titleEn: '',
        titleUr: '',
        levelNumber: 0,
        totalQuestions: 0,
        passingPercentage: 0,
        minAge: -1,
        maxAge: -1,
        requiredStars: -1,
      ).validate();

      // At least one error per violated rule.
      expect(errors.length, greaterThanOrEqualTo(8));
    });
  });

  // ---------------------------------------------------------------------------
  // GameLevel — isValid
  // ---------------------------------------------------------------------------

  group('GameLevel — isValid', () {
    test('returns true for a valid level', () {
      expect(buildLevel().isValid(), isTrue);
    });

    test('returns false for an empty id', () {
      expect(buildLevel(id: '').isValid(), isFalse);
    });

    test('returns false for minAge greater than maxAge', () {
      expect(buildLevel(minAge: 7, maxAge: 6).isValid(), isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // GameLevel — toString
  // ---------------------------------------------------------------------------

  group('GameLevel — toString', () {
    test('includes the key identifying fields', () {
      final text = buildLevel().toString();
      expect(text, contains('level_01'));
      expect(text, contains('levelNumber: 1'));
      expect(text, contains('pictureMatch'));
      expect(text, contains('easy'));
      expect(text, contains('totalQuestions: 10'));
    });
  });
}
