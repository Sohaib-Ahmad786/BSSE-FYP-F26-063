import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/learning_progress.dart';

/// Repository for managing [LearningProgress] records in Cloud Firestore.
///
/// All progress documents live under:
/// `users/{authenticatedUid}/children/{childId}/progress/{progressId}`
///
/// The authenticated Firebase user's UID is the sole authority for path
/// construction. No caller-supplied `userId` is ever accepted.
///
/// Firestore Security Rules remain the final server-side authorization
/// boundary. Client-side checks here are additional protection only.
///
/// ## Accuracy contract
///
/// The Dart model accepts `accuracy` in the range `[0, 100]`. The published
/// Firestore rules additionally require `accuracy` to equal
/// `(score / maxScore) * 100` within a tolerance of `0.5`. The repository
/// does **not** rescale or recompute accuracy; callers must supply a value
/// that already satisfies the rule, i.e. computed as
/// `(score / maxScore) * 100`. An arbitrary value in `[0, 100]` passes model
/// validation but may be rejected by Firestore with `permission-denied`.
/// That rejection is propagated unchanged as a [FirebaseException].
class LearningProgressRepository {
  LearningProgressRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Creates a new progress record with an auto-generated document ID.
  ///
  /// The supplied [progress] is validated using the model's static
  /// [LearningProgress.validate] API. A Firestore document reference is
  /// generated first so its ID can be assigned to the returned model. The
  /// Firestore data map is produced by [LearningProgress.toMap], which
  /// excludes the document ID, so no duplicate ID is stored in the document.
  ///
  /// [progress] must carry an `accuracy` value consistent with the deployed
  /// Firestore rules: `(score / maxScore) * 100` within `0.5`. The repository
  /// does not adjust it.
  ///
  /// Returns the newly created record with the generated document ID.
  ///
  /// Throws [ProgressRepositoryException] on authentication failure,
  /// ownership failure, ID mismatch, or validation failure.
  /// Propagates [FirebaseException] for Firestore-level failures, including
  /// rule rejections caused by accuracy inconsistencies.
  Future<LearningProgress> createProgress({
    required String childId,
    required LearningProgress progress,
  }) async {
    final uid = _requireAuthenticatedUid();
    _validateId(childId, 'childId');

    await _verifyChildOwnership(uid, childId);

    if (progress.childId != childId) {
      throw ProgressRepositoryException(
        'Progress childId (${progress.childId}) does not match '
            'the requested childId ($childId).',
      );
    }

    final collectionRef = _progressCollection(uid, childId);
    final docRef = collectionRef.doc(); // auto-generated ID
    final generatedId = docRef.id;

    // Rebuild the model with the generated document ID while preserving
    // every other field from the caller-supplied record.
    final recordWithId = LearningProgress(
      id: generatedId,
      childId: progress.childId,
      activityType: progress.activityType,
      activityId: progress.activityId,
      score: progress.score,
      maxScore: progress.maxScore,
      accuracy: progress.accuracy,
      isCompleted: progress.isCompleted,
      starsEarned: progress.starsEarned,
      status: progress.status,
      createdAt: progress.createdAt,
      updatedAt: progress.updatedAt,
      completedAt: progress.completedAt,
    );

    _validateProgressModel(recordWithId);

    final data = recordWithId.toMap();

    await docRef.set(data);

    return recordWithId;
  }

  /// Fetches a single progress record by its Firestore document ID.
  ///
  /// Returns `null` if the document does not exist under the authenticated
  /// user's child. This is an intentional, documented result rather than an
  /// error, allowing callers to distinguish "not found" from "failed".
  ///
  /// Throws [ProgressRepositoryException] for invalid input, authentication
  /// failure, ownership failure, or deserialization failure.
  /// Propagates [FirebaseException] for Firestore-level failures.
  Future<LearningProgress?> getProgressById({
    required String childId,
    required String progressId,
  }) async {
    final uid = _requireAuthenticatedUid();
    _validateId(childId, 'childId');
    _validateId(progressId, 'progressId');

    await _verifyChildOwnership(uid, childId);

    final docRef = _progressCollection(uid, childId).doc(progressId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data();
    if (data == null) {
      throw ProgressRepositoryException(
        'Progress document $progressId exists but contains no data.',
      );
    }

    try {
      return LearningProgress.fromMap(snapshot.id, data);
    } catch (e) {
      throw ProgressRepositoryException(
        'Failed to deserialize progress record $progressId: $e',
        cause: e,
      );
    }
  }

  /// Fetches all progress records for the specified child.
  ///
  /// Results are sorted by `updatedAt` in descending order (newest first).
  /// An empty collection returns an empty list.
  ///
  /// No pagination is applied. If the progress collection grows large enough
  /// to warrant pagination, this method should be extended with explicit
  /// limit/offset parameters and documented behaviour.
  ///
  /// Throws [ProgressRepositoryException] for invalid input, authentication
  /// failure, ownership failure, or deserialization failure.
  /// Propagates [FirebaseException] for Firestore-level failures.
  Future<List<LearningProgress>> getAllProgress({
    required String childId,
  }) async {
    final uid = _requireAuthenticatedUid();
    _validateId(childId, 'childId');

    await _verifyChildOwnership(uid, childId);

    final query = _progressCollection(uid, childId)
        .orderBy('updatedAt', descending: true);

    final snapshot = await query.get();

    final results = <LearningProgress>[];
    for (final doc in snapshot.docs) {
      // QueryDocumentSnapshot.data() is non-nullable in cloud_firestore.
      final data = doc.data();
      try {
        results.add(LearningProgress.fromMap(doc.id, data));
      } catch (e) {
        throw ProgressRepositoryException(
          'Failed to deserialize progress record ${doc.id}: $e',
          cause: e,
        );
      }
    }

    return results;
  }

  /// Updates an existing progress record.
  ///
  /// The supplied [progress] must have a non-empty `id` that matches the
  /// target document ID, and its `childId` must match [childId].
  /// The original `createdAt` and `childId` are preserved by reading the
  /// existing document first and refusing the update if either differs.
  ///
  /// A record cannot be moved to another child because the target document
  /// is constructed from the verified [childId] path and the model's
  /// `childId` is checked against it.
  ///
  /// Uses `DocumentReference.update()` (not `set()`) so the document must
  /// already exist and cannot be accidentally created.
  ///
  /// Because [LearningProgress.toMap] omits `completedAt` when it is `null`,
  /// and `update()` does not remove omitted fields, this method explicitly
  /// writes `FieldValue.delete()` for `completedAt` when the incoming model
  /// has `completedAt == null`. This prevents a stale `completedAt` from
  /// surviving on a record that is no longer completed, which could violate
  /// the deployed Firestore completion-state rules.
  ///
  /// [progress] must carry an `accuracy` value consistent with the deployed
  /// Firestore rules: `(score / maxScore) * 100` within `0.5`. The repository
  /// does not adjust it.
  ///
  /// Throws [ProgressRepositoryException] for invalid input, authentication
  /// failure, ownership failure, missing document, or field-mismatch.
  /// Propagates [FirebaseException] for Firestore-level failures, including
  /// rule rejections caused by accuracy inconsistencies.
  Future<void> updateProgress({
    required String childId,
    required LearningProgress progress,
  }) async {
    final uid = _requireAuthenticatedUid();
    _validateId(childId, 'childId');

    await _verifyChildOwnership(uid, childId);

    // `id` is a non-nullable String on the model; only emptiness matters.
    if (progress.id.trim().isEmpty) {
      throw ProgressRepositoryException(
        'Progress id must be non-empty for an update operation.',
      );
    }

    if (progress.childId != childId) {
      throw ProgressRepositoryException(
        'Progress childId (${progress.childId}) does not match '
            'the requested childId ($childId).',
      );
    }

    _validateProgressModel(progress);

    final progressId = progress.id;
    final docRef = _progressCollection(uid, childId).doc(progressId);
    final existingSnapshot = await docRef.get();

    if (!existingSnapshot.exists) {
      throw ProgressRepositoryException(
        'Cannot update progress $progressId: document does not exist.',
      );
    }

    final existingData = existingSnapshot.data();
    if (existingData == null) {
      throw ProgressRepositoryException(
        'Cannot update progress $progressId: existing document has no data.',
      );
    }

    // Mutable copy of the serialized model. `toMap()` omits `completedAt`
    // when null, and `update()` does not delete omitted fields, so the null
    // case is handled explicitly below.
    final updateData = Map<String, dynamic>.from(progress.toMap());

    // Preserve immutable fields: childId and createdAt.
    final existingChildId = existingData['childId'];
    if (existingChildId != updateData['childId']) {
      throw ProgressRepositoryException(
        'Cannot modify childId for progress $progressId. '
            'Original: $existingChildId, incoming: ${updateData['childId']}.',
      );
    }

    final existingCreatedAt = existingData['createdAt'];
    if (existingCreatedAt != updateData['createdAt']) {
      throw ProgressRepositoryException(
        'Cannot modify createdAt for progress $progressId. '
            'Original: $existingCreatedAt, incoming: ${updateData['createdAt']}.',
      );
    }

    // `toMap()` omits `completedAt` when null. Explicitly schedule deletion
    // so a stale value from a previously completed record is removed rather
    // than left behind by `update()`.
    if (progress.completedAt == null) {
      updateData['completedAt'] = FieldValue.delete();
    }

    await docRef.update(updateData);
  }

  /// Deletes the specified progress record.
  ///
  /// The record must exist; a missing record results in a
  /// [ProgressRepositoryException] rather than a silent no-op. This makes
  /// deletion failures explicit and testable.
  ///
  /// Throws [ProgressRepositoryException] for invalid input, authentication
  /// failure, ownership failure, or missing document.
  /// Propagates [FirebaseException] for Firestore-level failures.
  Future<void> deleteProgress({
    required String childId,
    required String progressId,
  }) async {
    final uid = _requireAuthenticatedUid();
    _validateId(childId, 'childId');
    _validateId(progressId, 'progressId');

    await _verifyChildOwnership(uid, childId);

    final docRef = _progressCollection(uid, childId).doc(progressId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw ProgressRepositoryException(
        'Cannot delete progress $progressId: document does not exist.',
      );
    }

    await docRef.delete();
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  /// Returns the authenticated user's UID, or throws if no user is signed in.
  String _requireAuthenticatedUid() {
    final user = _auth.currentUser;
    if (user == null) {
      throw ProgressRepositoryException(
        'No authenticated user. Sign in before accessing progress records.',
      );
    }
    return user.uid;
  }

  /// Validates an external identifier (childId or progressId).
  void _validateId(String value, String fieldName) {
    if (value.trim().isEmpty) {
      throw ProgressRepositoryException(
        '$fieldName must not be empty or whitespace-only.',
      );
    }
  }

  /// Validates the model using the model's static validation API.
  ///
  /// [LearningProgress.validate] returns a `Map<String, String>` of
  /// field-to-error-message pairs. An empty map means the model is valid.
  ///
  /// Note: passing this validation does **not** guarantee that the deployed
  /// Firestore rules will accept the record. In particular, `accuracy` must
  /// additionally satisfy `accuracy ≈ (score / maxScore) * 100` within `0.5`.
  void _validateProgressModel(LearningProgress progress) {
    final errors = LearningProgress.validate(
      id: progress.id,
      childId: progress.childId,
      activityId: progress.activityId,
      score: progress.score,
      maxScore: progress.maxScore,
      accuracy: progress.accuracy,
      starsEarned: progress.starsEarned,
      isCompleted: progress.isCompleted,
      status: progress.status,
      createdAt: progress.createdAt,
      updatedAt: progress.updatedAt,
      completedAt: progress.completedAt,
    );

    if (errors.isNotEmpty) {
      throw ProgressRepositoryException(
        'Invalid progress model: '
            '${errors.entries.map((e) => '${e.key}: ${e.value}').join('; ')}',
      );
    }
  }

  /// Verifies that the child document exists under the authenticated user.
  Future<void> _verifyChildOwnership(String uid, String childId) async {
    final childRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('children')
        .doc(childId);

    final snapshot = await childRef.get();
    if (!snapshot.exists) {
      throw ProgressRepositoryException(
        'Child $childId does not exist under the authenticated user.',
      );
    }
  }

  /// Builds the progress collection reference for a verified child.
  CollectionReference<Map<String, dynamic>> _progressCollection(
      String uid,
      String childId,
      ) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('children')
        .doc(childId)
        .collection('progress');
  }
}

/// Repository-specific exception carrying a human-readable message and,
/// optionally, the original cause for debugging.
class ProgressRepositoryException implements Exception {
  ProgressRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'ProgressRepositoryException: $message';
}