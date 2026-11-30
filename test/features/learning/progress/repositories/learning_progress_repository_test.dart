import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/learning/progress/models/learning_progress.dart';
import 'package:toddl_ar/features/learning/progress/repositories/learning_progress_repository.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Test fixtures
  // ---------------------------------------------------------------------------

  const userId = 'user-1';
  const otherUserId = 'user-2';
  const childId = 'child-1';
  const otherChildId = 'child-2';

  /// Canonical baseline used for default timestamps. Values satisfy:
  ///   createdAt < completedAt < updatedAt
  final DateTime baseCreatedAt = DateTime.utc(2024, 1, 1, 10, 0, 0);
  final DateTime baseCompletedAt = DateTime.utc(2024, 1, 1, 11, 0, 0);
  final DateTime baseUpdatedAt = DateTime.utc(2024, 1, 1, 12, 0, 0);

  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late LearningProgressRepository repository;

  /// Creates a [LearningProgress] with accuracy consistent with
  /// `(score / maxScore) * 100`.
  ///
  /// Explicitly supplied timestamps are always used exactly as provided — no
  /// clamping, normalisation, or repair is performed. Callers that supply
  /// inconsistent timestamps will receive an invalid model on purpose, which
  /// allows tests to exercise validation paths.
  ///
  /// Resolution rules for [completedAt]:
  /// - If [completedAt] is explicitly provided, that exact value is preserved,
  ///   regardless of [isCompleted]. This intentionally allows tests to
  ///   construct inconsistent models (e.g. `isCompleted == false` with a
  ///   non-null `completedAt`) when testing invalid-input handling.
  /// - If [completedAt] is not provided and [isCompleted] is `true`,
  ///   `baseCompletedAt` is used.
  /// - If [completedAt] is not provided and [isCompleted] is `false`, `null`
  ///   is used.
  ///
  /// Resolution rules for [createdAt] and [updatedAt]:
  /// - If supplied, they are used as-is.
  /// - Otherwise, `baseCreatedAt` and `baseUpdatedAt` are used respectively.
  LearningProgress buildProgress({
    String id = 'tmp-id',
    String child = childId,
    int score = 8,
    int maxScore = 10,
    LearningActivityType activityType = LearningActivityType.alphabet,
    String activityId = 'A',
    bool isCompleted = true,
    LearningAttemptStatus status = LearningAttemptStatus.completed,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    final double accuracy = (score / maxScore) * 100.0;

    final DateTime resolvedCreatedAt = createdAt ?? baseCreatedAt;
    final DateTime resolvedUpdatedAt = updatedAt ?? baseUpdatedAt;

    final DateTime? resolvedCompletedAt =
        completedAt ?? (isCompleted ? baseCompletedAt : null);

    return LearningProgress(
      id: id,
      childId: child,
      activityType: activityType,
      activityId: activityId,
      score: score,
      maxScore: maxScore,
      accuracy: accuracy,
      isCompleted: isCompleted,
      starsEarned: 2,
      status: status,
      createdAt: resolvedCreatedAt,
      updatedAt: resolvedUpdatedAt,
      completedAt: resolvedCompletedAt,
    );
  }

  /// Seeds `users/{uid}/children/{childId}` so ownership verification passes.
  Future<void> seedChild(String uid, String id) async {
    await firestore
        .collection('users')
        .doc(uid)
        .collection('children')
        .doc(id)
        .set({'name': 'Test Child', 'id': id});
  }

  /// Direct read of raw progress document data, bypassing the model.
  Future<Map<String, dynamic>?> rawProgressDoc(
    String uid,
    String id,
    String progressId,
  ) async {
    final snap = await firestore
        .collection('users')
        .doc(uid)
        .collection('children')
        .doc(id)
        .collection('progress')
        .doc(progressId)
        .get();
    return snap.data();
  }

  /// Seeds a raw progress document directly (used to simulate records that
  /// the repository did not create, and records owned by another user).
  Future<void> seedRawProgress({
    required String uid,
    required String id,
    required LearningProgress progress,
  }) async {
    await firestore
        .collection('users')
        .doc(uid)
        .collection('children')
        .doc(id)
        .collection('progress')
        .doc(progress.id)
        .set(progress.toMap());
  }

  // ---------------------------------------------------------------------------
  // Setup
  // ---------------------------------------------------------------------------

  setUp(() async {
    firestore = FakeFirebaseFirestore();

    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: userId, email: 'user1@example.com'),
    );

    repository = LearningProgressRepository(firestore: firestore, auth: auth);

    await seedChild(userId, childId);
    await seedChild(userId, otherChildId);
    await seedChild(otherUserId, childId);
  });

  // ---------------------------------------------------------------------------
  // 1. Unauthenticated access
  // ---------------------------------------------------------------------------

  group('unauthenticated access', () {
    setUp(() {
      auth = MockFirebaseAuth(signedIn: false);
      repository = LearningProgressRepository(firestore: firestore, auth: auth);
    });

    test('createProgress throws when no user is authenticated', () async {
      await expectLater(
        repository.createProgress(childId: childId, progress: buildProgress()),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });

    test('getProgressById throws when no user is authenticated', () async {
      await expectLater(
        repository.getProgressById(childId: childId, progressId: 'p1'),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });

    test('getAllProgress throws when no user is authenticated', () async {
      await expectLater(
        repository.getAllProgress(childId: childId),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });

    test('updateProgress throws when no user is authenticated', () async {
      await expectLater(
        repository.updateProgress(
          childId: childId,
          progress: buildProgress(id: 'p1'),
        ),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });

    test('deleteProgress throws when no user is authenticated', () async {
      await expectLater(
        repository.deleteProgress(childId: childId, progressId: 'p1'),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Child ownership verification
  // ---------------------------------------------------------------------------

  group('child ownership verification', () {
    test(
      'createProgress throws when child does not exist under user',
      () async {
        await expectLater(
          repository.createProgress(
            childId: 'missing-child',
            progress: buildProgress(child: 'missing-child'),
          ),
          throwsA(isA<ProgressRepositoryException>()),
        );
      },
    );

    test(
      'getProgressById throws when child does not exist under user',
      () async {
        await expectLater(
          repository.getProgressById(
            childId: 'missing-child',
            progressId: 'p1',
          ),
          throwsA(isA<ProgressRepositoryException>()),
        );
      },
    );

    test(
      'getAllProgress throws when child does not exist under user',
      () async {
        await expectLater(
          repository.getAllProgress(childId: 'missing-child'),
          throwsA(isA<ProgressRepositoryException>()),
        );
      },
    );

    test(
      'updateProgress throws when child does not exist under user',
      () async {
        await expectLater(
          repository.updateProgress(
            childId: 'missing-child',
            progress: buildProgress(id: 'p1', child: 'missing-child'),
          ),
          throwsA(isA<ProgressRepositoryException>()),
        );
      },
    );

    test(
      'deleteProgress throws when child does not exist under user',
      () async {
        await expectLater(
          repository.deleteProgress(childId: 'missing-child', progressId: 'p1'),
          throwsA(isA<ProgressRepositoryException>()),
        );
      },
    );

    test('empty childId is rejected', () async {
      await expectLater(
        repository.getAllProgress(childId: '   '),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });

    test('empty progressId is rejected', () async {
      await expectLater(
        repository.getProgressById(childId: childId, progressId: ''),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 3. createProgress — generated document ID and persistence
  // ---------------------------------------------------------------------------

  group('createProgress', () {
    test(
      'assigns a generated Firestore document ID and persists the record',
      () async {
        final input = buildProgress(child: childId);

        final created = await repository.createProgress(
          childId: childId,
          progress: input,
        );

        expect(created.id, isNotEmpty);
        expect(created.id, isNot(equals(input.id)));
        expect(created.childId, childId);
        expect(created.score, input.score);
        expect(created.maxScore, input.maxScore);
        expect(created.accuracy, closeTo(input.accuracy, 1e-9));

        final raw = await rawProgressDoc(userId, childId, created.id);
        expect(raw, isNotNull);
        expect(raw!.containsKey('id'), isFalse);
        expect(raw['childId'], childId);
        expect(raw['score'], input.score);
        expect(raw['maxScore'], input.maxScore);
        expect(
          (raw['accuracy'] as num).toDouble(),
          closeTo(input.accuracy, 1e-9),
        );
      },
    );

    test('rejects progress with childId mismatching the request', () async {
      final input = buildProgress(child: otherChildId);

      await expectLater(
        repository.createProgress(childId: childId, progress: input),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });

    test('rejects invalid model data', () async {
      // Intentionally invalid: isCompleted == true but status == inProgress,
      // and completedAt == null despite the record claiming completion.
      final invalid = LearningProgress(
        id: 'tmp',
        childId: childId,
        activityType: LearningActivityType.alphabet,
        activityId: 'A',
        score: 5,
        maxScore: 10,
        accuracy: 50.0,
        isCompleted: true,
        starsEarned: 2,
        status: LearningAttemptStatus.inProgress,
        createdAt: DateTime.utc(2024, 1, 1, 10, 0, 0),
        updatedAt: DateTime.utc(2024, 1, 1, 12, 0, 0),
        completedAt: null,
      );

      await expectLater(
        repository.createProgress(childId: childId, progress: invalid),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 4. getProgressById
  // ---------------------------------------------------------------------------

  group('getProgressById', () {
    test('returns the record when it exists', () async {
      final created = await repository.createProgress(
        childId: childId,
        progress: buildProgress(activityId: 'B'),
      );

      final fetched = await repository.getProgressById(
        childId: childId,
        progressId: created.id,
      );

      expect(fetched, isNotNull);
      expect(fetched!.id, created.id);
      expect(fetched.childId, childId);
      expect(fetched.activityId, 'B');
      expect(fetched.score, created.score);
      expect(fetched.accuracy, closeTo(created.accuracy, 1e-9));
    });

    test('returns null for a missing record', () async {
      final result = await repository.getProgressById(
        childId: childId,
        progressId: 'does-not-exist',
      );
      expect(result, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // 5. getAllProgress
  // ---------------------------------------------------------------------------

  group('getAllProgress', () {
    test('returns an empty list for an empty collection', () async {
      final result = await repository.getAllProgress(childId: childId);
      expect(result, isEmpty);
    });

    test('returns multiple records sorted by updatedAt descending', () async {
      // Each record is completed and valid. Timestamps are chosen so that
      // createdAt <= completedAt <= updatedAt for each, and the three
      // updatedAt values are distinct for deterministic ordering.
      final older = buildProgress(
        child: childId,
        activityId: 'old',
        createdAt: DateTime.utc(2024, 1, 1, 8, 0, 0),
        completedAt: DateTime.utc(2024, 1, 1, 9, 0, 0),
        updatedAt: DateTime.utc(2024, 1, 1, 10, 0, 0),
      );
      final newer = buildProgress(
        child: childId,
        activityId: 'new',
        createdAt: DateTime.utc(2024, 1, 1, 10, 0, 0),
        completedAt: DateTime.utc(2024, 1, 1, 11, 0, 0),
        updatedAt: DateTime.utc(2024, 1, 1, 12, 0, 0),
      );
      final middle = buildProgress(
        child: childId,
        activityId: 'mid',
        createdAt: DateTime.utc(2024, 1, 1, 9, 0, 0),
        completedAt: DateTime.utc(2024, 1, 1, 10, 0, 0),
        updatedAt: DateTime.utc(2024, 1, 1, 11, 0, 0),
      );

      await repository.createProgress(childId: childId, progress: older);
      await repository.createProgress(childId: childId, progress: newer);
      await repository.createProgress(childId: childId, progress: middle);

      final result = await repository.getAllProgress(childId: childId);

      expect(result, hasLength(3));
      expect(result[0].activityId, 'new');
      expect(result[1].activityId, 'mid');
      expect(result[2].activityId, 'old');

      final rawIds = await firestore
          .collection('users')
          .doc(userId)
          .collection('children')
          .doc(childId)
          .collection('progress')
          .get()
          .then((s) => s.docs.map((d) => d.id).toSet());
      expect(result.map((p) => p.id).toSet(), equals(rawIds));
    });

    test('does not include records from a different child', () async {
      await repository.createProgress(
        childId: childId,
        progress: buildProgress(child: childId, activityId: 'mine'),
      );
      await repository.createProgress(
        childId: otherChildId,
        progress: buildProgress(child: otherChildId, activityId: 'other'),
      );

      final result = await repository.getAllProgress(childId: childId);
      expect(result, hasLength(1));
      expect(result.single.activityId, 'mine');
    });
  });

  // ---------------------------------------------------------------------------
  // 6. updateProgress — success
  // ---------------------------------------------------------------------------

  group('updateProgress — success', () {
    test(
      'updates an existing record and preserves createdAt and childId',
      () async {
        final original = buildProgress(
          child: childId,
          score: 8,
          maxScore: 10,
          isCompleted: true,
          status: LearningAttemptStatus.completed,
          createdAt: baseCreatedAt,
          completedAt: baseCompletedAt,
          updatedAt: baseUpdatedAt,
        );

        final created = await repository.createProgress(
          childId: childId,
          progress: original,
        );

        final updated = buildProgress(
          id: created.id,
          child: childId,
          score: 9,
          maxScore: 10,
          isCompleted: true,
          status: LearningAttemptStatus.completed,
          createdAt: created.createdAt,
          completedAt: DateTime.utc(2024, 1, 1, 12, 30, 0),
          updatedAt: DateTime.utc(2024, 1, 1, 13, 0, 0),
        );

        await repository.updateProgress(childId: childId, progress: updated);

        final fetched = await repository.getProgressById(
          childId: childId,
          progressId: created.id,
        );

        expect(fetched, isNotNull);
        expect(fetched!.score, 9);
        expect(fetched.maxScore, 10);
        expect(fetched.accuracy, closeTo(90.0, 1e-9));
        expect(fetched.childId, childId);
        expect(fetched.createdAt.toUtc(), created.createdAt.toUtc());
        expect(fetched.completedAt, isNotNull);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // 7. updateProgress — missing document
  // ---------------------------------------------------------------------------

  group('updateProgress — missing document', () {
    test('throws when the target document does not exist', () async {
      await expectLater(
        repository.updateProgress(
          childId: childId,
          progress: buildProgress(id: 'missing-progress', child: childId),
        ),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 8. updateProgress — immutable childId and createdAt
  // ---------------------------------------------------------------------------

  group('updateProgress — immutable fields', () {
    test('rejects a change to childId', () async {
      final created = await repository.createProgress(
        childId: childId,
        progress: buildProgress(child: childId),
      );

      // Intentionally mismatched: child is otherChildId, while the update
      // is issued under childId. The repository must reject this before the
      // write reaches Firestore.
      final tampered = buildProgress(
        id: created.id,
        child: otherChildId,
        createdAt: created.createdAt,
        updatedAt: DateTime.utc(2024, 1, 2),
      );

      await expectLater(
        repository.updateProgress(childId: childId, progress: tampered),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });

    test('rejects a change to createdAt', () async {
      final created = await repository.createProgress(
        childId: childId,
        progress: buildProgress(child: childId),
      );

      // Intentionally tampered createdAt. All other fields are valid.
      final tampered = buildProgress(
        id: created.id,
        child: childId,
        createdAt: DateTime.utc(2020, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 2),
      );

      await expectLater(
        repository.updateProgress(childId: childId, progress: tampered),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 9. updateProgress — completedAt deletion
  // ---------------------------------------------------------------------------

  group('updateProgress — completedAt deletion', () {
    test(
      'removes completedAt from Firestore when the model sets it to null',
      () async {
        // Valid completed record with a non-null completedAt.
        final completed = buildProgress(
          child: childId,
          isCompleted: true,
          status: LearningAttemptStatus.completed,
          createdAt: baseCreatedAt,
          completedAt: baseCompletedAt,
          updatedAt: baseUpdatedAt,
        );

        final created = await repository.createProgress(
          childId: childId,
          progress: completed,
        );

        final before = await rawProgressDoc(userId, childId, created.id);
        expect(before, isNotNull);
        expect(before!.containsKey('completedAt'), isTrue);
        expect(before['completedAt'], isNotNull);

        // Valid in-progress record (isCompleted == false, status == inProgress,
        // completedAt == null) with the same identity and immutable fields.
        final inProgress = buildProgress(
          id: created.id,
          child: childId,
          score: 3,
          maxScore: 10,
          isCompleted: false,
          status: LearningAttemptStatus.inProgress,
          createdAt: created.createdAt,
          updatedAt: DateTime.utc(2024, 1, 1, 13, 0, 0),
          completedAt: null,
        );

        await repository.updateProgress(childId: childId, progress: inProgress);

        final after = await rawProgressDoc(userId, childId, created.id);
        expect(after, isNotNull);
        expect(after!.containsKey('completedAt'), isFalse);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // 10. deleteProgress
  // ---------------------------------------------------------------------------

  group('deleteProgress', () {
    test('deletes an existing record', () async {
      final created = await repository.createProgress(
        childId: childId,
        progress: buildProgress(child: childId),
      );

      await repository.deleteProgress(childId: childId, progressId: created.id);

      final raw = await rawProgressDoc(userId, childId, created.id);
      expect(raw, isNull);

      final fetched = await repository.getProgressById(
        childId: childId,
        progressId: created.id,
      );
      expect(fetched, isNull);
    });

    test('throws when the target document does not exist', () async {
      await expectLater(
        repository.deleteProgress(
          childId: childId,
          progressId: 'missing-progress',
        ),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 11. Invalid input — childId mismatch and invalid IDs
  // ---------------------------------------------------------------------------

  group('invalid input', () {
    test(
      'updateProgress rejects childId mismatch between model and argument',
      () async {
        final created = await repository.createProgress(
          childId: childId,
          progress: buildProgress(child: childId),
        );

        final mismatched = buildProgress(
          id: created.id,
          child: otherChildId,
          createdAt: created.createdAt,
          updatedAt: DateTime.utc(2024, 1, 2),
        );

        await expectLater(
          repository.updateProgress(childId: childId, progress: mismatched),
          throwsA(isA<ProgressRepositoryException>()),
        );
      },
    );

    test('updateProgress rejects an empty progress id', () async {
      final invalid = buildProgress(id: '   ', child: childId);
      await expectLater(
        repository.updateProgress(childId: childId, progress: invalid),
        throwsA(isA<ProgressRepositoryException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 12. Cross-user isolation
  // ---------------------------------------------------------------------------

  group('cross-user isolation', () {
    test("cannot read another user's child progress", () async {
      // Foreign user owns a child with the same ID and a progress record.
      final foreignProgress = buildProgress(
        id: 'foreign-progress',
        child: childId,
      );
      await seedRawProgress(
        uid: otherUserId,
        id: childId,
        progress: foreignProgress,
      );

      // The authenticated user also has a child with the same ID, but that
      // child does not own the foreign progress document.
      final result = await repository.getProgressById(
        childId: childId,
        progressId: 'foreign-progress',
      );
      expect(result, isNull);

      // getAllProgress must not surface the foreign record either.
      final all = await repository.getAllProgress(childId: childId);
      expect(all.where((p) => p.id == 'foreign-progress'), isEmpty);
    });

    test("cannot update another user's progress via own child path", () async {
      await seedRawProgress(
        uid: otherUserId,
        id: childId,
        progress: buildProgress(id: 'foreign-progress', child: childId),
      );

      // Target the same doc ID under the authenticated user's child path;
      // it does not exist there, so update must fail.
      final attempted = buildProgress(
        id: 'foreign-progress',
        child: childId,
        updatedAt: DateTime.utc(2024, 1, 2),
      );

      await expectLater(
        repository.updateProgress(childId: childId, progress: attempted),
        throwsA(isA<ProgressRepositoryException>()),
      );

      // Foreign record remains intact.
      final foreign = await rawProgressDoc(
        otherUserId,
        childId,
        'foreign-progress',
      );
      expect(foreign, isNotNull);
    });

    test("cannot delete another user's progress via own child path", () async {
      await seedRawProgress(
        uid: otherUserId,
        id: childId,
        progress: buildProgress(id: 'foreign-progress', child: childId),
      );

      await expectLater(
        repository.deleteProgress(
          childId: childId,
          progressId: 'foreign-progress',
        ),
        throwsA(isA<ProgressRepositoryException>()),
      );

      // Foreign record remains intact.
      final foreign = await rawProgressDoc(
        otherUserId,
        childId,
        'foreign-progress',
      );
      expect(foreign, isNotNull);
    });
  });
}
