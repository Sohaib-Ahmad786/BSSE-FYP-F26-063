import 'package:toddl_ar/features/games/models/game_question.dart';

/// The outcome status of an answer check.
enum AnswerCheckStatus {
  /// The selected option matched the question's correct option.
  correct,

  /// The selected option was valid but did not match the correct option.
  incorrect,

  /// The question itself was structurally invalid; no comparison performed.
  invalidQuestion,

  /// The selected option ID was empty, blank, or not found in the question.
  invalidSelection,
}

/// Immutable result of checking a selected answer against a question.
///
/// Instances are only created through the named factory constructors, which
/// guarantee that [status], [isCorrect], and [isValid] stay consistent.
class AnswerCheckResult {
  /// The outcome of the check.
  final AnswerCheckStatus status;

  /// The option ID that was supplied by the caller.
  final String selectedOptionId;

  /// The question's correct option ID, or an empty string when unavailable.
  final String correctOptionId;

  /// True only when [status] is [AnswerCheckStatus.correct].
  final bool isCorrect;

  /// True when the question and selection were valid enough to evaluate.
  final bool isValid;

  /// Human-readable English message, or null for normal correct/incorrect.
  final String? errorMessage;

  const AnswerCheckResult._({
    required this.status,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.isCorrect,
    required this.isValid,
    required this.errorMessage,
  });

  /// Creates a result for a correct answer.
  factory AnswerCheckResult.correct({
    required String selectedOptionId,
    required String correctOptionId,
  }) {
    return AnswerCheckResult._(
      status: AnswerCheckStatus.correct,
      selectedOptionId: selectedOptionId,
      correctOptionId: correctOptionId,
      isCorrect: true,
      isValid: true,
      errorMessage: null,
    );
  }

  /// Creates a result for an incorrect but valid answer.
  factory AnswerCheckResult.incorrect({
    required String selectedOptionId,
    required String correctOptionId,
  }) {
    return AnswerCheckResult._(
      status: AnswerCheckStatus.incorrect,
      selectedOptionId: selectedOptionId,
      correctOptionId: correctOptionId,
      isCorrect: false,
      isValid: true,
      errorMessage: null,
    );
  }

  /// Creates a result for a structurally invalid question.
  factory AnswerCheckResult.invalidQuestion({
    required String selectedOptionId,
    required String correctOptionId,
    required String errorMessage,
  }) {
    return AnswerCheckResult._(
      status: AnswerCheckStatus.invalidQuestion,
      selectedOptionId: selectedOptionId,
      correctOptionId: correctOptionId,
      isCorrect: false,
      isValid: false,
      errorMessage: errorMessage,
    );
  }

  /// Creates a result for an invalid or unusable selection.
  factory AnswerCheckResult.invalidSelection({
    required String selectedOptionId,
    required String correctOptionId,
    required String errorMessage,
  }) {
    return AnswerCheckResult._(
      status: AnswerCheckStatus.invalidSelection,
      selectedOptionId: selectedOptionId,
      correctOptionId: correctOptionId,
      isCorrect: false,
      isValid: false,
      errorMessage: errorMessage,
    );
  }

  @override
  String toString() {
    return 'AnswerCheckResult('
        'status: $status, '
        'selectedOptionId: $selectedOptionId, '
        'correctOptionId: $correctOptionId, '
        'isCorrect: $isCorrect, '
        'isValid: $isValid, '
        'errorMessage: $errorMessage'
        ')';
  }
}

/// Checks whether a child's selected answer is correct for a given question.
///
/// The single source of truth for correctness is
/// [GameQuestion.correctOptionId]. Labels, images, letters, and option
/// positions are never used to determine correctness.
///
/// The checker is stateless, deterministic, and free of Flutter, Firebase,
/// and network dependencies.
class AnswerChecker {
  const AnswerChecker();

  /// Evaluates [selectedOptionId] against [question].
  ///
  /// Returns an [AnswerCheckResult] describing the outcome. The original
  /// [question] is never modified.
  AnswerCheckResult checkAnswer({
    required GameQuestion question,
    required String selectedOptionId,
  }) {
    final List<String> questionErrors = question.validate();
    if (questionErrors.isNotEmpty) {
      return AnswerCheckResult.invalidQuestion(
        selectedOptionId: selectedOptionId,
        correctOptionId: question.correctOptionId,
        errorMessage: 'Invalid question: ${questionErrors.join('; ')}',
      );
    }

    if (selectedOptionId.trim().isEmpty) {
      return AnswerCheckResult.invalidSelection(
        selectedOptionId: selectedOptionId,
        correctOptionId: question.correctOptionId,
        errorMessage: 'Selected option ID must not be empty or blank.',
      );
    }

    final bool selectionExists = question.options.any(
          (option) => option.id == selectedOptionId,
    );
    if (!selectionExists) {
      return AnswerCheckResult.invalidSelection(
        selectedOptionId: selectedOptionId,
        correctOptionId: question.correctOptionId,
        errorMessage:
        'Selected option ID "$selectedOptionId" does not exist in the question options.',
      );
    }

    if (question.correctOptionId == selectedOptionId) {
      return AnswerCheckResult.correct(
        selectedOptionId: selectedOptionId,
        correctOptionId: question.correctOptionId,
      );
    }

    return AnswerCheckResult.incorrect(
      selectedOptionId: selectedOptionId,
      correctOptionId: question.correctOptionId,
    );
  }
}