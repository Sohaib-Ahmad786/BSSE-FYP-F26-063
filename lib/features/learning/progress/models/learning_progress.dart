// lib/features/learning/progress/models/learning_progress.dart

/// Toddl-AR learning progress data model.
///
/// Pure Dart — no Flutter, no Firebase, no external packages. Represents
/// one individual learning attempt/completion record for a single child.
///
/// Design notes:
/// * Immutable: fields are `final`; `copyWith` returns a new instance.
/// * Persisted one-record-per-attempt; the Firestore doc ID is passed in as
///   `id` and is NOT duplicated inside `toMap()`.
/// * Timestamps are stored in UTC; serialization uses ISO-8601 strings.
/// * Strict validation: invalid data throws rather than being silently
///   clamped or dropped.
library;

// =====================================================================
// Enums
// =====================================================================

/// The learning activity a progress record belongs to.
enum LearningActivityType {
  alphabet,
  letterTracing,
  counting,
  arLearning;

  /// Stable string key for Firestore. Never localize.
  String get storageKey {
    switch (this) {
      case LearningActivityType.alphabet:
        return 'alphabet';
      case LearningActivityType.letterTracing:
        return 'letter_tracing';
      case LearningActivityType.counting:
        return 'counting';
      case LearningActivityType.arLearning:
        return 'ar_learning';
    }
  }

  /// Reconstructs from a storage key. Returns `null` for unknown keys so
  /// callers decide how to handle corruption — this is intentionally not
  /// defaulted to another activity.
  static LearningActivityType? fromStorageKey(String? key) {
    switch (key) {
      case 'alphabet':
        return LearningActivityType.alphabet;
      case 'letter_tracing':
        return LearningActivityType.letterTracing;
      case 'counting':
        return LearningActivityType.counting;
      case 'ar_learning':
        return LearningActivityType.arLearning;
      default:
        return null;
    }
  }
}

/// The lifecycle status of a single attempt.
enum LearningAttemptStatus {
  inProgress,
  completed,
  failed;

  String get storageKey {
    switch (this) {
      case LearningAttemptStatus.inProgress:
        return 'in_progress';
      case LearningAttemptStatus.completed:
        return 'completed';
      case LearningAttemptStatus.failed:
        return 'failed';
    }
  }

  static LearningAttemptStatus? fromStorageKey(String? key) {
    switch (key) {
      case 'in_progress':
        return LearningAttemptStatus.inProgress;
      case 'completed':
        return LearningAttemptStatus.completed;
      case 'failed':
        return LearningAttemptStatus.failed;
      default:
        return null;
    }
  }
}

// =====================================================================
// Model
// =====================================================================

/// Immutable learning progress record.
class LearningProgress {
  // -- Constants --------------------------------------------------------

  static const int maxStars = 3;
  static const int minStars = 0;
  static const int minAccuracy = 0;
  static const int maxAccuracy = 100;

  // -- Fields -----------------------------------------------------------

  final String id;
  final String childId;
  final LearningActivityType activityType;
  final String activityId;
  final int score;
  final int maxScore;
  final double accuracy;
  final bool isCompleted;
  final int starsEarned;
  final LearningAttemptStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  const LearningProgress({
    required this.id,
    required this.childId,
    required this.activityType,
    required this.activityId,
    required this.score,
    required this.maxScore,
    required this.accuracy,
    required this.isCompleted,
    required this.starsEarned,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  // ===================================================================
  // Validation
  // ===================================================================

  /// Returns field-specific error messages keyed by field name.
  /// An empty map means the record is valid.
  ///
  /// Never mutates, clamps, or substitutes values.
  ///
  /// Timestamp invariant enforced here:
  ///   `createdAt <= completedAt <= updatedAt` when `completedAt != null`.
  static Map<String, String> validate({
    required String id,
    required String childId,
    required String activityId,
    required int score,
    required int maxScore,
    required double accuracy,
    required int starsEarned,
    required bool isCompleted,
    required LearningAttemptStatus status,
    required DateTime createdAt,
    required DateTime updatedAt,
    required DateTime? completedAt,
  }) {
    final errors = <String, String>{};

    if (id.trim().isEmpty) {
      errors['id'] = 'ID must not be empty.';
    }
    if (childId.trim().isEmpty) {
      errors['childId'] = 'Child ID must not be empty.';
    }
    if (activityId.trim().isEmpty) {
      errors['activityId'] = 'Activity ID must not be empty.';
    }

    if (score < 0) {
      errors['score'] = 'Score must not be negative.';
    }
    if (maxScore <= 0) {
      errors['maxScore'] = 'Maximum score must be greater than zero.';
    }
    if (maxScore > 0 && score > maxScore) {
      errors['score'] = 'Score must not exceed maximum score.';
    }

    if (accuracy.isNaN || accuracy.isInfinite) {
      errors['accuracy'] = 'Accuracy must be a finite number.';
    } else if (accuracy < minAccuracy || accuracy > maxAccuracy) {
      errors['accuracy'] =
          'Accuracy must be between $minAccuracy and $maxAccuracy.';
    }

    if (starsEarned < minStars || starsEarned > maxStars) {
      errors['starsEarned'] = 'Stars must be between $minStars and $maxStars.';
    }

    // Completion / status / completedAt consistency.
    if (isCompleted && status != LearningAttemptStatus.completed) {
      errors['status'] = 'A completed activity must have status "completed".';
    }
    if (!isCompleted && status == LearningAttemptStatus.completed) {
      errors['isCompleted'] =
          'Status "completed" requires isCompleted == true.';
    }
    if (status == LearningAttemptStatus.failed && isCompleted) {
      errors['status'] = 'A failed attempt cannot be marked completed.';
    }
    if (isCompleted && completedAt == null) {
      errors['completedAt'] =
          'A completed activity must have a completion timestamp.';
    }
    if (!isCompleted && completedAt != null) {
      errors['completedAt'] =
          'Only completed activities may have a completion timestamp.';
    }

    if (updatedAt.isBefore(createdAt)) {
      errors['updatedAt'] = 'updatedAt must not be earlier than createdAt.';
    }
    if (completedAt != null && completedAt.isBefore(createdAt)) {
      errors['completedAt'] = 'completedAt must not be earlier than createdAt.';
    }
    // Chronological invariant: createdAt <= completedAt <= updatedAt.
    if (completedAt != null && completedAt.isAfter(updatedAt)) {
      errors['completedAt'] = 'completedAt must not be later than updatedAt.';
    }

    return errors;
  }

  // ===================================================================
  // Factory
  // ===================================================================

  /// Creates a validated [LearningProgress] record.
  ///
  /// Throws [ArgumentError] if any field is invalid. Callers that need to
  /// surface per-field errors should call [validate] first.
  ///
  /// Accuracy is calculated from `score / maxScore * 100` when [accuracy]
  /// is omitted. Timestamps are normalised to UTC. IDs are trimmed.
  ///
  /// Validation order:
  ///   1. maxScore > 0
  ///   2. score >= 0
  ///   3. score <= maxScore
  ///   4. accuracy computed (if omitted) or used as-is
  ///   5. full model validation (including completedAt <= updatedAt)
  /// This order guarantees that `score / maxScore` never divides by zero
  /// or a negative denominator, so `NaN` / `Infinity` can only arise from
  /// a caller-supplied `accuracy` (which is then rejected by validation).
  factory LearningProgress.create({
    required String id,
    required String childId,
    required LearningActivityType activityType,
    required String activityId,
    required int score,
    required int maxScore,
    double? accuracy,
    bool isCompleted = false,
    int starsEarned = 0,
    LearningAttemptStatus status = LearningAttemptStatus.inProgress,
    DateTime? completedAt,
    DateTime? now,
  }) {
    // --- FIX 2: validate score/maxScore BEFORE computing accuracy. -----
    if (maxScore <= 0) {
      throw ArgumentError(
        'Invalid LearningProgress: maxScore must be greater than zero '
        '(got $maxScore).',
      );
    }
    if (score < 0) {
      throw ArgumentError(
        'Invalid LearningProgress: score must not be negative (got $score).',
      );
    }
    if (score > maxScore) {
      throw ArgumentError(
        'Invalid LearningProgress: score ($score) must not exceed '
        'maxScore ($maxScore).',
      );
    }

    final timestamp = (now ?? DateTime.now()).toUtc();

    // Only compute from a guaranteed-positive denominator.
    final computedAccuracy = accuracy ?? (score / maxScore) * 100.0;

    // A completed attempt must supply a completion time. If none is given,
    // default it to `timestamp` before validation.
    final effectiveCompletedAt = isCompleted
        ? (completedAt ?? timestamp)
        : completedAt;

    final record = LearningProgress(
      id: id.trim(),
      childId: childId.trim(),
      activityType: activityType,
      activityId: activityId.trim(),
      score: score,
      maxScore: maxScore,
      accuracy: computedAccuracy,
      isCompleted: isCompleted,
      starsEarned: starsEarned,
      status: status,
      createdAt: timestamp,
      updatedAt: timestamp,
      completedAt: effectiveCompletedAt?.toUtc(),
    );

    // Shared validation covers the full chronological invariant
    // (createdAt <= completedAt <= updatedAt).
    final errors = validate(
      id: record.id,
      childId: record.childId,
      activityId: record.activityId,
      score: record.score,
      maxScore: record.maxScore,
      accuracy: record.accuracy,
      starsEarned: record.starsEarned,
      isCompleted: record.isCompleted,
      status: record.status,
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
      completedAt: record.completedAt,
    );

    if (errors.isNotEmpty) {
      throw ArgumentError(
        'Invalid LearningProgress: '
        '${errors.entries.map((e) => '${e.key}: ${e.value}').join('; ')}',
      );
    }
    return record;
  }

  // ===================================================================
  // Serialization
  // ===================================================================

  /// Serializes to a map suitable for Firestore.
  ///
  /// The document ID (`id`) is NOT included — it lives in the path.
  /// Timestamps are UTC ISO-8601 strings. `completedAt` is omitted when
  /// null so the field is absent from Firestore rather than set to `null`.
  Map<String, dynamic> toMap() {
    return {
      'childId': childId,
      'activityType': activityType.storageKey,
      'activityId': activityId,
      'score': score,
      'maxScore': maxScore,
      'accuracy': accuracy,
      'isCompleted': isCompleted,
      'starsEarned': starsEarned,
      'status': status.storageKey,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      if (completedAt != null)
        'completedAt': completedAt!.toUtc().toIso8601String(),
    };
  }

  /// Reconstructs a record from a Firestore map plus its document [id].
  ///
  /// Throws [FormatException] if required fields are missing, mistyped, or
  /// fail validation. Never defaults invalid values.
  factory LearningProgress.fromMap(String id, Map<String, dynamic> map) {
    String readString(String key) {
      final v = map[key];
      if (v is! String) {
        throw FormatException(
          'Field "$key" must be a String (got ${v.runtimeType}).',
        );
      }
      return v;
    }

    int readInt(String key) {
      final v = map[key];
      if (v is! int) {
        throw FormatException(
          'Field "$key" must be an int (got ${v.runtimeType}).',
        );
      }
      return v;
    }

    double readDouble(String key) {
      final v = map[key];
      if (v is double) return v;
      if (v is int) return v.toDouble();
      throw FormatException(
        'Field "$key" must be a number (got ${v.runtimeType}).',
      );
    }

    bool readBool(String key) {
      final v = map[key];
      if (v is! bool) {
        throw FormatException(
          'Field "$key" must be a bool (got ${v.runtimeType}).',
        );
      }
      return v;
    }

    DateTime readDateTime(String key) {
      final raw = map[key];
      if (raw is! String) {
        throw FormatException(
          'Field "$key" must be an ISO-8601 string (got ${raw.runtimeType}).',
        );
      }
      final parsed = DateTime.tryParse(raw);
      if (parsed == null) {
        throw FormatException(
          'Field "$key" is not a valid ISO-8601 timestamp: "$raw".',
        );
      }
      return parsed.toUtc();
    }

    DateTime? readNullableDateTime(String key) {
      if (!map.containsKey(key) || map[key] == null) return null;
      return readDateTime(key);
    }

    final activityTypeRaw = readString('activityType');
    final activityType = LearningActivityType.fromStorageKey(activityTypeRaw);
    if (activityType == null) {
      throw FormatException('Unknown activityType: "$activityTypeRaw".');
    }

    final statusRaw = readString('status');
    final status = LearningAttemptStatus.fromStorageKey(statusRaw);
    if (status == null) {
      throw FormatException('Unknown status: "$statusRaw".');
    }

    final record = LearningProgress(
      id: id.trim(),
      childId: readString('childId').trim(),
      activityType: activityType,
      activityId: readString('activityId').trim(),
      score: readInt('score'),
      maxScore: readInt('maxScore'),
      accuracy: readDouble('accuracy'),
      isCompleted: readBool('isCompleted'),
      starsEarned: readInt('starsEarned'),
      status: status,
      createdAt: readDateTime('createdAt'),
      updatedAt: readDateTime('updatedAt'),
      completedAt: readNullableDateTime('completedAt'),
    );

    // Shared validation catches the chronological invariant violation
    // (completedAt > updatedAt) as FormatException.
    final errors = validate(
      id: record.id,
      childId: record.childId,
      activityId: record.activityId,
      score: record.score,
      maxScore: record.maxScore,
      accuracy: record.accuracy,
      starsEarned: record.starsEarned,
      isCompleted: record.isCompleted,
      status: record.status,
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
      completedAt: record.completedAt,
    );
    if (errors.isNotEmpty) {
      throw FormatException(
        'Invalid LearningProgress from Firestore: '
        '${errors.entries.map((e) => '${e.key}: ${e.value}').join('; ')}',
      );
    }
    return record;
  }

  // ===================================================================
  // copyWith
  // ===================================================================

  /// Sentinel used by [copyWith] to distinguish "leave unchanged" from
  /// "explicitly set to null" for nullable fields like [completedAt].
  static const Object _unset = Object();

  /// Returns a new record with the provided fields replaced.
  ///
  /// The identifying fields (`id`, `childId`, `activityType`, `activityId`,
  /// `createdAt`) cannot be changed here — persistence identities are
  /// immutable. Use a repository to migrate records if ever needed.
  ///
  /// Accuracy behaviour:
  /// * If [accuracy] is explicitly supplied, it is used after validation.
  /// * Otherwise, if [score] or [maxScore] differs from the current record,
  ///   accuracy is recomputed as `nextScore / nextMaxScore * 100`.
  /// * Otherwise the existing accuracy is preserved.
  ///
  /// To explicitly clear [completedAt], pass `completedAt: null` — the
  /// sentinel default preserves the existing value when the parameter is
  /// omitted.
  LearningProgress copyWith({
    int? score,
    int? maxScore,
    double? accuracy,
    bool? isCompleted,
    int? starsEarned,
    LearningAttemptStatus? status,
    DateTime? updatedAt,
    Object? completedAt = _unset,
  }) {
    final nextScore = score ?? this.score;
    final nextMaxScore = maxScore ?? this.maxScore;

    // FIX 1: recalculate accuracy only when the caller didn't supply one
    // AND the score or maxScore actually changed.
    final bool scoreChanged = score != null && score != this.score;
    final bool maxScoreChanged = maxScore != null && maxScore != this.maxScore;

    final double nextAccuracy;
    if (accuracy != null) {
      nextAccuracy = accuracy;
    } else if (scoreChanged || maxScoreChanged) {
      if (nextMaxScore <= 0) {
        throw ArgumentError(
          'Invalid LearningProgress after copyWith: '
          'maxScore must be greater than zero (got $nextMaxScore).',
        );
      }
      nextAccuracy = (nextScore / nextMaxScore) * 100.0;
    } else {
      nextAccuracy = this.accuracy;
    }

    final nextCompletedAt = identical(completedAt, _unset)
        ? this.completedAt
        : completedAt as DateTime?;

    // FIX 3: explicit updatedAt must be UTC and >= createdAt.
    final nextUpdatedAt = (updatedAt ?? DateTime.now()).toUtc();
    if (nextUpdatedAt.isBefore(createdAt)) {
      throw ArgumentError(
        'Invalid LearningProgress after copyWith: '
        'updatedAt ($nextUpdatedAt) must not be earlier than '
        'createdAt ($createdAt).',
      );
    }

    final next = LearningProgress(
      id: id,
      childId: childId,
      activityType: activityType,
      activityId: activityId,
      score: nextScore,
      maxScore: nextMaxScore,
      accuracy: nextAccuracy,
      isCompleted: isCompleted ?? this.isCompleted,
      starsEarned: starsEarned ?? this.starsEarned,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: nextUpdatedAt,
      completedAt: nextCompletedAt?.toUtc(),
    );

    // Shared validation catches completedAt > updatedAt here as well, so
    // e.g. copyWith(updatedAt: <earlier than completedAt>) throws.
    final errors = validate(
      id: next.id,
      childId: next.childId,
      activityId: next.activityId,
      score: next.score,
      maxScore: next.maxScore,
      accuracy: next.accuracy,
      starsEarned: next.starsEarned,
      isCompleted: next.isCompleted,
      status: next.status,
      createdAt: next.createdAt,
      updatedAt: next.updatedAt,
      completedAt: next.completedAt,
    );
    if (errors.isNotEmpty) {
      throw ArgumentError(
        'Invalid LearningProgress after copyWith: '
        '${errors.entries.map((e) => '${e.key}: ${e.value}').join('; ')}',
      );
    }
    return next;
  }

  // ===================================================================
  // Equality (value semantics for tests and comparisons)
  // ===================================================================

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LearningProgress &&
        other.id == id &&
        other.childId == childId &&
        other.activityType == activityType &&
        other.activityId == activityId &&
        other.score == score &&
        other.maxScore == maxScore &&
        other.accuracy == accuracy &&
        other.isCompleted == isCompleted &&
        other.starsEarned == starsEarned &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.completedAt == completedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    childId,
    activityType,
    activityId,
    score,
    maxScore,
    accuracy,
    isCompleted,
    starsEarned,
    status,
    createdAt,
    updatedAt,
    completedAt,
  );

  @override
  String toString() {
    return 'LearningProgress(id: $id, childId: $childId, '
        'activityType: ${activityType.storageKey}, activityId: $activityId, '
        'score: $score/$maxScore, accuracy: $accuracy, '
        'isCompleted: $isCompleted, stars: $starsEarned, '
        'status: ${status.storageKey}, '
        'createdAt: $createdAt, updatedAt: $updatedAt, '
        'completedAt: $completedAt)';
  }
}
