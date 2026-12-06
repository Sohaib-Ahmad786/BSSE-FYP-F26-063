import 'package:flutter_test/flutter_test.dart';
import 'package:toddl_ar/features/games/engine/answer_checker.dart';
import 'package:toddl_ar/features/games/models/game_question.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  GameAnswerOption buildOption({
    required String id,
    required String labelEn,
    String labelUr = 'اردو',
    String? imageAsset,
    String? letter,
  }) {
    return GameAnswerOption(
      id: id,
      labelEn: labelEn,
      labelUr: labelUr,
      imageAsset: imageAsset,
      letter: letter,
    );
  }

  GameQuestion buildValidQuestion({
    String id = 'q_001',
    String levelId = 'level_01',
    GameQuestionType type = GameQuestionType.pictureMatch,
    String promptEn = 'Pick the apple',
    String promptUr = 'سیب چنیں',
    String hintEn = 'It is red and round',
    String hintUr = 'یہ سرخ اور گول ہے',
    String correctOptionId = 'opt_apple',
    List<GameAnswerOption>? options,
    int order = 1,
    String? targetLetter,
    String? imageAsset,
    String? audioAsset,
  }) {
    return GameQuestion(
      id: id,
      levelId: levelId,
      type: type,
      promptEn: promptEn,
      promptUr: promptUr,
      hintEn: hintEn,
      hintUr: hintUr,
      correctOptionId: correctOptionId,
      options:
          options ??
          [
            buildOption(id: 'opt_apple', labelEn: 'Apple', labelUr: 'سیب'),
            buildOption(id: 'opt_ball', labelEn: 'Ball', labelUr: 'گیند'),
            buildOption(id: 'opt_cat', labelEn: 'Cat', labelUr: 'بلی'),
          ],
      order: order,
      targetLetter: targetLetter,
      imageAsset: imageAsset,
      audioAsset: audioAsset,
    );
  }

  GameQuestion buildInvalidQuestion() {
    return buildValidQuestion(order: -1);
  }

  // ---------------------------------------------------------------------------
  // A. Correct answer
  // ---------------------------------------------------------------------------

  group('AnswerChecker — correct answer', () {
    test('selecting the correct option returns AnswerCheckStatus.correct', () {
      final checker = const AnswerChecker();
      final question = buildValidQuestion();

      final result = checker.checkAnswer(
        question: question,
        selectedOptionId: 'opt_apple',
      );

      expect(result.status, AnswerCheckStatus.correct);
    });

    test('isCorrect is true for the correct option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.isCorrect, isTrue);
    });

    test('isValid is true for the correct option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.isValid, isTrue);
    });

    test('selected option ID matches the selected option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.selectedOptionId, 'opt_apple');
    });

    test('correct option ID matches the question correct option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.correctOptionId, 'opt_apple');
    });
  });

  // ---------------------------------------------------------------------------
  // B. Incorrect answer
  // ---------------------------------------------------------------------------

  group('AnswerChecker — incorrect answer', () {
    test(
      'selecting a wrong existing option returns AnswerCheckStatus.incorrect',
      () {
        final result = const AnswerChecker().checkAnswer(
          question: buildValidQuestion(),
          selectedOptionId: 'opt_ball',
        );

        expect(result.status, AnswerCheckStatus.incorrect);
      },
    );

    test('isCorrect is false for a wrong option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.isCorrect, isFalse);
    });

    test('isValid is true for a wrong option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.isValid, isTrue);
    });

    test('selected option ID is preserved for a wrong option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.selectedOptionId, 'opt_ball');
    });

    test('correct option ID is preserved for a wrong option', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.correctOptionId, 'opt_apple');
    });

    test('a wrong answer is not treated as an invalid selection', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.status, isNot(AnswerCheckStatus.invalidSelection));
    });
  });

  // ---------------------------------------------------------------------------
  // C. Invalid selection
  // ---------------------------------------------------------------------------

  group('AnswerChecker — invalid selection', () {
    test('empty selected option ID is rejected', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: '',
      );

      expect(result.status, AnswerCheckStatus.invalidSelection);
    });

    test('whitespace-only selected option ID is rejected', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: '   ',
      );

      expect(result.status, AnswerCheckStatus.invalidSelection);
    });

    test('non-existing option ID is rejected', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_does_not_exist',
      );

      expect(result.status, AnswerCheckStatus.invalidSelection);
    });

    test('empty selection is not marked correct', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: '',
      );

      expect(result.isCorrect, isFalse);
    });

    test('whitespace-only selection is not marked correct', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: '  ',
      );

      expect(result.isCorrect, isFalse);
    });

    test('non-existing selection is not marked correct', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'missing',
      );

      expect(result.isCorrect, isFalse);
    });

    test('selection with surrounding whitespace is not treated as valid', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: ' opt_apple ',
      );

      expect(result.status, AnswerCheckStatus.invalidSelection);
    });
  });

  // ---------------------------------------------------------------------------
  // D. Invalid question
  // ---------------------------------------------------------------------------

  group('AnswerChecker — invalid question', () {
    test('invalid question returns AnswerCheckStatus.invalidQuestion', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildInvalidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.status, AnswerCheckStatus.invalidQuestion);
    });

    test('invalid question is not marked correct', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildInvalidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.isCorrect, isFalse);
    });

    test('invalid question is not treated as a normal incorrect answer', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildInvalidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.status, isNot(AnswerCheckStatus.incorrect));
    });

    test('invalid question result has isValid false', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildInvalidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.isValid, isFalse);
    });

    test('invalid question result includes a non-null error message', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildInvalidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.errorMessage, isNotNull);
    });
  });

  // ---------------------------------------------------------------------------
  // E. Different question types
  // ---------------------------------------------------------------------------

  group('AnswerChecker — different question types', () {
    final types = <GameQuestionType>[
      GameQuestionType.pictureMatch,
      GameQuestionType.letterHunt,
      GameQuestionType.missingLetter,
      GameQuestionType.wordBuilder,
    ];

    for (final type in types) {
      test('correct answer works for $type', () {
        final result = const AnswerChecker().checkAnswer(
          question: buildValidQuestion(type: type),
          selectedOptionId: 'opt_apple',
        );

        expect(result.status, AnswerCheckStatus.correct);
        expect(result.isCorrect, isTrue);
      });

      test('incorrect answer works for $type', () {
        final result = const AnswerChecker().checkAnswer(
          question: buildValidQuestion(type: type),
          selectedOptionId: 'opt_cat',
        );

        expect(result.status, AnswerCheckStatus.incorrect);
        expect(result.isCorrect, isFalse);
      });
    }
  });

  // ---------------------------------------------------------------------------
  // F. Stateless behavior
  // ---------------------------------------------------------------------------

  group('AnswerChecker — stateless behavior', () {
    test('repeatedly checking the same correct answer is consistent', () {
      const checker = AnswerChecker();
      final question = buildValidQuestion();

      final first = checker.checkAnswer(
        question: question,
        selectedOptionId: 'opt_apple',
      );
      final second = checker.checkAnswer(
        question: question,
        selectedOptionId: 'opt_apple',
      );
      final third = checker.checkAnswer(
        question: question,
        selectedOptionId: 'opt_apple',
      );

      expect(first.status, AnswerCheckStatus.correct);
      expect(second.status, AnswerCheckStatus.correct);
      expect(third.status, AnswerCheckStatus.correct);
    });

    test('checking a wrong answer does not change the original question', () {
      const checker = AnswerChecker();
      final question = buildValidQuestion();
      final originalOptions = List<GameAnswerOption>.from(question.options);
      final originalCorrectId = question.correctOptionId;

      checker.checkAnswer(question: question, selectedOptionId: 'opt_ball');

      expect(question.correctOptionId, originalCorrectId);
      expect(question.options.length, originalOptions.length);
      for (var i = 0; i < originalOptions.length; i++) {
        expect(question.options[i].id, originalOptions[i].id);
        expect(question.options[i].labelEn, originalOptions[i].labelEn);
      }
    });

    test('checking one question does not affect another question', () {
      const checker = AnswerChecker();
      final first = buildValidQuestion(id: 'q_a');
      final second = buildValidQuestion(id: 'q_b');

      checker.checkAnswer(question: first, selectedOptionId: 'opt_ball');

      final secondResult = checker.checkAnswer(
        question: second,
        selectedOptionId: 'opt_apple',
      );

      expect(secondResult.status, AnswerCheckStatus.correct);
      expect(second.id, 'q_b');
    });

    test('original question options and correct option remain unchanged', () {
      final question = buildValidQuestion();
      final optionIdsBefore = question.options
          .map((o) => o.id)
          .toList(growable: false);
      final correctBefore = question.correctOptionId;

      const checker = AnswerChecker();
      checker.checkAnswer(question: question, selectedOptionId: 'opt_cat');
      checker.checkAnswer(question: question, selectedOptionId: '');
      checker.checkAnswer(question: question, selectedOptionId: 'opt_apple');

      final optionIdsAfter = question.options
          .map((o) => o.id)
          .toList(growable: false);
      expect(optionIdsAfter, optionIdsBefore);
      expect(question.correctOptionId, correctBefore);
    });
  });

  // ---------------------------------------------------------------------------
  // G. Result object
  // ---------------------------------------------------------------------------

  group('AnswerChecker — result object', () {
    test('correct result is an AnswerCheckResult', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result, isA<AnswerCheckResult>());
    });

    test('correct result has null error message', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.errorMessage, isNull);
    });

    test('incorrect result has null error message', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.errorMessage, isNull);
    });

    test('invalid selection result has non-null error message', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: '',
      );

      expect(result.errorMessage, isNotNull);
    });

    test('invalid selection result has isValid false', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: '',
      );

      expect(result.isValid, isFalse);
    });

    test('toString returns a non-empty string for a correct result', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.toString(), isNotEmpty);
    });

    test('toString returns a non-empty string for an incorrect result', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.toString(), isNotEmpty);
    });

    test('toString returns a non-empty string for an invalid question', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildInvalidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.toString(), isNotEmpty);
    });

    test('status and isCorrect are consistent for a correct answer', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.status, AnswerCheckStatus.correct);
      expect(result.isCorrect, isTrue);
    });

    test('status and isCorrect are consistent for an incorrect answer', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: 'opt_ball',
      );

      expect(result.status, AnswerCheckStatus.incorrect);
      expect(result.isCorrect, isFalse);
    });

    test('status and isCorrect are consistent for an invalid selection', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildValidQuestion(),
        selectedOptionId: '',
      );

      expect(result.status, AnswerCheckStatus.invalidSelection);
      expect(result.isCorrect, isFalse);
    });

    test('status and isCorrect are consistent for an invalid question', () {
      final result = const AnswerChecker().checkAnswer(
        question: buildInvalidQuestion(),
        selectedOptionId: 'opt_apple',
      );

      expect(result.status, AnswerCheckStatus.invalidQuestion);
      expect(result.isCorrect, isFalse);
    });
  });
}
