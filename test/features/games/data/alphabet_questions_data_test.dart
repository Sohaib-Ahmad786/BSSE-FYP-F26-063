// test/features/games/data/alphabet_questions_data_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/data/alphabet_questions_data.dart';
import 'package:toddl_ar/features/games/models/game_question.dart';

void main() {
  // ---------------------------------------------------------------------------
  // 1. Question count
  // ---------------------------------------------------------------------------

  group('Question count', () {
    test('level01Questions contains exactly 10 questions', () {
      expect(AlphabetQuestionsData.level01Questions, hasLength(10));
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Level ownership
  // ---------------------------------------------------------------------------

  group('Level ownership', () {
    test('every question belongs to level_01', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        expect(
          q.levelId,
          AlphabetQuestionsData.levelId,
          reason: 'Question "${q.id}" does not belong to level_01.',
        );
      }
    });

    test('the levelId constant itself is level_01', () {
      expect(AlphabetQuestionsData.levelId, 'level_01');
    });
  });

  // ---------------------------------------------------------------------------
  // 3. Unique IDs
  // ---------------------------------------------------------------------------

  group('Unique IDs', () {
    test('every question ID is unique', () {
      final ids = AlphabetQuestionsData.level01Questions
          .map((q) => q.id)
          .toList(growable: false);
      final uniqueIds = ids.toSet();
      expect(
        uniqueIds.length,
        ids.length,
        reason: 'Duplicate question IDs detected: '
            '${ids.where((id) => ids.where((x) => x == id).length > 1).toSet()}',
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 4. Correct answer integrity
  // ---------------------------------------------------------------------------

  group('Correct answer integrity', () {
    test('every correctOptionId matches exactly one option ID', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        final matches =
            q.options.where((o) => o.id == q.correctOptionId).length;
        expect(
          matches,
          1,
          reason: 'Question "${q.id}" has $matches options with id '
              '"${q.correctOptionId}" (expected exactly 1).',
        );
      }
    });

    test('every correctOptionId is non-empty', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        expect(
          q.correctOptionId.isNotEmpty,
          isTrue,
          reason: 'Question "${q.id}" has an empty correctOptionId.',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // 5. Option integrity
  // ---------------------------------------------------------------------------

  group('Option integrity', () {
    test('every question has exactly 3 options', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        expect(
          q.options,
          hasLength(3),
          reason: 'Question "${q.id}" has ${q.options.length} options, '
              'expected 3.',
        );
      }
    });

    test('option IDs are unique within each question', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        final optionIds = q.options.map((o) => o.id).toList(growable: false);
        expect(
          optionIds.toSet().length,
          optionIds.length,
          reason: 'Question "${q.id}" has duplicate option IDs: '
              '$optionIds',
        );
      }
    });

    test('every option has non-empty id, labelEn, and labelUr', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        for (final o in q.options) {
          expect(o.id.isNotEmpty, isTrue,
              reason: 'Option in question "${q.id}" has empty id.');
          expect(o.labelEn.isNotEmpty, isTrue,
              reason: 'Option "${o.id}" in question "${q.id}" has empty '
                  'labelEn.');
          expect(o.labelUr.isNotEmpty, isTrue,
              reason: 'Option "${o.id}" in question "${q.id}" has empty '
                  'labelUr.');
        }
      }
    });
  });

  // ---------------------------------------------------------------------------
  // 6. Question ordering
  // ---------------------------------------------------------------------------

  group('Question ordering', () {
    test('question orders are sequential from 1 to 10', () {
      final expected = List<int>.generate(10, (i) => i + 1);
      final actual = AlphabetQuestionsData.level01Questions
          .map((q) => q.order)
          .toList(growable: false);
      expect(actual, expected);
    });
  });

  // ---------------------------------------------------------------------------
  // 7. Question type
  // ---------------------------------------------------------------------------

  group('Question type', () {
    test('every question uses GameQuestionType.uppercaseLowercase', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        expect(
          q.type,
          GameQuestionType.uppercaseLowercase,
          reason: 'Question "${q.id}" uses ${q.type.name} instead of '
              'uppercaseLowercase.',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // 8. Model validation
  // ---------------------------------------------------------------------------

  group('Model validation', () {
    test('every question returns an empty list from validate()', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        final errors = q.validate();
        expect(
          errors,
          isEmpty,
          reason: 'Question "${q.id}" reported validation errors: '
              '${errors.join('; ')}',
        );
      }
    });

    test('every question reports isValid() as true', () {
      for (final q in AlphabetQuestionsData.level01Questions) {
        expect(
          q.isValid(),
          isTrue,
          reason: 'Question "${q.id}" reported isValid() == false.',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // 9. Configuration validation
  // ---------------------------------------------------------------------------

  group('Configuration validation', () {
    test('validateConfiguration() returns an empty list', () {
      final errors = AlphabetQuestionsData.validateConfiguration();
      expect(
        errors,
        isEmpty,
        reason: 'validateConfiguration() reported errors: '
            '${errors.join('; ')}',
      );
    });

    test('isValidConfiguration is true', () {
      expect(AlphabetQuestionsData.isValidConfiguration, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // 10. Lookup
  // ---------------------------------------------------------------------------

  group('Lookup', () {
    test('questionsForLevel(level_01) returns the Level 1 question list', () {
      final result =
      AlphabetQuestionsData.questionsForLevel('level_01');
      expect(result, isNotNull);
      expect(result, same(AlphabetQuestionsData.level01Questions));
    });

    test('questionsForLevel with an unknown level ID returns null', () {
      expect(
        AlphabetQuestionsData.questionsForLevel('level_99'),
        isNull,
      );
      expect(
        AlphabetQuestionsData.questionsForLevel(''),
        isNull,
      );
      // Matching is case-sensitive and exact.
      expect(
        AlphabetQuestionsData.questionsForLevel('LEVEL_01'),
        isNull,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 11. Immutability
  // ---------------------------------------------------------------------------

  group('Immutability', () {
    test('adding an item to level01Questions throws UnsupportedError', () {
      // A minimal, valid GameQuestion used only to attempt the rejected add.
      // It is never inserted because the list is unmodifiable.
      final extra = GameQuestion(
        id: 'test_extra',
        levelId: 'level_01',
        type: GameQuestionType.uppercaseLowercase,
        promptEn: 'extra',
        promptUr: 'extra',
        hintEn: 'extra',
        hintUr: 'extra',
        correctOptionId: 'opt_a',
        options: const <GameAnswerOption>[
          GameAnswerOption(id: 'opt_a', labelEn: 'A', labelUr: 'اے'),
          GameAnswerOption(id: 'opt_b', labelEn: 'B', labelUr: 'بی'),
          GameAnswerOption(id: 'opt_c', labelEn: 'C', labelUr: 'سی'),
        ],
        order: 999,
        targetLetter: 'A',
      );

      expect(
            () => AlphabetQuestionsData.level01Questions.add(extra),
        throwsA(isA<UnsupportedError>()),
      );
      // Confirm the rejected add left the list unchanged.
      expect(AlphabetQuestionsData.level01Questions, hasLength(10));
    });

    test('the unmodifiable list also rejects removal', () {
      expect(
            () => AlphabetQuestionsData.level01Questions.removeAt(0),
        throwsA(isA<UnsupportedError>()),
      );
      expect(AlphabetQuestionsData.level01Questions, hasLength(10));
    });
  });
}