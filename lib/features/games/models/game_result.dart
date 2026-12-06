// lib/features/games/models/game_result.dart

/// Result of one completed or in-progress play session of a [GameLevel].
///
/// A child may play the same level multiple times; each session produces its
/// own [GameResult] record. Unlock and mastery decisions are owned by separate
/// services — this model only captures the raw session outcome.
///
/// Immutable. No Firebase or Flutter dependencies. Every [DateTime] is stored
/// as an ISO 8601 string in [toMap], so the model remains storage-backend
/// agnostic.
class GameResult {
  const GameResult({
    required this.id,
    required this.childId,
    required this.levelId,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.score,
    required this.accuracy,
    required this.totalAttempts,
    required this.hintsUsed,
    required this.starsEarned,
    required this.isCompleted,
    required this.isPassed,
    required this.startedAt,
    this.completedAt,
  });

  /// Unique identifier for this result record.
  final String id;

  /// Child profile this result belongs to.
  final String childId;

  /// Level this result was produced on.
  final String levelId;

  /// Number of questions the level contained for this session. Must be >= 0.
  final int totalQuestions;

  /// Number of correct answers. Must be >= 0 and <= [totalQuestions].
  final int correctAnswers;

  /// Number of wrong answers. Must be >= 0 and <= [totalQuestions].
  final int wrongAnswers;

  /// Score achieved in this session. Must be >= 0 and <= [totalQuestions].
  final int score;

  /// Accuracy percentage for this session, in the range 0.0 to 100.0.
  final double accuracy;

  /// Total answer attempts across the session. Must be >= 0.
  final int totalAttempts;

  /// Total hints used across the session. Must be >= 0.
  final int hintsUsed;

  /// Stars earned for this session. Must be >= 0.
  final int starsEarned;

  /// Whether the session was completed (all questions answered).
  final bool isCompleted;

  /// Whether the child passed the level in this session.
  ///
  /// Only meaningful when [isCompleted] is true. The model enforces the
  /// invariant that `isPassed == true` implies `isCompleted == true`.
  final bool isPassed;

  /// When the session started.
  final DateTime startedAt;

  /// When the session completed, or `null` if it is still in progress.
  final DateTime? completedAt;

  /// Serializes this result to a Firestore-friendly map.
  ///
  /// Dates are stored as ISO 8601 strings. The nullable [completedAt] is
  /// written as `null` when absent. Every field is always written so the
  /// schema is uniform across documents.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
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
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  /// Safely reconstructs a result from a Firestore map.
  ///
  /// Required string IDs, booleans, and dates are strictly validated and
  /// raise [FormatException] when missing or the wrong type. Numeric fields
  /// accept `int`, `double`, or `num` values; non-integral doubles are
  /// rejected for integer fields, and non-finite doubles (NaN, +∞, −∞) are
  /// rejected for [accuracy].
  factory GameResult.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final childId = map['childId'];
    final levelId = map['levelId'];
    final totalQuestionsRaw = map['totalQuestions'];
    final correctAnswersRaw = map['correctAnswers'];
    final wrongAnswersRaw = map['wrongAnswers'];
    final scoreRaw = map['score'];
    final accuracyRaw = map['accuracy'];
    final totalAttemptsRaw = map['totalAttempts'];
    final hintsUsedRaw = map['hintsUsed'];
    final starsEarnedRaw = map['starsEarned'];
    final isCompletedRaw = map['isCompleted'];
    final isPassedRaw = map['isPassed'];
    final startedAtRaw = map['startedAt'];
    final completedAtRaw = map['completedAt'];

    if (id is! String || id.isEmpty) {
      throw const FormatException(
        'GameResult.fromMap: "id" must be a non-empty string.',
      );
    }
    if (childId is! String || childId.isEmpty) {
      throw const FormatException(
        'GameResult.fromMap: "childId" must be a non-empty string.',
      );
    }
    if (levelId is! String || levelId.isEmpty) {
      throw const FormatException(
        'GameResult.fromMap: "levelId" must be a non-empty string.',
      );
    }
    if (isCompletedRaw is! bool) {
      throw const FormatException(
        'GameResult.fromMap: "isCompleted" must be a boolean.',
      );
    }
    if (isPassedRaw is! bool) {
      throw const FormatException(
        'GameResult.fromMap: "isPassed" must be a boolean.',
      );
    }

    final totalQuestions = _parseInt(totalQuestionsRaw);
    if (totalQuestions == null) {
      throw const FormatException(
        'GameResult.fromMap: "totalQuestions" must be an integer.',
      );
    }

    final correctAnswers = _parseInt(correctAnswersRaw);
    if (correctAnswers == null) {
      throw const FormatException(
        'GameResult.fromMap: "correctAnswers" must be an integer.',
      );
    }

    final wrongAnswers = _parseInt(wrongAnswersRaw);
    if (wrongAnswers == null) {
      throw const FormatException(
        'GameResult.fromMap: "wrongAnswers" must be an integer.',
      );
    }

    final score = _parseInt(scoreRaw);
    if (score == null) {
      throw const FormatException(
        'GameResult.fromMap: "score" must be an integer.',
      );
    }

    final totalAttempts = _parseInt(totalAttemptsRaw);
    if (totalAttempts == null) {
      throw const FormatException(
        'GameResult.fromMap: "totalAttempts" must be an integer.',
      );
    }

    final hintsUsed = _parseInt(hintsUsedRaw);
    if (hintsUsed == null) {
      throw const FormatException(
        'GameResult.fromMap: "hintsUsed" must be an integer.',
      );
    }

    final starsEarned = _parseInt(starsEarnedRaw);
    if (starsEarned == null) {
      throw const FormatException(
        'GameResult.fromMap: "starsEarned" must be an integer.',
      );
    }

    final accuracy = _parseDouble(accuracyRaw);
    if (accuracy == null) {
      throw const FormatException(
        'GameResult.fromMap: "accuracy" must be a number.',
      );
    }

    final startedAt = _parseRequiredDate(startedAtRaw, 'startedAt');
    final completedAt = _parseNullableDate(completedAtRaw);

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
      isCompleted: isCompletedRaw,
      isPassed: isPassedRaw,
      startedAt: startedAt,
      completedAt: completedAt,
    );
  }

  /// Parses an integer from a stored `int` or integral `num`.
  static int? _parseInt(Object? raw) {
    if (raw is int) return raw;

    if (raw is num && raw.isFinite && raw == raw.truncateToDouble()) {
      return raw.toInt();
    }

    return null;
  }

  /// Parses a finite double from a stored `num`. Returns `null` for
  /// non-numeric values and for non-finite doubles (NaN, +∞, −∞).
  static double? _parseDouble(Object? raw) {
    if (raw is! num) return null;

    final value = raw.toDouble();

    if (!value.isFinite) return null;

    return value;
  }

  /// Parses a required ISO 8601 date. Throws [FormatException] on failure.
  static DateTime _parseRequiredDate(Object? raw, String fieldName) {
    if (raw is! String) {
      throw FormatException(
        'GameResult.fromMap: "$fieldName" must be an ISO 8601 string.',
      );
    }

    final parsed = DateTime.tryParse(raw);

    if (parsed == null) {
      throw FormatException(
        'GameResult.fromMap: "$fieldName" is not a valid ISO 8601 string.',
      );
    }

    return parsed;
  }

  /// Parses an optional ISO 8601 date. Returns `null` when absent or malformed.
  static DateTime? _parseNullableDate(Object? raw) {
    if (raw is! String) return null;

    return DateTime.tryParse(raw);
  }

  /// Returns a [List] of human-readable problems with this result, or an empty
  /// list when the result is structurally valid.
  ///
  /// Checks performed:
  /// - [id], [childId], [levelId] are non-empty.
  /// - Counts, score, attempts, hints, stars are non-negative.
  /// - [accuracy] is finite and between 0 and 100 inclusive.
  /// - [correctAnswers] and [wrongAnswers] do not individually exceed
  ///   [totalQuestions].
  /// - `correctAnswers + wrongAnswers` does not exceed [totalQuestions].
  /// - [score] does not exceed [totalQuestions].
  /// - [isCompleted] implies [completedAt] is non-null.
  /// - [isPassed] implies [isCompleted] is true.
  List<String> validate() {
    final errors = <String>[];

    if (id.isEmpty) {
      errors.add('Result id must not be empty.');
    }

    if (childId.isEmpty) {
      errors.add('Child id must not be empty.');
    }

    if (levelId.isEmpty) {
      errors.add('Level id must not be empty.');
    }

    if (totalQuestions < 0) {
      errors.add('Total questions must not be negative.');
    }

    if (correctAnswers < 0) {
      errors.add('Correct answers must not be negative.');
    }

    if (wrongAnswers < 0) {
      errors.add('Wrong answers must not be negative.');
    }

    if (score < 0) {
      errors.add('Score must not be negative.');
    }

    if (score > totalQuestions) {
      errors.add('Score must not exceed total questions.');
    }

    if (totalAttempts < 0) {
      errors.add('Total attempts must not be negative.');
    }

    if (hintsUsed < 0) {
      errors.add('Hints used must not be negative.');
    }

    if (starsEarned < 0) {
      errors.add('Stars earned must not be negative.');
    }

    if (!accuracy.isFinite || accuracy < 0.0 || accuracy > 100.0) {
      errors.add('Accuracy must be finite and between 0 and 100 inclusive.');
    }

    if (correctAnswers > totalQuestions) {
      errors.add('Correct answers must not exceed total questions.');
    }

    if (wrongAnswers > totalQuestions) {
      errors.add('Wrong answers must not exceed total questions.');
    }

    if (correctAnswers + wrongAnswers > totalQuestions) {
      errors.add(
        'Correct and wrong answers together must not exceed total questions.',
      );
    }

    if (isCompleted && completedAt == null) {
      errors.add('Completed results must have a completion date.');
    }

    if (isPassed && !isCompleted) {
      errors.add('Passed results must also be completed.');
    }

    return errors;
  }

  /// Convenience predicate: `true` when [validate] reports no problems.
  bool get isValid => validate().isEmpty;

  @override
  String toString() =>
      'GameResult(id: $id, childId: $childId, levelId: $levelId, '
      'score: $score, accuracy: $accuracy, isCompleted: $isCompleted, '
      'isPassed: $isPassed)';
}
