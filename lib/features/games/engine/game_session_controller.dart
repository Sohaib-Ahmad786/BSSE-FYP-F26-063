// lib/features/games/engine/game_session_controller.dart

import 'package:toddl_ar/features/games/engine/answer_checker.dart';
import 'package:toddl_ar/features/games/models/game_attempt.dart';
import 'package:toddl_ar/features/games/models/game_level.dart';
import 'package:toddl_ar/features/games/models/game_question.dart';
import 'package:toddl_ar/features/games/models/game_result.dart';

/// Lifecycle status of a [GameSessionController].
enum GameSessionStatus {
  /// [GameSessionController.startSession] has not yet succeeded.
  notStarted,

  /// Session is running and can accept answers/hints.
  active,

  /// Session has been completed; further changes are rejected.
  completed,
}

/// Reasons [GameSessionController.startSession] can fail.
///
/// Returned inside [SessionStartOutcome] rather than thrown, so callers can
/// branch on failure without exception handling.
enum SessionStartFailure {
  emptySessionId,
  emptyChildId,
  emptyLevelId,
  emptyQuestionList,
  invalidLevel,
  invalidQuestion,
  questionLevelMismatch,
  duplicateQuestionId,

  /// [GameSessionController.startSession] was called on a controller that is
  /// already active or completed.
  alreadyStarted,
}

/// Outcome of [GameSessionController.startSession].
///
/// [success] true means the session is [GameSessionStatus.active]. [failure]
/// is non-null exactly when [success] is false.
class SessionStartOutcome {
  final bool success;
  final SessionStartFailure? failure;
  final String? errorMessage;

  const SessionStartOutcome._({
    required this.success,
    required this.failure,
    required this.errorMessage,
  });

  factory SessionStartOutcome.ok() => const SessionStartOutcome._(
    success: true,
    failure: null,
    errorMessage: null,
  );

  factory SessionStartOutcome.fail(
    SessionStartFailure failure,
    String message,
  ) => SessionStartOutcome._(
    success: false,
    failure: failure,
    errorMessage: message,
  );

  @override
  String toString() =>
      'SessionStartOutcome(success: $success, failure: $failure, '
      'errorMessage: $errorMessage)';
}

/// Reasons [GameSessionController.submitAnswer] can be rejected.
enum SubmitRejection {
  /// No active session.
  notActive,

  /// Session already completed.
  sessionCompleted,

  /// Selected option ID was empty / whitespace.
  emptySelection,

  /// Selected option ID does not belong to the current question.
  optionNotInQuestion,

  /// AnswerChecker reported the question itself as invalid.
  invalidQuestion,

  /// The current question has already been finalized (either answered
  /// correctly, or finalized as incorrect via
  /// [GameSessionController.finalizeCurrentQuestionAsIncorrect]). Further
  /// submissions for it are rejected. Call
  /// [GameSessionController.advanceToNextQuestion] instead.
  currentQuestionAlreadyCompleted,
}

/// Outcome of [GameSessionController.submitAnswer].
///
/// Successful submissions record a [GameAttempt]. On a correct answer the
/// current question is marked correct and finalized. On an incorrect answer
/// the question remains active for retries until the child either selects the
/// correct option or the UI calls
/// [GameSessionController.finalizeCurrentQuestionAsIncorrect]. In neither case
/// is the index advanced automatically — the UI calls
/// [GameSessionController.advanceToNextQuestion] after showing feedback.
class SubmitAnswerOutcome {
  /// True when the submission was accepted and a [GameAttempt] was recorded.
  final bool accepted;

  /// True only for accepted answers whose [AnswerCheckResult] was correct.
  final bool isCorrect;

  /// Rejection reason, present only when [accepted] is false.
  final SubmitRejection? rejection;

  /// Free-form error message, present only when [accepted] is false.
  final String? errorMessage;

  /// The AnswerChecker result, present only when [accepted] is true.
  final AnswerCheckResult? checkResult;

  /// The recorded attempt, present only when [accepted] is true.
  final GameAttempt? attempt;

  const SubmitAnswerOutcome._({
    required this.accepted,
    required this.isCorrect,
    required this.rejection,
    required this.errorMessage,
    required this.checkResult,
    required this.attempt,
  });

  factory SubmitAnswerOutcome.rejected(
    SubmitRejection reason,
    String message,
  ) => SubmitAnswerOutcome._(
    accepted: false,
    isCorrect: false,
    rejection: reason,
    errorMessage: message,
    checkResult: null,
    attempt: null,
  );

  factory SubmitAnswerOutcome.recorded({
    required bool isCorrect,
    required AnswerCheckResult checkResult,
    required GameAttempt attempt,
  }) => SubmitAnswerOutcome._(
    accepted: true,
    isCorrect: isCorrect,
    rejection: null,
    errorMessage: null,
    checkResult: checkResult,
    attempt: attempt,
  );

  @override
  String toString() =>
      'SubmitAnswerOutcome(accepted: $accepted, isCorrect: $isCorrect, '
      'rejection: $rejection, errorMessage: $errorMessage)';
}

/// Outcome of [GameSessionController.requestHint].
class HintOutcome {
  final bool accepted;
  final String? errorMessage;

  const HintOutcome._({required this.accepted, required this.errorMessage});

  factory HintOutcome.ok() =>
      const HintOutcome._(accepted: true, errorMessage: null);

  factory HintOutcome.rejected(String message) =>
      HintOutcome._(accepted: false, errorMessage: message);
}

/// Outcome of [GameSessionController.advanceToNextQuestion].
class NavigationOutcome {
  final bool advanced;
  final String? errorMessage;

  const NavigationOutcome._({
    required this.advanced,
    required this.errorMessage,
  });

  factory NavigationOutcome.ok() =>
      const NavigationOutcome._(advanced: true, errorMessage: null);

  factory NavigationOutcome.rejected(String message) =>
      NavigationOutcome._(advanced: false, errorMessage: message);
}

/// Outcome of [GameSessionController.completeSession].
class CompleteSessionOutcome {
  final bool success;
  final GameResult? result;
  final String? errorMessage;

  const CompleteSessionOutcome._({
    required this.success,
    required this.result,
    required this.errorMessage,
  });

  factory CompleteSessionOutcome.ok(GameResult result) =>
      CompleteSessionOutcome._(
        success: true,
        result: result,
        errorMessage: null,
      );

  factory CompleteSessionOutcome.rejected(String message) =>
      CompleteSessionOutcome._(
        success: false,
        result: null,
        errorMessage: message,
      );
}

/// Manages exactly one Alphabet Adventure game session.
///
/// Responsibilities (see task §17):
/// - hold the ordered question list, current index, and session status
/// - delegate correctness decisions to [AnswerChecker]
/// - record one [GameAttempt] per accepted submission
/// - track hints, timing, and aggregate stats
/// - produce a [GameResult] on completion
///
/// Not responsible for: UI, audio, Firestore, unlocking, multi-session state.
///
/// Determinism: all timestamps come from the injected `now` clock, so tests can
/// provide a controlled clock. No randomness, no timers, no I/O.
///
/// A question is considered **finalized** when either:
/// - it was answered correctly, or
/// - the UI called [finalizeCurrentQuestionAsIncorrect] after the child's
///   last wrong attempt (giving up on that question).
///
/// Only finalized questions count toward [finalizedQuestions]. All questions
/// must be finalized before [completeSession] succeeds. Retries are still
/// possible on a question until it is finalized.
///
/// Per-attempt accounting:
/// - [GameAttempt.responseTimeMs] measures the interval between the previous
///   accepted attempt (or the moment the question became active) and this
///   attempt, not the cumulative time since the question first appeared.
/// - [GameAttempt.hintsUsed] counts hints requested between the previous
///   accepted attempt and this attempt. [hintsUsed] on the controller remains
///   the cumulative total for the session.
class GameSessionController {
  /// Creates a controller. The session is not started until [startSession]
  /// succeeds. Pass a custom [now] clock for deterministic tests.
  GameSessionController({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  // ---------------------------------------------------------------------------
  // Dependencies
  // ---------------------------------------------------------------------------

  final DateTime Function() _now;
  static const AnswerChecker _checker = AnswerChecker();

  // ---------------------------------------------------------------------------
  // Session metadata (set by startSession)
  // ---------------------------------------------------------------------------

  String? _sessionId;
  String? _childId;
  String? _levelId;
  GameLevel? _level;
  DateTime? _startedAt;
  DateTime? _completedAt;

  // ---------------------------------------------------------------------------
  // Questions
  // ---------------------------------------------------------------------------

  List<GameQuestion> _questions = const <GameQuestion>[];
  int _currentQuestionIndex = 0;

  /// Indexes into [_questions] finalized with a correct answer.
  final Set<int> _correctQuestionIndexes = <int>{};

  /// Indexes into [_questions] finalized with an incorrect outcome (i.e. the
  /// child gave up after at least one wrong attempt).
  final Set<int> _incorrectQuestionIndexes = <int>{};

  // ---------------------------------------------------------------------------
  // Attempt bookkeeping
  // ---------------------------------------------------------------------------

  final List<GameAttempt> _attempts = <GameAttempt>[];

  /// Number of attempts so far per question index. Key = question index.
  final Map<int, int> _attemptNumberByQuestion = <int, int>{};

  /// Whether the first attempt for each question index was correct.
  /// Used to decide "first-try success" for star rules.
  final Map<int, bool> _firstAttemptCorrectByQuestion = <int, bool>{};

  // ---------------------------------------------------------------------------
  // Hints
  // ---------------------------------------------------------------------------

  /// Hints requested for the current question since the last accepted attempt.
  /// Reset to zero after each accepted attempt and when advancing to a new
  /// question. Copied into [GameAttempt.hintsUsed] for each accepted attempt.
  int _hintsSinceLastAttempt = 0;

  /// Cumulative hints requested across the whole session.
  int _totalHintsUsed = 0;

  // ---------------------------------------------------------------------------
  // Timing
  // ---------------------------------------------------------------------------

  /// Start of the current attempt's response-time window. Set when the
  /// question becomes active and reset after each accepted attempt.
  DateTime? _attemptWindowStartedAt;

  // ---------------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------------

  GameSessionStatus _status = GameSessionStatus.notStarted;

  // ---------------------------------------------------------------------------
  // Public getters
  // ---------------------------------------------------------------------------

  GameSessionStatus get status => _status;
  bool get isActive => _status == GameSessionStatus.active;
  bool get isCompleted => _status == GameSessionStatus.completed;

  String? get sessionId => _sessionId;
  String? get childId => _childId;
  String? get levelId => _levelId;
  DateTime? get startedAt => _startedAt;
  DateTime? get completedAt => _completedAt;

  int get totalQuestions => _questions.length;
  int get currentQuestionIndex => _currentQuestionIndex;
  int get currentQuestionNumber =>
      _questions.isEmpty ? 0 : _currentQuestionIndex + 1;

  /// Returns the current question, or `null` when no active session.
  GameQuestion? get currentQuestion {
    if (_status == GameSessionStatus.notStarted) return null;
    if (_questions.isEmpty) return null;
    if (_currentQuestionIndex < 0 ||
        _currentQuestionIndex >= _questions.length) {
      return null;
    }
    return _questions[_currentQuestionIndex];
  }

  /// Whether the current question has been finalized (correct or incorrect).
  bool get isCurrentQuestionCompleted =>
      _correctQuestionIndexes.contains(_currentQuestionIndex) ||
      _incorrectQuestionIndexes.contains(_currentQuestionIndex);

  /// Whether the current question was finalized with a correct answer.
  bool get isCurrentQuestionCorrect =>
      _correctQuestionIndexes.contains(_currentQuestionIndex);

  /// Whether the current question was finalized as incorrect.
  bool get isCurrentQuestionIncorrect =>
      _incorrectQuestionIndexes.contains(_currentQuestionIndex);

  /// Whether a next question exists after the current index.
  bool get hasNextQuestion => _currentQuestionIndex + 1 < _questions.length;

  /// Number of questions finalized with a correct answer.
  int get correctAnswers => _correctQuestionIndexes.length;

  /// Number of questions finalized with an incorrect outcome. Together with
  /// [correctAnswers] this never exceeds [totalQuestions], which keeps
  /// `GameResult.correctAnswers + wrongAnswers <= totalQuestions` satisfied.
  int get wrongAnswers => _incorrectQuestionIndexes.length;

  /// Number of finalized questions (correct or incorrect).
  int get finalizedQuestions =>
      _correctQuestionIndexes.length + _incorrectQuestionIndexes.length;

  /// Number of questions that have not yet been finalized.
  int get remainingQuestions => totalQuestions - finalizedQuestions;

  int get totalAttempts => _attempts.length;

  /// Cumulative hints requested across the whole session.
  int get hintsUsed => _totalHintsUsed;

  /// Hints requested for the current question since the last accepted attempt.
  /// This is the value that will be written into the next [GameAttempt].
  int get hintsSinceLastAttempt => _hintsSinceLastAttempt;

  /// Score = number of questions answered correctly (bounded by total).
  int get score => correctAnswers.clamp(0, totalQuestions).toInt();

  /// Accuracy = correct / total * 100, safe against zero-total division.
  double get accuracy {
    if (totalQuestions == 0) return 0.0;
    final value = (correctAnswers / totalQuestions) * 100.0;
    if (!value.isFinite) return 0.0;
    return value.clamp(0.0, 100.0).toDouble();
  }

  /// Progress = finalized questions / total * 100, safe against zero-total.
  double get progressPercentage {
    if (totalQuestions == 0) return 0.0;
    final value = (finalizedQuestions / totalQuestions) * 100.0;
    if (!value.isFinite) return 0.0;
    return value.clamp(0.0, 100.0).toDouble();
  }

  /// Immutable view of recorded attempts.
  List<GameAttempt> get attempts => List<GameAttempt>.unmodifiable(_attempts);

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Starts a new session. Must be called once before any other method.
  ///
  /// Validation performed:
  /// - [sessionId], [childId], [levelId] non-empty.
  /// - [level] valid (`level.validate()` empty) and `level.id == levelId`.
  /// - [questions] non-empty; each question valid; each question's `levelId`
  ///   equals [levelId]; question ids unique.
  ///
  /// On failure returns [SessionStartOutcome.fail] and leaves the controller
  /// in [GameSessionStatus.notStarted] with no attempts recorded.
  SessionStartOutcome startSession({
    required String sessionId,
    required String childId,
    required String levelId,
    required GameLevel level,
    required List<GameQuestion> questions,
  }) {
    if (_status != GameSessionStatus.notStarted) {
      return SessionStartOutcome.fail(
        SessionStartFailure.alreadyStarted,
        'A session is already started; create a new controller for a new session.',
      );
    }

    if (sessionId.trim().isEmpty) {
      return SessionStartOutcome.fail(
        SessionStartFailure.emptySessionId,
        'Session id must not be empty.',
      );
    }
    if (childId.trim().isEmpty) {
      return SessionStartOutcome.fail(
        SessionStartFailure.emptyChildId,
        'Child id must not be empty.',
      );
    }
    if (levelId.trim().isEmpty) {
      return SessionStartOutcome.fail(
        SessionStartFailure.emptyLevelId,
        'Level id must not be empty.',
      );
    }

    final levelErrors = level.validate();
    if (levelErrors.isNotEmpty) {
      return SessionStartOutcome.fail(
        SessionStartFailure.invalidLevel,
        'Level is invalid: ${levelErrors.join('; ')}',
      );
    }
    if (level.id != levelId) {
      return SessionStartOutcome.fail(
        SessionStartFailure.invalidLevel,
        'Level id mismatch: parameter "$levelId" vs level.id "${level.id}".',
      );
    }

    if (questions.isEmpty) {
      return SessionStartOutcome.fail(
        SessionStartFailure.emptyQuestionList,
        'Question list must not be empty.',
      );
    }

    final seenIds = <String>{};
    for (final q in questions) {
      final errs = q.validate();
      if (errs.isNotEmpty) {
        return SessionStartOutcome.fail(
          SessionStartFailure.invalidQuestion,
          'Question "${q.id}" is invalid: ${errs.join('; ')}',
        );
      }
      if (q.levelId != levelId) {
        return SessionStartOutcome.fail(
          SessionStartFailure.questionLevelMismatch,
          'Question "${q.id}" belongs to level "${q.levelId}", '
          'not to "$levelId".',
        );
      }
      if (!seenIds.add(q.id)) {
        return SessionStartOutcome.fail(
          SessionStartFailure.duplicateQuestionId,
          'Duplicate question id "${q.id}" in question list.',
        );
      }
    }

    _sessionId = sessionId;
    _childId = childId;
    _levelId = levelId;
    _level = level;
    _questions = List<GameQuestion>.unmodifiable(questions);
    _currentQuestionIndex = 0;
    _correctQuestionIndexes.clear();
    _incorrectQuestionIndexes.clear();
    _attempts.clear();
    _attemptNumberByQuestion.clear();
    _firstAttemptCorrectByQuestion.clear();
    _hintsSinceLastAttempt = 0;
    _totalHintsUsed = 0;
    _startedAt = _now();
    _completedAt = null;
    _attemptWindowStartedAt = _startedAt;
    _status = GameSessionStatus.active;

    return SessionStartOutcome.ok();
  }

  // ---------------------------------------------------------------------------
  // Answer submission
  // ---------------------------------------------------------------------------

  /// Submits [selectedOptionId] for the current question.
  ///
  /// On accepted submissions a [GameAttempt] is appended (correct or not).
  /// Incorrect answers leave the question active for retries.
  /// Correct answers finalize the question as correct.
  ///
  /// Per-attempt accounting:
  /// - `responseTimeMs` measures the interval between the previous accepted
  ///   attempt (or the moment the question became active) and this attempt.
  /// - `hintsUsed` measures hints requested since the previous accepted
  ///   attempt on this question. The session-wide [hintsUsed] counter is
  ///   maintained cumulatively.
  ///
  /// Once the current question is finalized (correct or incorrect), further
  /// submissions for it are rejected with
  /// [SubmitRejection.currentQuestionAlreadyCompleted]. The UI calls
  /// [advanceToNextQuestion] after showing feedback.
  SubmitAnswerOutcome submitAnswer(String selectedOptionId) {
    if (_status == GameSessionStatus.notStarted) {
      return SubmitAnswerOutcome.rejected(
        SubmitRejection.notActive,
        'Session has not been started.',
      );
    }
    if (_status == GameSessionStatus.completed) {
      return SubmitAnswerOutcome.rejected(
        SubmitRejection.sessionCompleted,
        'Session is already completed.',
      );
    }

    final question = currentQuestion;
    if (question == null) {
      return SubmitAnswerOutcome.rejected(
        SubmitRejection.notActive,
        'No current question is available.',
      );
    }

    if (isCurrentQuestionCompleted) {
      return SubmitAnswerOutcome.rejected(
        SubmitRejection.currentQuestionAlreadyCompleted,
        'The current question has already been finalized; '
        'call advanceToNextQuestion() to proceed.',
      );
    }

    if (selectedOptionId.trim().isEmpty) {
      return SubmitAnswerOutcome.rejected(
        SubmitRejection.emptySelection,
        'Selected option ID must not be empty.',
      );
    }

    final belongs = question.options.any(
      (option) => option.id == selectedOptionId,
    );
    if (!belongs) {
      return SubmitAnswerOutcome.rejected(
        SubmitRejection.optionNotInQuestion,
        'Selected option "$selectedOptionId" does not belong to the current question.',
      );
    }

    final check = _checker.checkAnswer(
      question: question,
      selectedOptionId: selectedOptionId,
    );

    if (check.status == AnswerCheckStatus.invalidQuestion) {
      return SubmitAnswerOutcome.rejected(
        SubmitRejection.invalidQuestion,
        check.errorMessage ?? 'Question is invalid.',
      );
    }

    final int attemptNumber =
        (_attemptNumberByQuestion[_currentQuestionIndex] ?? 0) + 1;
    final int hintsForThisAttempt = _hintsSinceLastAttempt;

    // Use a single timestamp for both responseTimeMs and attemptedAt so the
    // two are internally consistent.
    final DateTime attemptedAt = _now();
    final int? responseTimeMs = _elapsedMsSinceAttemptWindowStart(attemptedAt);

    final attempt = GameAttempt(
      id: _buildAttemptId(attemptNumber),
      childId: _childId!,
      levelId: _levelId!,
      questionId: question.id,
      selectedOptionId: selectedOptionId,
      isCorrect: check.isCorrect,
      attemptNumber: attemptNumber,
      hintsUsed: hintsForThisAttempt,
      responseTimeMs: responseTimeMs,
      attemptedAt: attemptedAt,
    );

    _attempts.add(attempt);
    _attemptNumberByQuestion[_currentQuestionIndex] = attemptNumber;

    if (attemptNumber == 1) {
      _firstAttemptCorrectByQuestion[_currentQuestionIndex] = check.isCorrect;
    }

    if (check.isCorrect) {
      _correctQuestionIndexes.add(_currentQuestionIndex);
    }

    // Reset per-attempt trackers for the next attempt / question.
    _hintsSinceLastAttempt = 0;
    _attemptWindowStartedAt = attemptedAt;

    return SubmitAnswerOutcome.recorded(
      isCorrect: check.isCorrect,
      checkResult: check,
      attempt: attempt,
    );
  }

  /// Finalizes the current question as incorrect (the child gave up after at
  /// least one wrong attempt). Once finalized, further answer submissions and
  /// hint requests for this question are rejected; the UI calls
  /// [advanceToNextQuestion] to continue.
  ///
  /// Requires:
  /// - session active,
  /// - current question exists,
  /// - at least one incorrect [GameAttempt] already recorded for this
  ///   question, and
  /// - the question not already finalized.
  ///
  /// Returns [NavigationOutcome] so callers use one consistent result shape.
  NavigationOutcome finalizeCurrentQuestionAsIncorrect() {
    if (_status == GameSessionStatus.notStarted) {
      return NavigationOutcome.rejected('Session has not been started.');
    }
    if (_status == GameSessionStatus.completed) {
      return NavigationOutcome.rejected('Session is already completed.');
    }
    if (currentQuestion == null) {
      return NavigationOutcome.rejected('No current question is available.');
    }
    if (isCurrentQuestionCompleted) {
      return NavigationOutcome.rejected(
        'The current question has already been finalized.',
      );
    }

    final hasWrongAttempt = _attempts.any(
      (a) =>
          a.questionId == currentQuestion!.id &&
          a.attemptNumber >= 1 &&
          !a.isCorrect,
    );
    if (!hasWrongAttempt) {
      return NavigationOutcome.rejected(
        'Cannot finalize as incorrect without at least one incorrect attempt.',
      );
    }

    _incorrectQuestionIndexes.add(_currentQuestionIndex);
    return NavigationOutcome.ok();
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  /// Advances to the next question after the current one has been finalized
  /// (correct or incorrect). Does **not** auto-advance — the UI must call this
  /// explicitly after showing feedback.
  NavigationOutcome advanceToNextQuestion() {
    if (_status == GameSessionStatus.notStarted) {
      return NavigationOutcome.rejected('Session has not been started.');
    }
    if (_status == GameSessionStatus.completed) {
      return NavigationOutcome.rejected('Session is already completed.');
    }
    if (!isCurrentQuestionCompleted) {
      return NavigationOutcome.rejected(
        'The current question must be finalized before advancing.',
      );
    }
    if (!hasNextQuestion) {
      return NavigationOutcome.rejected('Already at the last question.');
    }

    _currentQuestionIndex += 1;
    _hintsSinceLastAttempt = 0;
    _attemptWindowStartedAt = _now();
    return NavigationOutcome.ok();
  }

  // ---------------------------------------------------------------------------
  // Hints
  // ---------------------------------------------------------------------------

  /// Records that the child requested one hint for the current question.
  ///
  /// Increments both the per-attempt counter (used as
  /// [GameAttempt.hintsUsed] for the next accepted attempt) and the
  /// session-wide total counter. Rejected when the session is not active,
  /// when no current question is available, or when the current question has
  /// already been finalized. Hint counters are not modified in any rejected
  /// case.
  HintOutcome requestHint() {
    if (_status == GameSessionStatus.notStarted) {
      return HintOutcome.rejected('Session has not been started.');
    }
    if (_status == GameSessionStatus.completed) {
      return HintOutcome.rejected('Session is already completed.');
    }
    if (currentQuestion == null) {
      return HintOutcome.rejected('No current question is available.');
    }
    if (isCurrentQuestionCompleted) {
      return HintOutcome.rejected(
        'The current question has already been finalized; '
        'hints are no longer available.',
      );
    }

    _hintsSinceLastAttempt += 1;
    _totalHintsUsed += 1;
    return HintOutcome.ok();
  }

  // ---------------------------------------------------------------------------
  // Completion
  // ---------------------------------------------------------------------------

  /// Completes the session iff every question has been finalized, either as
  /// correct or as incorrect (via [finalizeCurrentQuestionAsIncorrect]).
  ///
  /// Produces and returns a [GameResult] built from the actual session data.
  /// Safe to call more than once: subsequent calls are rejected.
  ///
  /// Passing is decided by [GameLevel.passingPercentage] against [accuracy],
  /// so a completed-but-failed session is possible and produces a valid
  /// [GameResult].
  CompleteSessionOutcome completeSession() {
    if (_status == GameSessionStatus.notStarted) {
      return CompleteSessionOutcome.rejected('Session has not been started.');
    }
    if (_status == GameSessionStatus.completed) {
      return CompleteSessionOutcome.rejected('Session is already completed.');
    }
    if (finalizedQuestions != totalQuestions) {
      return CompleteSessionOutcome.rejected(
        'Cannot complete session: $finalizedQuestions of '
        '$totalQuestions questions finalized '
        '($correctAnswers correct, $wrongAnswers incorrect).',
      );
    }

    _completedAt = _now();
    _status = GameSessionStatus.completed;

    final level = _level!;
    final accuracyValue = accuracy;
    final isPassed = accuracyValue >= level.passingPercentage;
    final stars = _computeStarsEarned(isPassed: isPassed);

    final result = GameResult(
      id: _sessionId!,
      childId: _childId!,
      levelId: _levelId!,
      totalQuestions: totalQuestions,
      correctAnswers: correctAnswers,
      wrongAnswers: wrongAnswers,
      score: score,
      accuracy: accuracyValue,
      totalAttempts: totalAttempts,
      hintsUsed: hintsUsed,
      starsEarned: stars,
      isCompleted: true,
      isPassed: isPassed,
      startedAt: _startedAt!,
      completedAt: _completedAt,
    );

    assert(
      result.validate().isEmpty,
      'GameResult produced by GameSessionController is invalid: '
      '${result.validate().join('; ')}',
    );

    return CompleteSessionOutcome.ok(result);
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  /// Returns the milliseconds elapsed between [_attemptWindowStartedAt] and
  /// [attemptedAt]. Returns `null` when the window start is unknown, and
  /// clamps negative deltas to `0` so `GameAttempt.responseTimeMs` stays
  /// non-negative.
  int? _elapsedMsSinceAttemptWindowStart(DateTime attemptedAt) {
    final startedAt = _attemptWindowStartedAt;
    if (startedAt == null) return null;
    final delta = attemptedAt.difference(startedAt).inMilliseconds;
    if (delta < 0) return 0;
    return delta;
  }

  String _buildAttemptId(int attemptNumber) {
    // Deterministic, human-readable ID. No randomness, no external deps.
    return '${_sessionId}_${_questions[_currentQuestionIndex].id}_$attemptNumber';
  }

  /// Minimal, documented star rule.
  ///
  /// No project-wide star policy exists in the supplied models, so this method
  /// implements a simple, deterministic default that is reachable for every
  /// completed session:
  ///
  /// - 3 stars: passed AND every question answered correctly on first attempt.
  /// - 2 stars: passed, but at least one retry happened somewhere.
  /// - 1 star:  session completed but not passed.
  /// - 0 stars: reserved for defensive use only; [completeSession] requires
  ///   every question to be finalized, so a completed session always yields
  ///   at least 1 star.
  ///
  /// Replace only this method when a dedicated RewardService is introduced.
  int _computeStarsEarned({required bool isPassed}) {
    if (!isPassed) {
      return 1;
    }
    final allFirstTry = _questions.asMap().entries.every(
      (e) => _firstAttemptCorrectByQuestion[e.key] == true,
    );
    return allFirstTry ? 3 : 2;
  }
}
