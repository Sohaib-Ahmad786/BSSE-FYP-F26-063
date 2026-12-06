// test/features/games/engine/game_session_controller_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:toddl_ar/features/games/engine/game_session_controller.dart';
import 'package:toddl_ar/features/games/models/game_level.dart';
import 'package:toddl_ar/features/games/models/game_question.dart';

/// Deterministic clock for tests. Advance it manually.
class _FakeClock {
  _FakeClock(this._now);
  DateTime _now;
  DateTime now() => _now;
  void advance(Duration d) => _now = _now.add(d);
}

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  final DateTime baseTime = DateTime.utc(2026, 1, 1, 10);

  GameAnswerOption buildOption({
    required String id,
    required String labelEn,
    String labelUr = 'اردو',
  }) {
    return GameAnswerOption(id: id, labelEn: labelEn, labelUr: labelUr);
  }

  GameQuestion buildQuestion({
    String id = 'q1',
    String levelId = 'lvl1',
    GameQuestionType type = GameQuestionType.pictureMatch,
    String correctOptionId = 'opt_a',
    int order = 1,
    List<GameAnswerOption>? options,
    String? targetLetter,
  }) {
    return GameQuestion(
      id: id,
      levelId: levelId,
      type: type,
      promptEn: 'Pick A',
      promptUr: 'A چنیں',
      hintEn: 'hint',
      hintUr: 'اشارہ',
      correctOptionId: correctOptionId,
      options:
          options ??
          [
            buildOption(id: 'opt_a', labelEn: 'Apple'),
            buildOption(id: 'opt_b', labelEn: 'Ball'),
            buildOption(id: 'opt_c', labelEn: 'Cat'),
          ],
      order: order,
      targetLetter: targetLetter,
    );
  }

  GameLevel buildLevel({
    String id = 'lvl1',
    int passingPercentage = 80,
    int totalQuestions = 1,
    GameQuestionType questionType = GameQuestionType.pictureMatch,
  }) {
    return GameLevel(
      id: id,
      titleEn: 'Level 1',
      titleUr: 'لیول ۱',
      descriptionEn: 'desc',
      descriptionUr: 'تفصیل',
      levelNumber: 1,
      questionType: questionType,
      totalQuestions: totalQuestions,
      passingPercentage: passingPercentage,
      difficulty: GameDifficulty.easy,
      minAge: 3,
      maxAge: 6,
      isFinalAssessment: false,
    );
  }

  GameSessionController buildController({DateTime Function()? now}) {
    return GameSessionController(now: now ?? () => baseTime);
  }

  /// Starts a session with default valid inputs and returns the controller.
  /// Fails the test if startSession fails.
  ///
  /// When [level] is omitted, the default level is built with
  /// `totalQuestions` matching the actual number of [questions] passed, so
  /// fixtures stay consistent. Any explicitly-supplied [level] is used as-is.
  GameSessionController startDefault({
    List<GameQuestion>? questions,
    GameLevel? level,
    DateTime Function()? now,
  }) {
    final controller = buildController(now: now);
    final qs = questions ?? [buildQuestion()];
    final lvl = level ?? buildLevel(totalQuestions: qs.length);
    final outcome = controller.startSession(
      sessionId: 's1',
      childId: 'c1',
      levelId: 'lvl1',
      level: lvl,
      questions: qs,
    );
    expect(outcome.success, isTrue, reason: outcome.errorMessage);
    return controller;
  }

  // ---------------------------------------------------------------------------
  // 1. Session initialization
  // ---------------------------------------------------------------------------

  group('Session initialization', () {
    test('successful session start makes controller active with metadata', () {
      final clock = _FakeClock(baseTime);
      final controller = buildController(now: clock.now);
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [buildQuestion()],
      );
      expect(outcome.success, isTrue);
      expect(outcome.failure, isNull);
      expect(controller.status, GameSessionStatus.active);
      expect(controller.sessionId, 's1');
      expect(controller.childId, 'c1');
      expect(controller.levelId, 'lvl1');
      expect(controller.startedAt, baseTime);
      expect(controller.completedAt, isNull);
    });

    test('empty session id fails with emptySessionId', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: '',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [buildQuestion()],
      );
      expect(outcome.success, isFalse);
      expect(outcome.failure, SessionStartFailure.emptySessionId);
      expect(controller.status, GameSessionStatus.notStarted);
    });

    test('whitespace session id fails with emptySessionId', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: '   ',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [buildQuestion()],
      );
      expect(outcome.failure, SessionStartFailure.emptySessionId);
    });

    test('empty child id fails with emptyChildId', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: '',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [buildQuestion()],
      );
      expect(outcome.failure, SessionStartFailure.emptyChildId);
    });

    test('empty level id fails with emptyLevelId', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: '',
        level: buildLevel(),
        questions: [buildQuestion()],
      );
      expect(outcome.failure, SessionStartFailure.emptyLevelId);
    });

    test('empty question list fails with emptyQuestionList', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: const <GameQuestion>[],
      );
      expect(outcome.failure, SessionStartFailure.emptyQuestionList);
    });

    test('invalid level fails with invalidLevel', () {
      final controller = buildController();
      final invalid = GameLevel(
        id: 'lvl1',
        titleEn: '',
        titleUr: 'x',
        descriptionEn: 'd',
        descriptionUr: 'd',
        levelNumber: 0,
        questionType: GameQuestionType.pictureMatch,
        totalQuestions: 1,
        difficulty: GameDifficulty.easy,
        minAge: 3,
        maxAge: 6,
        isFinalAssessment: false,
      );
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: 'lvl1',
        level: invalid,
        questions: [buildQuestion()],
      );
      expect(outcome.failure, SessionStartFailure.invalidLevel);
    });

    test('level id mismatch fails with invalidLevel', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(id: 'other'),
        questions: [buildQuestion()],
      );
      expect(outcome.failure, SessionStartFailure.invalidLevel);
    });

    test('invalid question fails with invalidQuestion', () {
      final controller = buildController();
      final bad = buildQuestion(id: '');
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [bad],
      );
      expect(outcome.failure, SessionStartFailure.invalidQuestion);
    });

    test('question level mismatch fails with questionLevelMismatch', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [buildQuestion(levelId: 'other_level')],
      );
      expect(outcome.failure, SessionStartFailure.questionLevelMismatch);
    });

    test('duplicate question ids fail with duplicateQuestionId', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: 's1',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(totalQuestions: 2),
        questions: [buildQuestion(), buildQuestion()],
      );
      expect(outcome.failure, SessionStartFailure.duplicateQuestionId);
    });

    test('starting an already active controller fails with alreadyStarted', () {
      final controller = startDefault();
      final outcome = controller.startSession(
        sessionId: 's2',
        childId: 'c2',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [buildQuestion()],
      );
      expect(outcome.failure, SessionStartFailure.alreadyStarted);
    });

    test(
      'starting an already completed controller fails with alreadyStarted',
      () {
        final controller = startDefault();
        controller.submitAnswer('opt_a');
        final done = controller.completeSession();
        expect(done.success, isTrue);
        final outcome = controller.startSession(
          sessionId: 's2',
          childId: 'c2',
          levelId: 'lvl1',
          level: buildLevel(),
          questions: [buildQuestion()],
        );
        expect(outcome.failure, SessionStartFailure.alreadyStarted);
      },
    );

    test('failed initialization leaves controller untouched', () {
      final controller = buildController();
      final outcome = controller.startSession(
        sessionId: '',
        childId: 'c1',
        levelId: 'lvl1',
        level: buildLevel(),
        questions: [buildQuestion()],
      );
      expect(outcome.success, isFalse);
      expect(controller.status, GameSessionStatus.notStarted);
      expect(controller.sessionId, isNull);
      expect(controller.childId, isNull);
      expect(controller.levelId, isNull);
      expect(controller.startedAt, isNull);
      expect(controller.totalQuestions, 0);
      expect(controller.attempts, isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Initial session state
  // ---------------------------------------------------------------------------

  group('Initial session state', () {
    test('status is notStarted before initialization', () {
      final controller = buildController();
      expect(controller.status, GameSessionStatus.notStarted);
      expect(controller.isActive, isFalse);
      expect(controller.isCompleted, isFalse);
      expect(controller.currentQuestion, isNull);
    });

    test('getters reflect session after successful initialization', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      expect(controller.totalQuestions, 2);
      expect(controller.currentQuestionIndex, 0);
      expect(controller.currentQuestionNumber, 1);
      expect(controller.correctAnswers, 0);
      expect(controller.wrongAnswers, 0);
      expect(controller.finalizedQuestions, 0);
      expect(controller.remainingQuestions, 2);
      expect(controller.totalAttempts, 0);
      expect(controller.hintsUsed, 0);
      expect(controller.score, 0);
      expect(controller.accuracy, 0.0);
      expect(controller.progressPercentage, 0.0);
      expect(controller.attempts, isEmpty);
      expect(controller.isCurrentQuestionCompleted, isFalse);
      expect(controller.hasNextQuestion, isTrue);
    });

    test('first question is current', () {
      final first = buildQuestion(id: 'qa');
      final second = buildQuestion(id: 'qb', order: 2);
      final controller = startDefault(questions: [first, second]);
      expect(controller.currentQuestion!.id, 'qa');
    });
  });

  // ---------------------------------------------------------------------------
  // 3. Answer submission
  // ---------------------------------------------------------------------------

  group('Answer submission', () {
    test('correct answer is accepted and recorded', () {
      final controller = startDefault();
      final outcome = controller.submitAnswer('opt_a');
      expect(outcome.accepted, isTrue);
      expect(outcome.isCorrect, isTrue);
      expect(outcome.rejection, isNull);
      expect(outcome.attempt, isNotNull);
      expect(controller.totalAttempts, 1);
      expect(controller.attempts.first.isCorrect, isTrue);
      expect(controller.attempts.first.selectedOptionId, 'opt_a');
    });

    test('incorrect answer is accepted and recorded', () {
      final controller = startDefault();
      final outcome = controller.submitAnswer('opt_b');
      expect(outcome.accepted, isTrue);
      expect(outcome.isCorrect, isFalse);
      expect(controller.totalAttempts, 1);
      expect(controller.attempts.first.isCorrect, isFalse);
      expect(controller.correctAnswers, 0);
      expect(controller.wrongAnswers, 0);
      expect(controller.isCurrentQuestionCompleted, isFalse);
    });

    test('attempt numbers increase correctly for the same question', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      controller.submitAnswer('opt_c');
      controller.submitAnswer('opt_a');
      expect(controller.attempts.map((a) => a.attemptNumber).toList(), [
        1,
        2,
        3,
      ]);
    });

    test('correct answer finalizes the question', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      expect(controller.isCurrentQuestionCompleted, isTrue);
      expect(controller.isCurrentQuestionCorrect, isTrue);
      expect(controller.isCurrentQuestionIncorrect, isFalse);
      expect(controller.finalizedQuestions, 1);
    });

    test('incorrect answer allows retry', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      expect(controller.isCurrentQuestionCompleted, isFalse);
      final second = controller.submitAnswer('opt_a');
      expect(second.accepted, isTrue);
      expect(second.isCorrect, isTrue);
      expect(controller.isCurrentQuestionCompleted, isTrue);
    });

    test('empty selection is rejected', () {
      final controller = startDefault();
      final outcome = controller.submitAnswer('');
      expect(outcome.accepted, isFalse);
      expect(outcome.rejection, SubmitRejection.emptySelection);
      expect(controller.totalAttempts, 0);
    });

    test('whitespace selection is rejected', () {
      final controller = startDefault();
      final outcome = controller.submitAnswer('   ');
      expect(outcome.rejection, SubmitRejection.emptySelection);
    });

    test('unknown option id is rejected', () {
      final controller = startDefault();
      final outcome = controller.submitAnswer('not_an_option');
      expect(outcome.rejection, SubmitRejection.optionNotInQuestion);
      expect(controller.totalAttempts, 0);
    });

    test('submission before session start is rejected with notActive', () {
      final controller = buildController();
      final outcome = controller.submitAnswer('opt_a');
      expect(outcome.rejection, SubmitRejection.notActive);
      expect(controller.totalAttempts, 0);
    });

    test('submission after completion is rejected with sessionCompleted', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      expect(controller.completeSession().success, isTrue);
      final outcome = controller.submitAnswer('opt_a');
      expect(outcome.rejection, SubmitRejection.sessionCompleted);
    });

    test('duplicate submission after correct answer is rejected', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      final outcome = controller.submitAnswer('opt_a');
      expect(
        outcome.rejection,
        SubmitRejection.currentQuestionAlreadyCompleted,
      );
      expect(controller.totalAttempts, 1);
    });

    test('rejected submissions do not create attempts or change counters', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b'); // one attempt
      final before = controller.totalAttempts;
      final beforeHints = controller.hintsUsed;
      controller.submitAnswer('');
      controller.submitAnswer('not_an_option');
      expect(controller.totalAttempts, before);
      expect(controller.hintsUsed, beforeHints);
    });
  });

  // ---------------------------------------------------------------------------
  // 4. Retry and attempt tracking
  // ---------------------------------------------------------------------------

  group('Retry and attempt tracking', () {
    test('multiple incorrect attempts are recorded in order', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      controller.submitAnswer('opt_c');
      expect(controller.attempts.length, 2);
      expect(controller.attempts[0].attemptNumber, 1);
      expect(controller.attempts[1].attemptNumber, 2);
      expect(controller.attempts.every((a) => !a.isCorrect), isTrue);
    });

    test('correct answer after incorrect attempts works', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      controller.submitAnswer('opt_c');
      final outcome = controller.submitAnswer('opt_a');
      expect(outcome.isCorrect, isTrue);
      expect(controller.attempts.length, 3);
      expect(controller.correctAnswers, 1);
    });

    test('each attempt has the correct attemptNumber', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      controller.submitAnswer('opt_c');
      controller.submitAnswer('opt_a');
      final numbers = controller.attempts.map((a) => a.attemptNumber).toList();
      expect(numbers, [1, 2, 3]);
    });

    test(
      'response time measures the individual attempt, not whole question',
      () {
        final clock = _FakeClock(baseTime);
        final controller = startDefault(now: clock.now);
        clock.advance(const Duration(seconds: 3));
        controller.submitAnswer('opt_b'); // attempt 1, ~3000ms
        clock.advance(const Duration(seconds: 2));
        controller.submitAnswer('opt_c'); // attempt 2, ~2000ms
        clock.advance(const Duration(seconds: 1));
        controller.submitAnswer('opt_a'); // attempt 3, ~1000ms
        final times = controller.attempts.map((a) => a.responseTimeMs).toList();
        expect(times, [3000, 2000, 1000]);
      },
    );

    test('timer resets after an accepted incorrect attempt', () {
      final clock = _FakeClock(baseTime);
      final controller = startDefault(now: clock.now);
      clock.advance(const Duration(seconds: 1));
      controller.submitAnswer('opt_b');
      clock.advance(const Duration(seconds: 4));
      controller.submitAnswer('opt_c');
      expect(controller.attempts[0].responseTimeMs, 1000);
      expect(controller.attempts[1].responseTimeMs, 4000);
    });

    test(
      'hints used per attempt only include hints since previous attempt',
      () {
        final controller = startDefault();
        controller.requestHint();
        controller.requestHint();
        controller.submitAnswer('opt_b');
        expect(controller.attempts[0].hintsUsed, 2);

        controller.requestHint();
        controller.submitAnswer('opt_c');
        expect(controller.attempts[1].hintsUsed, 1);

        controller.submitAnswer('opt_a');
        expect(controller.attempts[2].hintsUsed, 0);
      },
    );

    test('total session hints remain cumulative across attempts', () {
      final controller = startDefault();
      controller.requestHint();
      controller.requestHint();
      controller.submitAnswer('opt_b');
      controller.requestHint();
      controller.submitAnswer('opt_a');
      expect(controller.hintsUsed, 3);
      expect(controller.attempts[0].hintsUsed, 2);
      expect(controller.attempts[1].hintsUsed, 1);
    });

    test('rejected submissions do not reset or modify hint counters', () {
      final controller = startDefault();
      controller.requestHint();
      final before = controller.hintsSinceLastAttempt;
      controller.submitAnswer(''); // rejected
      controller.submitAnswer('not_an_option'); // rejected
      expect(controller.hintsSinceLastAttempt, before);
      controller.submitAnswer('opt_a');
      expect(controller.attempts.first.hintsUsed, before);
    });
  });

  // ---------------------------------------------------------------------------
  // 5. Question finalization
  // ---------------------------------------------------------------------------

  group('Question finalization', () {
    test('cannot finalize as incorrect without an incorrect attempt', () {
      final controller = startDefault();
      final outcome = controller.finalizeCurrentQuestionAsIncorrect();
      expect(outcome.advanced, isFalse);
      expect(controller.isCurrentQuestionIncorrect, isFalse);
    });

    test('can finalize as incorrect after at least one incorrect attempt', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      final outcome = controller.finalizeCurrentQuestionAsIncorrect();
      expect(outcome.advanced, isTrue);
      expect(controller.isCurrentQuestionCompleted, isTrue);
      expect(controller.isCurrentQuestionIncorrect, isTrue);
    });

    test('cannot finalize a question twice', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      expect(controller.finalizeCurrentQuestionAsIncorrect().advanced, isTrue);
      final second = controller.finalizeCurrentQuestionAsIncorrect();
      expect(second.advanced, isFalse);
    });

    test('finalized incorrect question rejects further answer and hint', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      final answer = controller.submitAnswer('opt_a');
      expect(answer.rejection, SubmitRejection.currentQuestionAlreadyCompleted);
      final hint = controller.requestHint();
      expect(hint.accepted, isFalse);
    });

    test('correct and incorrect question counts remain accurate', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
          buildQuestion(id: 'q3', order: 3),
        ],
      );
      controller.submitAnswer('opt_a'); // q1 correct
      controller.advanceToNextQuestion();

      controller.submitAnswer('opt_b'); // q2 wrong
      controller.finalizeCurrentQuestionAsIncorrect();
      controller.advanceToNextQuestion();

      controller.submitAnswer('opt_b'); // q3 wrong
      controller.submitAnswer('opt_a'); // q3 correct
      expect(controller.correctAnswers, 2);
      expect(controller.wrongAnswers, 1);
      expect(controller.finalizedQuestions, 3);
    });
  });

  // ---------------------------------------------------------------------------
  // 6. Navigation
  // ---------------------------------------------------------------------------

  group('Navigation', () {
    test('cannot advance before current question is finalized', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      final outcome = controller.advanceToNextQuestion();
      expect(outcome.advanced, isFalse);
      expect(controller.currentQuestionIndex, 0);
    });

    test('can advance after a correct answer', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_a');
      final outcome = controller.advanceToNextQuestion();
      expect(outcome.advanced, isTrue);
      expect(controller.currentQuestionIndex, 1);
      expect(controller.currentQuestionNumber, 2);
    });

    test('can advance after finalizing as incorrect', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      final outcome = controller.advanceToNextQuestion();
      expect(outcome.advanced, isTrue);
      expect(controller.currentQuestionIndex, 1);
    });

    test('hints reset when moving to a new question', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.requestHint();
      controller.requestHint();
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      expect(controller.hintsSinceLastAttempt, 0);
    });

    test('cannot advance beyond the last question', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      final outcome = controller.advanceToNextQuestion();
      expect(outcome.advanced, isFalse);
    });

    test('last question can be completed through completeSession', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      final complete = controller.completeSession();
      expect(complete.success, isTrue);
      expect(complete.result, isNotNull);
    });
  });

  // ---------------------------------------------------------------------------
  // 7. Hint tracking
  // ---------------------------------------------------------------------------

  group('Hint tracking', () {
    test('hint accepted during active unanswered question', () {
      final controller = startDefault();
      final outcome = controller.requestHint();
      expect(outcome.accepted, isTrue);
      expect(controller.hintsSinceLastAttempt, 1);
      expect(controller.hintsUsed, 1);
    });

    test('multiple hints accumulate', () {
      final controller = startDefault();
      controller.requestHint();
      controller.requestHint();
      controller.requestHint();
      expect(controller.hintsSinceLastAttempt, 3);
      expect(controller.hintsUsed, 3);
    });

    test('hints reset after accepted answer submission', () {
      final controller = startDefault();
      controller.requestHint();
      controller.submitAnswer('opt_b');
      expect(controller.hintsSinceLastAttempt, 0);
      expect(controller.hintsUsed, 1);
    });

    test('hints rejected before session start', () {
      final controller = buildController();
      final outcome = controller.requestHint();
      expect(outcome.accepted, isFalse);
    });

    test('hints rejected after completion', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      controller.completeSession();
      final outcome = controller.requestHint();
      expect(outcome.accepted, isFalse);
    });

    test('hints rejected after question finalization', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      final outcome = controller.requestHint();
      expect(outcome.accepted, isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // 8. Progress and statistics
  // ---------------------------------------------------------------------------

  group('Progress and statistics', () {
    test('statistics reflect a mixed session', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
          buildQuestion(id: 'q3', order: 3),
          buildQuestion(id: 'q4', order: 4),
        ],
      );
      controller.requestHint();
      controller.submitAnswer('opt_a'); // q1 correct
      controller.advanceToNextQuestion();

      controller.submitAnswer('opt_b'); // q2 wrong
      controller.finalizeCurrentQuestionAsIncorrect();
      controller.advanceToNextQuestion();

      controller.submitAnswer('opt_b'); // q3 wrong
      controller.submitAnswer('opt_a'); // q3 correct
      controller.advanceToNextQuestion();

      controller.submitAnswer('opt_b'); // q4 wrong
      controller.submitAnswer('opt_c'); // q4 wrong
      controller.submitAnswer('opt_a'); // q4 correct

      expect(controller.totalQuestions, 4);
      expect(controller.correctAnswers, 3);
      expect(controller.wrongAnswers, 1);
      expect(controller.finalizedQuestions, 4);
      expect(controller.remainingQuestions, 0);
      expect(controller.totalAttempts, 7);
      expect(controller.hintsUsed, 1);
      expect(controller.score, 3);
      expect(controller.accuracy, 75.0);
      expect(controller.progressPercentage, 100.0);
    });

    test(
      'wrongAnswers counts finalized incorrect, not every wrong attempt',
      () {
        final controller = startDefault(
          questions: [
            buildQuestion(id: 'q1'),
            buildQuestion(id: 'q2', order: 2),
          ],
        );
        controller.submitAnswer('opt_b'); // q1 wrong #1
        controller.submitAnswer('opt_c'); // q1 wrong #2
        controller.submitAnswer('opt_a'); // q1 correct
        controller.advanceToNextQuestion();
        controller.submitAnswer('opt_b'); // q2 wrong
        controller.submitAnswer('opt_c'); // q2 wrong
        controller.finalizeCurrentQuestionAsIncorrect();
        expect(controller.totalAttempts, 5);
        expect(controller.correctAnswers, 1);
        expect(controller.wrongAnswers, 1);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // 9. Session completion
  // ---------------------------------------------------------------------------

  group('Session completion', () {
    test('cannot complete before all questions are finalized', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_a');
      final outcome = controller.completeSession();
      expect(outcome.success, isFalse);
    });

    test('can complete after every question is finalized', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      final outcome = controller.completeSession();
      expect(outcome.success, isTrue);
      expect(controller.status, GameSessionStatus.completed);
    });

    test('result fields accurately match session data', () {
      final clock = _FakeClock(baseTime);
      final controller = startDefault(now: clock.now);
      clock.advance(const Duration(seconds: 2));
      controller.requestHint();
      clock.advance(const Duration(seconds: 3));
      controller.submitAnswer('opt_a');
      clock.advance(const Duration(seconds: 1));
      final outcome = controller.completeSession();
      final result = outcome.result!;

      expect(result.id, 's1');
      expect(result.childId, 'c1');
      expect(result.levelId, 'lvl1');
      expect(result.totalQuestions, 1);
      expect(result.correctAnswers, 1);
      expect(result.wrongAnswers, 0);
      expect(result.score, 1);
      expect(result.accuracy, 100.0);
      expect(result.totalAttempts, 1);
      expect(result.hintsUsed, 1);
      expect(result.isCompleted, isTrue);
      expect(result.startedAt, baseTime);
      expect(result.completedAt, baseTime.add(const Duration(seconds: 6)));
      expect(result.isValid, isTrue);
    });

    test('accuracy is calculated correctly', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
          buildQuestion(id: 'q3', order: 3),
          buildQuestion(id: 'q4', order: 4),
        ],
      );
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      final result = controller.completeSession().result!;
      expect(result.accuracy, 75.0);
    });

    test('below passing percentage is completed but not passed', () {
      final controller = startDefault(
        level: buildLevel(passingPercentage: 100, totalQuestions: 2),
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      final result = controller.completeSession().result!;
      expect(result.isCompleted, isTrue);
      expect(result.isPassed, isFalse);
      expect(result.accuracy, 50.0);
    });

    test('at or above passing percentage is passed', () {
      final controller = startDefault(
        level: buildLevel(passingPercentage: 50, totalQuestions: 2),
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      final result = controller.completeSession().result!;
      expect(result.isPassed, isTrue);
      expect(result.accuracy, 50.0);
    });

    test('session status changes to completed', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      controller.completeSession();
      expect(controller.status, GameSessionStatus.completed);
      expect(controller.isCompleted, isTrue);
      expect(controller.isActive, isFalse);
      expect(controller.completedAt, isNotNull);
    });

    test('subsequent completion attempts are rejected', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      expect(controller.completeSession().success, isTrue);
      final second = controller.completeSession();
      expect(second.success, isFalse);
      expect(second.result, isNull);
    });

    test('answers and hints after completion are rejected', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      controller.completeSession();
      expect(
        controller.submitAnswer('opt_a').rejection,
        SubmitRejection.sessionCompleted,
      );
      expect(controller.requestHint().accepted, isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // 10. Star rewards
  // ---------------------------------------------------------------------------

  group('Star rewards', () {
    test('3 stars: passed and every question correct on first attempt', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_a');
      final result = controller.completeSession().result!;
      expect(result.starsEarned, 3);
    });

    test('2 stars: passed but at least one retry occurred', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_b'); // retry on q1
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_a');
      final result = controller.completeSession().result!;
      expect(result.starsEarned, 2);
    });

    test('1 star: completed but not passed', () {
      final controller = startDefault(
        level: buildLevel(passingPercentage: 100, totalQuestions: 2),
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      final result = controller.completeSession().result!;
      expect(result.starsEarned, 1);
    });
  });

  // ---------------------------------------------------------------------------
  // 11. Edge cases
  // ---------------------------------------------------------------------------

  group('Edge cases', () {
    test('one-question session works end to end', () {
      final controller = startDefault();
      controller.requestHint();
      controller.submitAnswer('opt_b');
      controller.submitAnswer('opt_a');
      final result = controller.completeSession().result!;
      expect(result.totalQuestions, 1);
      expect(result.correctAnswers, 1);
      expect(result.hintsUsed, 1);
      expect(result.totalAttempts, 2);
    });

    test('multiple questions complete in order', () {
      final controller = startDefault(
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
          buildQuestion(id: 'q3', order: 3),
        ],
      );
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_a');
      final result = controller.completeSession().result!;
      expect(result.correctAnswers, 3);
      expect(result.starsEarned, 3);
    });

    test('zero elapsed response time is recorded as 0', () {
      final controller = startDefault();
      controller.submitAnswer('opt_a');
      expect(controller.attempts.first.responseTimeMs, 0);
    });

    test('clock moving backwards never yields negative response time', () {
      DateTime t = baseTime;
      final controller = startDefault(now: () => t);
      t = t.subtract(const Duration(seconds: 10));
      controller.submitAnswer('opt_a');
      expect(controller.attempts.first.responseTimeMs, 0);
    });

    test('multiple hints then multiple attempts are attributed correctly', () {
      final controller = startDefault();
      controller.requestHint();
      controller.requestHint();
      controller.submitAnswer('opt_b');
      controller.requestHint();
      controller.submitAnswer('opt_c');
      controller.requestHint();
      controller.requestHint();
      controller.requestHint();
      controller.submitAnswer('opt_a');
      expect(controller.attempts[0].hintsUsed, 2);
      expect(controller.attempts[1].hintsUsed, 1);
      expect(controller.attempts[2].hintsUsed, 3);
      expect(controller.hintsUsed, 6);
    });

    test('question finalized incorrectly after several wrong attempts', () {
      final controller = startDefault();
      controller.submitAnswer('opt_b');
      controller.submitAnswer('opt_c');
      controller.submitAnswer('opt_b');
      controller.finalizeCurrentQuestionAsIncorrect();
      expect(controller.totalAttempts, 3);
      expect(controller.wrongAnswers, 1);
      expect(controller.correctAnswers, 0);
    });

    test(
      'mixture of correct and finalized incorrect produces valid result',
      () {
        final controller = startDefault(
          questions: [
            buildQuestion(id: 'q1'),
            buildQuestion(id: 'q2', order: 2),
            buildQuestion(id: 'q3', order: 3),
          ],
        );
        controller.submitAnswer('opt_a');
        controller.advanceToNextQuestion();
        controller.submitAnswer('opt_b');
        controller.finalizeCurrentQuestionAsIncorrect();
        controller.advanceToNextQuestion();
        controller.submitAnswer('opt_a');
        final result = controller.completeSession().result!;
        expect(result.isValid, isTrue);
        expect(result.correctAnswers, 2);
        expect(result.wrongAnswers, 1);
        expect(result.totalQuestions, 3);
      },
    );

    test('generated GameResult passes validate() for a mixed session', () {
      final controller = startDefault(
        level: buildLevel(passingPercentage: 80, totalQuestions: 2),
        questions: [
          buildQuestion(id: 'q1'),
          buildQuestion(id: 'q2', order: 2),
        ],
      );
      controller.requestHint();
      controller.submitAnswer('opt_b');
      controller.submitAnswer('opt_a');
      controller.advanceToNextQuestion();
      controller.submitAnswer('opt_c');
      controller.submitAnswer('opt_c');
      controller.finalizeCurrentQuestionAsIncorrect();
      final result = controller.completeSession().result!;
      expect(result.validate(), isEmpty);
      expect(result.isValid, isTrue);
    });
  });
}
