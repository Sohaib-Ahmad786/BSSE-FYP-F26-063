// lib/features/games/services/game_progress_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:toddl_ar/features/games/models/game_result.dart';
import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';
import 'package:toddl_ar/features/learning/progress/repositories/learning_progress_repository.dart';

/// Service that persists and retrieves Alphabet Adventure game outcomes
/// through the existing [LearningProgressRepository].
///
/// ## Responsibilities
/// * Map a completed and validated [GameResult] to a [LearningProgress]
///   record and persist it via [LearningProgressRepository.createProgress].
/// * Read back game-specific progress for a child, optionally filtered to a
///   single level.
///
/// ## Non-responsibilities
/// * No attempt persistence — there is no attempt repository in the current
///   project (see limitations in the file footer).
/// * No level unlocking, no leaderboard, no UI.
/// * No direct Firestore access — all I/O goes through
///   [LearningProgressRepository].
///
/// ## Activity mapping
/// Every [GameResult] this service persists is treated as
/// [LearningActivityType.alphabet], because `GameSessionController` is the
/// Alphabet Adventure engine and `GameResult`/`GameSessionController` carry
/// no field that distinguishes activities.
///
/// ## Accuracy contract
/// The [LearningProgressRepository] documentation requires
/// `accuracy ≈ (score / maxScore) * 100` within `0.5`, and states that the
/// repository does not adjust the value. This service therefore:
/// * recomputes `(score / totalQuestions) * 100` and rejects the result if
///   `result.accuracy` differs from it by more than
///   [accuracyTolerance], and
/// * passes `result.accuracy` through unchanged when the difference is
///   within tolerance, so the exact controller-produced value is stored.
///
/// ## Completion / passed mapping
/// [LearningProgress] enforces:
/// * `isCompleted ⇒ status == completed`,
/// * `status == completed ⇒ isCompleted`,
/// * `status == failed ⇒ !isCompleted`.
/// A completed-but-not-passed session therefore cannot be stored as
/// `status: completed` (that would lie about passing) nor as
/// `status: completed, isCompleted: true` with `isPassed: false` (no such
/// state exists on [LearningProgress]). The only mapping that respects all
/// three invariants is `status: failed, isCompleted: false`, with
/// `completedAt: null` — which is what this service does. The original
/// `completedAt` remains available on the source [GameResult].
///
/// ## Duplicate submissions
/// [LearningProgressRepository.createProgress] assigns its own
/// auto-generated Firestore document id via `collectionRef.doc()` and does
/// not use the supplied `LearningProgress.id` as the document id. This
/// service therefore **cannot** reliably detect that the same [GameResult]
/// has already been persisted, and does not claim to. Calling
/// [saveGameResult] twice with the same [GameResult] will produce two
/// [LearningProgress] documents.
///
/// Reliable idempotent saving requires a future repository method that either
/// (a) writes to a caller-supplied document id via
/// `collectionRef.doc(progressId).set(data)`, or (b) performs a Firestore
/// transaction that atomically checks for existing evidence of the session.
/// Neither API exists today, and the repository must not be modified in this
/// task.
class GameProgressService {
  GameProgressService({required this.repository, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final LearningProgressRepository repository;
  final DateTime Function() _now;

  /// Maximum permitted difference between [GameResult.accuracy] and
  /// `(score / totalQuestions) * 100`, matching the repository's documented
  /// Firestore rule tolerance.
  static const double accuracyTolerance = 0.5;

  /// The single [LearningActivityType] this service persists.
  static const LearningActivityType activityType =
      LearningActivityType.alphabet;

  // ---------------------------------------------------------------------------
  // Save
  // ---------------------------------------------------------------------------

  /// Persists [result] as a [LearningProgress] record.
  ///
  /// Validation performed before persistence:
  /// * [GameResult.validate] must return an empty list. Every reported
  ///   problem is included in the [GameProgressException] message.
  /// * [GameResult.isCompleted] must be `true` — this service must only
  ///   persist completed game sessions.
  /// * [GameResult.completedAt] must be non-null — a completed session must
  ///   carry a completion timestamp.
  /// * [GameResult.totalQuestions] must be `> 0` — required because
  ///   `LearningProgress.maxScore > 0`, and the accuracy contract would be
  ///   undefined otherwise. (`GameResult.validate` permits `0`.)
  /// * [GameResult.accuracy] must be within [accuracyTolerance] of
  ///   `(score / totalQuestions) * 100`.
  ///
  /// The `isCompleted` / `completedAt` guards are intentional service-level
  /// checks kept in addition to [GameResult.validate], because this service
  /// must never persist an incomplete session even if the model's validation
  /// rules were relaxed in the future.
  ///
  /// Mapping rules (kept from the previous version):
  /// * `activityType` → [activityType] (`alphabet`).
  /// * `childId` → [LearningProgress.childId].
  /// * `levelId` → [LearningProgress.activityId].
  /// * `score` → [LearningProgress.score].
  /// * `totalQuestions` → [LearningProgress.maxScore].
  /// * `accuracy` → [LearningProgress.accuracy] (unchanged).
  /// * `isPassed` drives `status` / `isCompleted`:
  ///   - passed & completed ⇒ `status: completed`, `isCompleted: true`,
  ///     `completedAt: result.completedAt`.
  ///   - otherwise ⇒ `status: failed`, `isCompleted: false`,
  ///     `completedAt: null`.
  /// * `startedAt` is not used by [LearningProgress]; `createdAt` /
  ///   `updatedAt` are set from `completedAt` via the model's `now`
  ///   parameter to keep timestamps deterministic.
  ///
  /// Returns [SaveGameResultOutcome.saved] with the persisted record on
  /// success.
  ///
  /// Throws [GameProgressException] for input-side rejections or when
  /// `LearningProgress.create` fails.
  /// Propagates [FirebaseException] unchanged (e.g. permission-denied).
  /// Wraps [ProgressRepositoryException] into [GameProgressException].
  ///
  /// **Not idempotent** — see the class doc. Calling twice with the same
  /// [GameResult] writes two documents.
  Future<SaveGameResultOutcome> saveGameResult(GameResult result) async {
    // 1. Structural validation of the source result.
    final resultErrors = result.validate();
    if (resultErrors.isNotEmpty) {
      throw GameProgressException(
        'saveGameResult: GameResult is invalid (id: ${result.id}): '
        '${resultErrors.join('; ')}',
      );
    }

    // 2. Service-level guard: only completed sessions may be persisted.
    if (!result.isCompleted) {
      throw GameProgressException(
        'saveGameResult: GameResult is not completed and cannot be persisted '
        'as progress (id: ${result.id}).',
      );
    }

    // 3. Service-level guard: a completed session must have a completion time.
    if (result.completedAt == null) {
      throw GameProgressException(
        'saveGameResult: GameResult is marked completed but has no '
        'completedAt timestamp (id: ${result.id}).',
      );
    }

    // 4. Additional check required by LearningProgress (maxScore must be > 0).
    if (result.totalQuestions <= 0) {
      throw GameProgressException(
        'saveGameResult: totalQuestions must be > 0 for a completed result '
        '(id: ${result.id}, totalQuestions: ${result.totalQuestions}). '
        'LearningProgress requires maxScore > 0.',
      );
    }

    // 5. Accuracy-tolerance check required by the deployed Firestore rule.
    final expectedAccuracy = (result.score / result.totalQuestions) * 100.0;
    final delta = (result.accuracy - expectedAccuracy).abs();
    if (delta > accuracyTolerance) {
      throw GameProgressException(
        'saveGameResult: accuracy ${result.accuracy} does not match '
        '(score/totalQuestions)*100 = $expectedAccuracy within tolerance '
        '$accuracyTolerance (id: ${result.id}). '
        'The repository cannot persist this value without violating the '
        'deployed Firestore accuracy rule.',
      );
    }

    // 6. Build the model.
    final isPassed = result.isPassed && result.isCompleted;
    final status = isPassed
        ? LearningAttemptStatus.completed
        : LearningAttemptStatus.failed;
    final storedIsCompleted = isPassed; // see class doc
    final storedCompletedAt = isPassed ? result.completedAt : null;

    final progress = _buildProgressRecord(
      result: result,
      status: status,
      isCompleted: storedIsCompleted,
      completedAt: storedCompletedAt,
    );

    // 7. Persist.
    final saved = await _safeCreate(
      childId: result.childId,
      progress: progress,
    );
    return SaveGameResultOutcome.saved(saved);
  }

  // ---------------------------------------------------------------------------
  // Retrieval
  // ---------------------------------------------------------------------------

  /// Returns all persisted game-progress records for [childId],
  /// filtered to [activityType].
  ///
  /// Uses [LearningProgressRepository.getAllProgress] — no new query is
  /// introduced. Repository ordering (newest `updatedAt` first) is preserved.
  ///
  /// Propagates [FirebaseException] unchanged.
  /// Wraps [ProgressRepositoryException] into [GameProgressException].
  Future<List<LearningProgress>> getGameProgressForChild(String childId) async {
    final all = await _safeGetAll(childId: childId);
    return all
        .where((p) => p.activityType == activityType)
        .toList(growable: false);
  }

  /// Returns game-progress records for [childId] whose level
  /// (`LearningProgress.activityId`) equals [levelId].
  ///
  /// Filtering is done client-side over [getGameProgressForChild] because the
  /// current repository exposes only `getAllProgress` — there is no
  /// `where('activityId', ...)` helper.
  ///
  /// Propagates [FirebaseException] unchanged.
  /// Wraps [ProgressRepositoryException] into [GameProgressException].
  Future<List<LearningProgress>> getGameProgressForLevel({
    required String childId,
    required String levelId,
  }) async {
    final forChild = await getGameProgressForChild(childId);
    return forChild
        .where((p) => p.activityId == levelId)
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  LearningProgress _buildProgressRecord({
    required GameResult result,
    required LearningAttemptStatus status,
    required bool isCompleted,
    required DateTime? completedAt,
  }) {
    // Provide a stable, explicit 'now' so that createdAt / updatedAt use the
    // original game completion instant instead of the wall clock at write
    // time. This keeps the row reproducible in tests and consistent with the
    // source GameResult.
    final now = completedAt ?? result.completedAt ?? _now();

    try {
      return LearningProgress.create(
        id: result.id,
        childId: result.childId,
        activityType: activityType,
        activityId: result.levelId,
        score: result.score,
        maxScore: result.totalQuestions,
        accuracy: result.accuracy,
        isCompleted: isCompleted,
        starsEarned: result.starsEarned,
        status: status,
        completedAt: completedAt,
        now: now,
      );
    } on ArgumentError catch (e) {
      throw GameProgressException(
        'saveGameResult: LearningProgress.create rejected the mapped record '
        '(id: ${result.id}): ${e.message}',
        cause: e,
      );
    }
  }

  Future<LearningProgress> _safeCreate({
    required String childId,
    required LearningProgress progress,
  }) async {
    try {
      return await repository.createProgress(
        childId: childId,
        progress: progress,
      );
    } on FirebaseException {
      rethrow;
    } on ProgressRepositoryException catch (e) {
      throw GameProgressException(
        'Failed to save game-progress record '
        '(child: $childId, level: ${progress.activityId}): ${e.message}',
        cause: e,
      );
    }
  }

  Future<List<LearningProgress>> _safeGetAll({required String childId}) async {
    try {
      return await repository.getAllProgress(childId: childId);
    } on FirebaseException {
      rethrow;
    } on ProgressRepositoryException catch (e) {
      throw GameProgressException(
        'Failed to load game-progress records for child $childId: '
        '${e.message}',
        cause: e,
      );
    }
  }
}

/// Outcome of [GameProgressService.saveGameResult].
///
/// On success, [isSaved] is `true` and [progress] carries the persisted
/// record. There is no "already saved" state, because the current repository
/// cannot detect prior writes for the same [GameResult] — see
/// [GameProgressService] class documentation.
class SaveGameResultOutcome {
  /// True when a new [LearningProgress] record was written.
  final bool isSaved;

  /// The persisted record, or `null` if no record was written.
  final LearningProgress? progress;

  const SaveGameResultOutcome._({
    required this.isSaved,
    required this.progress,
  });

  factory SaveGameResultOutcome.saved(LearningProgress progress) =>
      SaveGameResultOutcome._(isSaved: true, progress: progress);

  @override
  String toString() =>
      'SaveGameResultOutcome(isSaved: $isSaved, '
      'progressId: ${progress?.id})';
}

/// Application-level exception raised by [GameProgressService] for input
/// rejections and wrapped repository failures.
///
/// `FirebaseException` is intentionally **not** wrapped — it is propagated
/// unchanged so callers can branch on `code`.
class GameProgressException implements Exception {
  GameProgressException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() {
    final base = 'GameProgressException: $message';
    return cause == null ? base : '$base (cause: $cause)';
  }
}

// ---------------------------------------------------------------------------
// Limitations and follow-up work (not implemented in this file)
// ---------------------------------------------------------------------------
//
// 1. Saving is not idempotent.
//    The current `LearningProgressRepository.createProgress` assigns its own
//    auto-generated document id via `collectionRef.doc()`, so `set()` always
//    targets a fresh document and the supplied `LearningProgress.id` is not
//    used as the storage key. As a consequence, calling
//    `saveGameResult(result)` twice with the same `GameResult` writes two
//    documents. This service does not attempt to hide that.
//
//    Reliable duplicate prevention requires one of the following on the
//    repository (neither exists today, and the repository must not be
//    modified here):
//      * a `createProgressWithId({ childId, progressId, progress })` method
//        that uses `collectionRef.doc(progressId).set(data)`, or
//      * a transactional `createProgressIfAbsent(...)` method.
//
// 2. Attempt persistence is out of scope for this service.
//    There is no attempt repository, and `LearningProgress` has no field for
//    attempts. If attempt history is required, a sibling
//    `GameAttemptRepository` mirroring `LearningProgressRepository`
//    (same auth path, `users/{uid}/children/{childId}/attempts/{attemptId}`)
//    would be the natural next step.
//
// 3. Completed-but-not-passed sessions lose `completedAt` in
//    `LearningProgress`, because the model's invariants forbid storing
//    `isCompleted: true` together with `status: failed`. If "failed but
//    completed" must be queryable from `LearningProgress` itself (rather than
//    from the source `GameResult`), the model and its rules would need to be
//    extended; that is out of scope for this task.
//
// 4. Level-specific lookups are client-side filtered because the repository
//    exposes only `getAllProgress`. This is correct for the current data
//    volume but scales linearly with a child's history. If the progress
//    collection grows, `LearningProgressRepository` should expose a
//    `getAllProgress({ activityType, activityId })` variant (or a
//    `where`-based query), which this service could switch to without
//    changing its public API.
