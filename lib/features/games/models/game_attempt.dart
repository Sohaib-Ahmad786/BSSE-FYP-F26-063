// lib/features/games/models/game_attempt.dart

/// One recorded answer attempt for a [GameQuestion] within a [GameLevel].
///
/// A single question may have multiple attempts for the same child — every
/// wrong answer is recorded here without restarting the level. Records are
/// intended for the parent progress dashboard, so the model is immutable,
/// self-contained, and Firestore-serializable via plain Dart types.
///
/// No Firebase or Flutter dependencies are used. [attemptedAt] is serialized
/// as an ISO 8601 string so the model stays storage-backend agnostic.
class GameAttempt {
  const GameAttempt({
    required this.id,
    required this.childId,
    required this.levelId,
    required this.questionId,
    required this.selectedOptionId,
    required this.isCorrect,
    required this.attemptNumber,
    this.hintsUsed = 0,
    this.responseTimeMs,
    required this.attemptedAt,
  });

  /// Unique identifier for this attempt record.
  final String id;

  /// Child profile ID the attempt belongs to.
  final String childId;

  /// Game level ID the question belongs to.
  final String levelId;

  /// Question ID this attempt answers.
  final String questionId;

  /// ID of the answer option the child selected, or `null` when no option
  /// was selected (e.g. the attempt timed out).
  final String? selectedOptionId;

  /// Whether the selected answer was correct.
  final bool isCorrect;

  /// 1-based attempt counter for the same [questionId] within the same
  /// child/level session. Must be positive.
  final int attemptNumber;

  /// Number of hints used before submitting this attempt. Must be >= 0.
  final int hintsUsed;

  /// Time taken to answer in milliseconds, or `null` when not measured.
  /// When provided, must be >= 0.
  final int? responseTimeMs;

  /// When the attempt occurred. Serialized as an ISO 8601 string.
  final DateTime attemptedAt;

  /// Serializes this attempt to a Firestore-friendly map.
  ///
  /// [attemptedAt] is written as an ISO 8601 string so the model remains
  /// independent of any Firebase-specific timestamp type.
  Map<String, dynamic> toMap() {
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
      'attemptedAt': attemptedAt.toIso8601String(),
    };
  }

  /// Safely reconstructs an attempt from a Firestore map.
  ///
  /// Required fields are strictly validated; a missing or wrong-typed required
  /// field raises [FormatException] rather than silently producing a broken
  /// record. Numeric fields accept both `int` and `num` values so a stored
  /// `double` (e.g. from an older client) still loads. Optional fields default
  /// to safe values when absent or malformed.
  factory GameAttempt.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final childId = map['childId'];
    final levelId = map['levelId'];
    final questionId = map['questionId'];
    final selectedOptionIdRaw = map['selectedOptionId'];
    final isCorrectRaw = map['isCorrect'];
    final attemptNumberRaw = map['attemptNumber'];
    final hintsUsedRaw = map['hintsUsed'];
    final responseTimeMsRaw = map['responseTimeMs'];
    final attemptedAtRaw = map['attemptedAt'];

    if (id is! String || id.isEmpty) {
      throw const FormatException(
        'GameAttempt.fromMap: "id" must be a non-empty string.',
      );
    }
    if (childId is! String || childId.isEmpty) {
      throw const FormatException(
        'GameAttempt.fromMap: "childId" must be a non-empty string.',
      );
    }
    if (levelId is! String || levelId.isEmpty) {
      throw const FormatException(
        'GameAttempt.fromMap: "levelId" must be a non-empty string.',
      );
    }
    if (questionId is! String || questionId.isEmpty) {
      throw const FormatException(
        'GameAttempt.fromMap: "questionId" must be a non-empty string.',
      );
    }
    if (isCorrectRaw is! bool) {
      throw const FormatException(
        'GameAttempt.fromMap: "isCorrect" must be a boolean.',
      );
    }

    final attemptNumber = _parseInt(attemptNumberRaw);
    if (attemptNumber == null) {
      throw const FormatException(
        'GameAttempt.fromMap: "attemptNumber" must be an integer.',
      );
    }

    // Optional fields: coerce wrong types to null / defaults.
    final selectedOptionId = selectedOptionIdRaw is String
        ? selectedOptionIdRaw
        : null;

    final hintsUsed = hintsUsedRaw == null ? 0 : (_parseInt(hintsUsedRaw) ?? 0);

    final responseTimeMs = responseTimeMsRaw == null
        ? null
        : _parseInt(responseTimeMsRaw);

    if (attemptedAtRaw is! String) {
      throw const FormatException(
        'GameAttempt.fromMap: "attemptedAt" must be an ISO 8601 string.',
      );
    }
    final attemptedAt = DateTime.tryParse(attemptedAtRaw);
    if (attemptedAt == null) {
      throw const FormatException(
        'GameAttempt.fromMap: "attemptedAt" is not a valid ISO 8601 string.',
      );
    }

    return GameAttempt(
      id: id,
      childId: childId,
      levelId: levelId,
      questionId: questionId,
      selectedOptionId: selectedOptionId,
      isCorrect: isCorrectRaw,
      attemptNumber: attemptNumber,
      hintsUsed: hintsUsed,
      responseTimeMs: responseTimeMs,
      attemptedAt: attemptedAt,
    );
  }

  /// Parses an `int` or `num` from a stored value, returning `null` otherwise.
  ///
  /// Accepts integral `double` values (e.g. `3.0`) so documents written by
  /// older clients with floating-point numbers still load. Rejects
  /// non-integral doubles, so `3.7` does not silently become `3`.
  static int? _parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) {
      if (raw.isFinite && raw == raw.truncateToDouble()) {
        return raw.toInt();
      }
      return null;
    }
    return null;
  }

  /// Returns a [List] of human-readable problems with this attempt, or an
  /// empty list when the attempt is structurally valid.
  ///
  /// Checks performed:
  /// - [id] is non-empty.
  /// - [childId] is non-empty.
  /// - [levelId] is non-empty.
  /// - [questionId] is non-empty.
  /// - [selectedOptionId], when non-null, is non-empty.
  /// - [attemptNumber] is positive.
  /// - [hintsUsed] is non-negative.
  /// - [responseTimeMs], when non-null, is non-negative.
  List<String> validate() {
    final errors = <String>[];

    if (id.isEmpty) {
      errors.add('Attempt id must not be empty.');
    }
    if (childId.isEmpty) {
      errors.add('Child id must not be empty.');
    }
    if (levelId.isEmpty) {
      errors.add('Level id must not be empty.');
    }
    if (questionId.isEmpty) {
      errors.add('Question id must not be empty.');
    }
    final selected = selectedOptionId;
    if (selected != null && selected.isEmpty) {
      errors.add('Selected option id must not be empty when provided.');
    }
    if (attemptNumber <= 0) {
      errors.add('Attempt number must be positive.');
    }
    if (hintsUsed < 0) {
      errors.add('Hints used must not be negative.');
    }
    final response = responseTimeMs;
    if (response != null && response < 0) {
      errors.add('Response time must not be negative when provided.');
    }

    return errors;
  }

  /// Convenience predicate: `true` when [validate] reports no problems.
  bool get isValid => validate().isEmpty;

  @override
  String toString() =>
      'GameAttempt(id: $id, childId: $childId, levelId: $levelId, '
      'questionId: $questionId, isCorrect: $isCorrect, '
      'attemptNumber: $attemptNumber)';
}
