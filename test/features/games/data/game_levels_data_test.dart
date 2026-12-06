// test/features/games/data/game_levels_data_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/data/game_levels_data.dart';
import 'package:toddl_ar/features/games/models/game_level.dart';
import 'package:toddl_ar/features/games/models/game_question.dart';

void main() {
  // ---------------------------------------------------------------------------
  // A. Level count
  // ---------------------------------------------------------------------------

  group('Level count', () {
    test('allLevels contains exactly 10 levels', () {
      expect(GameLevelsData.allLevels, hasLength(10));
    });
  });

  // ---------------------------------------------------------------------------
  // B. Unique level IDs
  // ---------------------------------------------------------------------------

  group('Unique level IDs', () {
    test('every level ID is unique', () {
      final ids = GameLevelsData.allLevels
          .map((l) => l.id)
          .toList(growable: false);
      expect(
        ids.toSet().length,
        ids.length,
        reason: 'Duplicate level IDs detected: $ids',
      );
    });

    test('every level ID is non-empty', () {
      for (final level in GameLevelsData.allLevels) {
        expect(
          level.id.isNotEmpty,
          isTrue,
          reason: 'A level has an empty id.',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // C. Level numbering
  // ---------------------------------------------------------------------------

  group('Level numbering', () {
    test('level numbers are sequential from 1 to 10', () {
      final expected = List<int>.generate(10, (i) => i + 1);
      final actual = GameLevelsData.allLevels
          .map((l) => l.levelNumber)
          .toList(growable: false);
      expect(actual, expected);
    });

    test('there are no duplicate level numbers', () {
      final numbers = GameLevelsData.allLevels
          .map((l) => l.levelNumber)
          .toList(growable: false);
      expect(
        numbers.toSet().length,
        numbers.length,
        reason: 'Duplicate level numbers detected: $numbers',
      );
    });
  });

  // ---------------------------------------------------------------------------
  // D. Level lookup by ID
  // ---------------------------------------------------------------------------

  group('Level lookup by ID', () {
    test('level_01 returns the first level', () {
      final result = GameLevelsData.levelById('level_01');
      expect(result, isNotNull);
      expect(result, same(GameLevelsData.allLevels.first));
      expect(result!.levelNumber, 1);
    });

    test('level_10 returns the last level', () {
      final result = GameLevelsData.levelById('level_10');
      expect(result, isNotNull);
      expect(result, same(GameLevelsData.allLevels.last));
      expect(result!.levelNumber, 10);
    });

    test('every real level ID is retrievable via levelById', () {
      for (final level in GameLevelsData.allLevels) {
        expect(
          GameLevelsData.levelById(level.id),
          same(level),
          reason: 'levelById did not return the level for id "${level.id}".',
        );
      }
    });

    test('an unknown ID returns null', () {
      expect(GameLevelsData.levelById('does_not_exist'), isNull);
      expect(GameLevelsData.levelById(''), isNull);
      // Matching is case-sensitive and exact.
      expect(GameLevelsData.levelById('LEVEL_01'), isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // E. Level lookup by number
  // ---------------------------------------------------------------------------

  group('Level lookup by number', () {
    test('number 1 returns the first level', () {
      final result = GameLevelsData.levelByNumber(1);
      expect(result, isNotNull);
      expect(result, same(GameLevelsData.allLevels.first));
      expect(result!.id, 'level_01');
    });

    test('number 10 returns the last level', () {
      final result = GameLevelsData.levelByNumber(10);
      expect(result, isNotNull);
      expect(result, same(GameLevelsData.allLevels.last));
      expect(result!.id, 'level_10');
    });

    test('every real level number is retrievable via levelByNumber', () {
      for (final level in GameLevelsData.allLevels) {
        expect(
          GameLevelsData.levelByNumber(level.levelNumber),
          same(level),
          reason: 'levelByNumber did not return the level for number '
              '${level.levelNumber}.',
        );
      }
    });

    test('invalid numbers return null', () {
      expect(GameLevelsData.levelByNumber(0), isNull);
      expect(GameLevelsData.levelByNumber(-1), isNull);
      expect(GameLevelsData.levelByNumber(11), isNull);
      expect(GameLevelsData.levelByNumber(999), isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // F. Next level
  // ---------------------------------------------------------------------------

  group('Next level', () {
    test('level_01 returns level_02', () {
      final next = GameLevelsData.nextLevel('level_01');
      expect(next, isNotNull);
      expect(next!.id, 'level_02');
      expect(next.levelNumber, 2);
    });

    test('level_05 returns level_06', () {
      final next = GameLevelsData.nextLevel('level_05');
      expect(next, isNotNull);
      expect(next!.id, 'level_06');
      expect(next.levelNumber, 6);
    });

    test('level_09 returns level_10', () {
      final next = GameLevelsData.nextLevel('level_09');
      expect(next, isNotNull);
      expect(next!.id, 'level_10');
      expect(next.levelNumber, 10);
    });

    test('the final level has no next level', () {
      expect(GameLevelsData.nextLevel('level_10'), isNull);
    });

    test('every non-final level returns the immediately following level', () {
      final levels = GameLevelsData.allLevels;
      for (var i = 0; i < levels.length - 1; i++) {
        final next = GameLevelsData.nextLevel(levels[i].id);
        expect(
          next,
          same(levels[i + 1]),
          reason: 'nextLevel("${levels[i].id}") did not return '
              '"${levels[i + 1].id}".',
        );
      }
    });

    test('unknown level IDs return null', () {
      expect(GameLevelsData.nextLevel('does_not_exist'), isNull);
      expect(GameLevelsData.nextLevel(''), isNull);
      expect(GameLevelsData.nextLevel('LEVEL_01'), isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // G. Prerequisite relationships
  // ---------------------------------------------------------------------------

  group('Prerequisite relationships', () {
    test('level 1 has no prerequisite', () {
      final first = GameLevelsData.allLevels.first;
      expect(first.levelNumber, 1);
      expect(first.prerequisiteLevelId, isNull);
    });

    test('every subsequent level references the immediately preceding level',
            () {
          final levels = GameLevelsData.allLevels;
          for (var i = 1; i < levels.length; i++) {
            final expectedPrerequisiteId = levels[i - 1].id;
            expect(
              levels[i].prerequisiteLevelId,
              expectedPrerequisiteId,
              reason: 'Level "${levels[i].id}" should reference '
                  '"$expectedPrerequisiteId" as its prerequisite.',
            );
          }
        });

    test('no level references itself as a prerequisite', () {
      for (final level in GameLevelsData.allLevels) {
        expect(
          level.prerequisiteLevelId,
          isNot(level.id),
          reason: 'Level "${level.id}" has a self-referencing prerequisite.',
        );
      }
    });

    test('every non-null prerequisite references an existing level', () {
      final validIds = GameLevelsData.allLevels.map((l) => l.id).toSet();
      for (final level in GameLevelsData.allLevels) {
        final prerequisite = level.prerequisiteLevelId;
        if (prerequisite == null) continue;
        expect(
          validIds.contains(prerequisite),
          isTrue,
          reason: 'Level "${level.id}" references unknown prerequisite '
              '"$prerequisite".',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // H. Final assessment
  // ---------------------------------------------------------------------------

  group('Final assessment', () {
    test('exactly one level is marked as final assessment', () {
      final finals =
      GameLevelsData.allLevels.where((l) => l.isFinalAssessment).toList();
      expect(finals, hasLength(1));
    });

    test('the final assessment is level 10', () {
      final finals =
      GameLevelsData.allLevels.where((l) => l.isFinalAssessment).toList();
      expect(finals, hasLength(1));
      expect(finals.first.levelNumber, 10);
      expect(finals.first.id, 'level_10');
    });

    test('no earlier level is marked as final assessment', () {
      final levels = GameLevelsData.allLevels;
      for (var i = 0; i < levels.length - 1; i++) {
        expect(
          levels[i].isFinalAssessment,
          isFalse,
          reason: 'Level "${levels[i].id}" (position ${i + 1}) is marked '
              'as final assessment but is not the last level.',
        );
      }
    });

    test('the final assessment uses GameQuestionType.mixedChallenge', () {
      final finalLevel =
      GameLevelsData.allLevels.firstWhere((l) => l.isFinalAssessment);
      expect(finalLevel.questionType, GameQuestionType.mixedChallenge);
    });
  });

  // ---------------------------------------------------------------------------
  // I. Passing percentage
  // ---------------------------------------------------------------------------

  group('Passing percentage', () {
    test('every level uses the 80% passing threshold', () {
      for (final level in GameLevelsData.allLevels) {
        expect(
          level.passingPercentage,
          80,
          reason: 'Level "${level.id}" has passingPercentage '
              '${level.passingPercentage}, expected 80.',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // J. Model validation
  // ---------------------------------------------------------------------------

  group('Model validation', () {
    test('every level returns an empty list from validate()', () {
      for (final level in GameLevelsData.allLevels) {
        final errors = level.validate();
        expect(
          errors,
          isEmpty,
          reason: 'Level "${level.id}" reported validation errors: '
              '${errors.join('; ')}',
        );
      }
    });

    test('every level reports isValid() as true', () {
      for (final level in GameLevelsData.allLevels) {
        expect(
          level.isValid(),
          isTrue,
          reason: 'Level "${level.id}" reported isValid() == false.',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // K. Configuration validation
  // ---------------------------------------------------------------------------

  group('Configuration validation', () {
    test('validateConfiguration() returns an empty list', () {
      final errors = GameLevelsData.validateConfiguration();
      expect(
        errors,
        isEmpty,
        reason: 'validateConfiguration() reported errors: '
            '${errors.join('; ')}',
      );
    });

    test('isValidConfiguration is true', () {
      expect(GameLevelsData.isValidConfiguration, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // L. Immutability
  // ---------------------------------------------------------------------------

  group('Immutability', () {
    test('adding a level to allLevels throws UnsupportedError', () {
      final extra = GameLevel(
        id: 'extra_level',
        titleEn: 'Extra',
        titleUr: 'اضافی',
        descriptionEn: 'desc',
        descriptionUr: 'تفصیل',
        levelNumber: 99,
        questionType: GameQuestionType.uppercaseLowercase,
        totalQuestions: 10,
        difficulty: GameDifficulty.easy,
        minAge: 3,
        maxAge: 6,
        isFinalAssessment: false,
      );

      expect(
            () => GameLevelsData.allLevels.add(extra),
        throwsA(isA<UnsupportedError>()),
      );
      expect(GameLevelsData.allLevels, hasLength(10));
    });

    test('removing a level from allLevels throws UnsupportedError', () {
      expect(
            () => GameLevelsData.allLevels.removeAt(0),
        throwsA(isA<UnsupportedError>()),
      );
      expect(GameLevelsData.allLevels, hasLength(10));
    });

    test('replacing a level in allLevels throws UnsupportedError', () {
      final replacement = GameLevelsData.allLevels.first;
      expect(
            () => GameLevelsData.allLevels[0] = replacement,
        throwsA(isA<UnsupportedError>()),
      );
      expect(GameLevelsData.allLevels, hasLength(10));
    });
  });
}