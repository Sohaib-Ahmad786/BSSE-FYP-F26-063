// lib/features/games/models/level_progress.dart

/// Per-child progress for one [GameLevel] in Alphabet Adventure.
///
/// A level unlock decision, mastery calculation, or best-score aggregation is
/// owned by a separate service. This model only stores the *state* the service
/// persists and reads back, and never computes unlock logic itself.
///
/// Immutable. No Firebase or Flutter dependencies. Every [DateTime] is stored
/// as an ISO 8601 string in [toMap], so the model remains storage-backend
/// agnostic.
class LevelProgress {
  const LevelProgress({
    required this.id,
    required this.childId,
    required this.levelId,
    this.isUnlocked = false,
    this.isCompleted = false,
    this.isMastered = false,
    this.bestScore = 0,
    this.totalQuestions = 0,
    this.correctAnswers = 0,
    this.totalAttempts = 0,
    this.hintsUsed = 0,
    this.bestAccuracy = 0.0,
    this.starsEarned = 0,
    this.completedAt,
    this.lastPlayedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Unique identifier for this progress record.
  final String id;

  /// Child profile this progress belongs to.
  final String childId;

  /// Game level this progress describes.
  final String levelId;

  /// Whether the level is currently available to play.
  ///
  /// The actual unlock *decision* lives in a service; this flag is the
  /// persisted outcome.
  final bool isUnlocked;

  /// Whether the child finished the level at least once.
  final bool isCompleted;

  /// Whether the child reached the level's required mastery score.
  final bool isMastered;

  /// Best score achieved on this level. Must be >= 0.
  final int bestScore;

  /// Total questions in the level. Must be >= 0.
  final int totalQuestions;

  /// Number of correct answers recorded for the best run. Must be >= 0 and,
  /// when [totalQuestions] > 0, must not exceed [totalQuestions].
  final int correctAnswers;

  /// Total answer attempts recorded. Must be >= 0.
  final int totalAttempts;

  /// Total hints used on this level. Must be >= 0.
  final int hintsUsed;

  /// Best accuracy percentage, in the range 0.0 to 100.0 inclusive.
  final double bestAccuracy;

  /// Stars earned for this level. Must be >= 0.
  final int starsEarned;

  /// When the level was first completed, or `null` if never completed.
  final DateTime? completedAt;

  /// When the level was last played, or `null` if never played.
  final DateTime? lastPlayedAt;

  /// When this progress record was first created.
  final DateTime createdAt;

  /// When this progress record was last updated.
  final DateTime updatedAt;

  /// Serializes this record to a Firestore-friendly map.
  ///
  /// Dates are stored as ISO 8601 strings. Nullable dates are written as
  /// `null`. Every optional/default field is always written so the schema is
  /// uniform across documents.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'childId': childId,
      'levelId': levelId,
      'isUnlocked': isUnlocked,
      'isCompleted': isCompleted,
      'isMastered': isMastered,
      'bestScore': bestScore,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'totalAttempts': totalAttempts,
      'hintsUsed': hintsUsed,
      'bestAccuracy': bestAccuracy,
      'starsEarned': starsEarned,
      'completedAt': completedAt?.toIso8601String(),
      'lastPlayedAt': lastPlayedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Safely reconstructs a progress record from a Firestore map.
  ///
  /// Required string IDs and booleans are strictly validated and raise
  /// [FormatException] when missing or the wrong type. Numeric fields accept
  /// `int`, `double`, or `num` values; non-integral doubles are rejected for
  /// integer fields. Date fields must be ISO 8601 strings; nullable dates
  /// accept `null`.
  factory LevelProgress.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final childId = map['childId'];
    final levelId = map['levelId'];
    final isUnlockedRaw = map['isUnlocked'];
    final isCompletedRaw = map['isCompleted'];
    final isMasteredRaw = map['isMastered'];
    final bestScoreRaw = map['bestScore'];
    final totalQuestionsRaw = map['totalQuestions'];
    final correctAnswersRaw = map['correctAnswers'];
    final totalAttemptsRaw = map['totalAttempts'];
    final hintsUsedRaw = map['hintsUsed'];
    final bestAccuracyRaw = map['bestAccuracy'];
    final starsEarnedRaw = map['starsEarned'];
    final completedAtRaw = map['completedAt'];
    final lastPlayedAtRaw = map['lastPlayedAt'];
    final createdAtRaw = map['createdAt'];
    final updatedAtRaw = map['updatedAt'];

    if (id is! String || id.isEmpty) {
      throw const FormatException(
        'LevelProgress.fromMap: "id" must be a non-empty string.',
      );
    }
    if (childId is! String || childId.isEmpty) {
      throw const FormatException(
        'LevelProgress.fromMap: "childId" must be a non-empty string.',
      );
    }
    if (levelId is! String || levelId.isEmpty) {
      throw const FormatException(
        'LevelProgress.fromMap: "levelId" must be a non-empty string.',
      );
    }
    if (isUnlockedRaw is! bool) {
      throw const FormatException(
        'LevelProgress.fromMap: "isUnlocked" must be a boolean.',
      );
    }
    if (isCompletedRaw is! bool) {
      throw const FormatException(
        'LevelProgress.fromMap: "isCompleted" must be a boolean.',
      );
    }
    if (isMasteredRaw is! bool) {
      throw const FormatException(
        'LevelProgress.fromMap: "isMastered" must be a boolean.',
      );
    }

    final bestScore = _parseInt(bestScoreRaw) ?? 0;
    final totalQuestions = _parseInt(totalQuestionsRaw) ?? 0;
    final correctAnswers = _parseInt(correctAnswersRaw) ?? 0;
    final totalAttempts = _parseInt(totalAttemptsRaw) ?? 0;
    final hintsUsed = _parseInt(hintsUsedRaw) ?? 0;
    final bestAccuracy = _parseDouble(bestAccuracyRaw) ?? 0.0;
    final starsEarned = _parseInt(starsEarnedRaw) ?? 0;

    final completedAt = _parseNullableDate(completedAtRaw);
    final lastPlayedAt = _parseNullableDate(lastPlayedAtRaw);
    final createdAt = _parseRequiredDate(createdAtRaw, 'createdAt');
    final updatedAt = _parseRequiredDate(updatedAtRaw, 'updatedAt');

    return LevelProgress(
      id: id,
      childId: childId,
      levelId: levelId,
      isUnlocked: isUnlockedRaw,
      isCompleted: isCompletedRaw,
      isMastered: isMasteredRaw,
      bestScore: bestScore,
      totalQuestions: totalQuestions,
      correctAnswers: correctAnswers,
      totalAttempts: totalAttempts,
      hintsUsed: hintsUsed,
      bestAccuracy: bestAccuracy,
      starsEarned: starsEarned,
      completedAt: completedAt,
      lastPlayedAt: lastPlayedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Parses an integer from a stored `int` or integral `num`.
  /// Returns `null` when the value is missing, non-numeric, or non-integral.
  static int? _parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num && raw.isFinite && raw == raw.truncateToDouble()) {
      return raw.toInt();
    }
    return null;
  }

  /// Parses a double from a stored `num`. Returns `null` for non-numeric.
  static double? _parseDouble(Object? raw) {
    if (raw is num && raw.isFinite) {
      return raw.toDouble();
    }
    return null;
  }

  /// Parses a required ISO 8601 date. Throws [FormatException] on failure.
  static DateTime _parseRequiredDate(Object? raw, String fieldName) {
    if (raw is! String) {
      throw FormatException(
        'LevelProgress.fromMap: "$fieldName" must be an ISO 8601 string.',
      );
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      throw FormatException(
        'LevelProgress.fromMap: "$fieldName" is not a valid ISO 8601 string.',
      );
    }
    return parsed;
  }

  /// Parses an optional ISO 8601 date. Returns `null` when absent or malformed.
  static DateTime? _parseNullableDate(Object? raw) {
    if (raw is! String) return null;
    return DateTime.tryParse(raw);
  }

  /// Returns a [List] of human-readable problems with this record, or an empty
  /// list when the record is structurally valid.
  ///
  /// Checks performed:
  /// - [id], [childId], [levelId] are non-empty.
  /// - [bestScore], [totalQuestions], [correctAnswers], [totalAttempts],
  ///   [hintsUsed], [starsEarned] are non-negative.
  /// - [bestAccuracy] is between 0 and 100 inclusive.
  /// - [correctAnswers] does not exceed [totalQuestions] when
  ///   [totalQuestions] > 0.
  /// - [bestScore] does not exceed [totalQuestions] when
  ///   [totalQuestions] > 0.
  /// - If [isCompleted] is true, [completedAt] must be non-null.
  /// - If [isMastered] is true, [isCompleted] must also be true.
  List<String> validate() {
    final errors = <String>[];

    if (id.isEmpty) {
      errors.add('Progress id must not be empty.');
    }
    if (childId.isEmpty) {
      errors.add('Child id must not be empty.');
    }
    if (levelId.isEmpty) {
      errors.add('Level id must not be empty.');
    }

    if (bestScore < 0) {
      errors.add('Best score must not be negative.');
    }
    if (totalQuestions < 0) {
      errors.add('Total questions must not be negative.');
    }
    if (correctAnswers < 0) {
      errors.add('Correct answers must not be negative.');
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

    if (!bestAccuracy.isFinite || bestAccuracy < 0.0 || bestAccuracy > 100.0) {
      errors.add('Best accuracy must be between 0 and 100 inclusive.');
    }

    if (totalQuestions > 0) {
      if (correctAnswers > totalQuestions) {
        errors.add('Correct answers must not exceed total questions.');
      }
      if (bestScore > totalQuestions) {
        errors.add('Best score must not exceed total questions.');
      }
    }

    if (isCompleted && completedAt == null) {
      errors.add('Completed progress must have a completion date.');
    }
    if (isMastered && !isCompleted) {
      errors.add('Mastered progress must also be completed.');
    }

    return errors;
  }

  /// Convenience predicate: `true` when [validate] reports no problems.
  bool get isValid => validate().isEmpty;

  @override
  String toString() =>
      'LevelProgress(id: $id, childId: $childId, levelId: $levelId, '
      'isUnlocked: $isUnlocked, isCompleted: $isCompleted, '
      'isMastered: $isMastered, bestScore: $bestScore)';
}
