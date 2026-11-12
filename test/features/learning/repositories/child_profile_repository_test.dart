
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toddl_ar/features/learning/repositories/child_profile_repository.dart';
import 'package:toddl_ar/features/learning/models/child_profile.dart';
void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late ChildProfileRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();

    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'test-user-123'),
    );

    repository = ChildProfileRepository(
      firestore: firestore,
      auth: auth,
    );
  });

  group('ChildProfileRepository', () {
    test('creates and retrieves a child profile', () async {
      final created = await repository.createProfile(
        displayName: 'Ali',
        ageInYears: 3,
      );

      expect(created.id, isNotEmpty);
      expect(created.displayName, 'Ali');
      expect(created.ageInYears, 3);

      final retrieved = await repository.getProfile(created.id);

      expect(retrieved, isNotNull);
      expect(retrieved!.id, created.id);
      expect(retrieved.displayName, 'Ali');
      expect(retrieved.learningLevel.storageKey, 'level_1');
    });

    test('returns null when a profile does not exist', () async {
      final result = await repository.getProfile('missing-child');

      expect(result, isNull);
    });

    test('returns all profiles for the signed-in user', () async {
      await repository.createProfile(
        displayName: 'Ali',
        ageInYears: 3,
      );

      await repository.createProfile(
        displayName: 'Sara',
        ageInYears: 4,
      );

      final profiles = await repository.getProfiles();

      expect(profiles, hasLength(2));
      expect(
        profiles.map((profile) => profile.displayName),
        containsAll(['Ali', 'Sara']),
      );
    });


    test('updates a profile and its updated timestamp', () async {
      final created = await repository.createProfile(
        displayName: 'Ali',
        ageInYears: 3,
      );

      final updated = created.copyWith(
        displayName: 'Ali Khan',
        ageInYears: 4,
      );

      final beforeUpdate = DateTime.now().toUtc();

      final saved = await repository.updateProfile(updated);

      final afterUpdate = DateTime.now().toUtc();

      final retrieved = await repository.getProfile(created.id);

      expect(saved.displayName, 'Ali Khan');
      expect(saved.ageInYears, 4);
      expect(saved.learningLevel.storageKey, 'level_2');

      expect(retrieved, isNotNull);
      expect(retrieved!.displayName, 'Ali Khan');
      expect(retrieved.ageInYears, 4);

      expect(
        saved.updatedAt.isBefore(beforeUpdate),
        isFalse,
      );

      expect(
        saved.updatedAt.isAfter(afterUpdate),
        isFalse,
      );

      expect(retrieved.updatedAt, saved.updatedAt);
      expect(saved.createdAt, created.createdAt);
    });



    test('throws when updating a missing profile', () async {
      final profile = ChildProfile.create(
        id: 'missing-child',
        displayName: 'Ali',
        ageInYears: 3,
      );

      await expectLater(
        repository.updateProfile(profile),
        throwsA(isA<StateError>()),
      );
    });


    test('deletes a profile', () async {
      final created = await repository.createProfile(
        displayName: 'Ali',
        ageInYears: 3,
      );

      await repository.deleteProfile(created.id);

      final retrieved = await repository.getProfile(created.id);

      expect(retrieved, isNull);
    });

    test('throws when deleting a missing profile', () async {
      await expectLater(
        repository.deleteProfile('missing-child'),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects profile operations when signed out', () async {
      await auth.signOut();

      await expectLater(
        repository.getProfiles(),
        throwsA(isA<StateError>()),
      );
    });

    test('stores profiles under the signed-in user UID', () async {
      final created = await repository.createProfile(
        displayName: 'Ali',
        ageInYears: 3,
      );

      final document = await firestore
          .collection('users')
          .doc('test-user-123')
          .collection('children')
          .doc(created.id)
          .get();

      expect(document.exists, isTrue);
      expect(document.data()!['displayName'], 'Ali');
    });
  });
}
