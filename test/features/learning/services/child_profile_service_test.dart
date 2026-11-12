import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toddl_ar/features/learning/models/child_profile.dart';
import 'package:toddl_ar/features/learning/repositories/child_profile_repository.dart';
import 'package:toddl_ar/features/learning/services/child_profile_service.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late ChildProfileRepository repository;
  late ChildProfileService service;

  setUp(() {
    firestore = FakeFirebaseFirestore();

    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'service-test-user'),
    );

    repository = ChildProfileRepository(firestore: firestore, auth: auth);

    service = ChildProfileService(repository: repository);
  });

  group('ChildProfileService', () {
    test('creates a valid profile after trimming the name', () async {
      final profile = await service.createProfile(
        displayName: '  Ali  ',
        ageInYears: 3,
      );

      expect(profile.displayName, 'Ali');
      expect(profile.ageInYears, 3);
      expect(profile.learningLevel, LearningLevel.levelOne);

      final saved = await repository.getProfile(profile.id);
      expect(saved, isNotNull);
      expect(saved!.displayName, 'Ali');
    });

    test('rejects an empty name without saving a profile', () async {
      await expectLater(
        service.createProfile(displayName: '   ', ageInYears: 3),
        throwsArgumentError,
      );

      expect(await service.getProfiles(), isEmpty);
    });

    test('rejects an age outside the supported range', () async {
      await expectLater(
        service.createProfile(displayName: 'Ali', ageInYears: 6),
        throwsArgumentError,
      );

      expect(await service.getProfiles(), isEmpty);
    });

    test('loads a profile by its ID', () async {
      final created = await service.createProfile(
        displayName: 'Sara',
        ageInYears: 4,
      );

      final loaded = await service.getProfile(created.id);

      expect(loaded, isNotNull);
      expect(loaded!.displayName, 'Sara');
      expect(loaded.learningLevel, LearningLevel.levelTwo);
    });

    test('returns all profiles for the current user', () async {
      await service.createProfile(displayName: 'Ali', ageInYears: 3);
      await service.createProfile(displayName: 'Sara', ageInYears: 5);

      final profiles = await service.getProfiles();

      expect(profiles, hasLength(2));
    });

    test('updates a profile through the repository', () async {
      final created = await service.createProfile(
        displayName: 'Ali',
        ageInYears: 3,
      );

      final edited = created.copyWith(displayName: 'Ali Khan', ageInYears: 4);

      final updated = await service.updateProfile(edited);
      final loaded = await service.getProfile(created.id);

      expect(updated.displayName, 'Ali Khan');
      expect(updated.learningLevel, LearningLevel.levelTwo);
      expect(loaded!.displayName, 'Ali Khan');
    });

    test('deletes a profile through the repository', () async {
      final created = await service.createProfile(
        displayName: 'Ali',
        ageInYears: 3,
      );

      await service.deleteProfile(created.id);

      expect(await service.getProfile(created.id), isNull);
    });

    test('rejects operations when the user is signed out', () async {
      await auth.signOut();

      await expectLater(service.getProfiles(), throwsA(isA<StateError>()));
    });
  });
}
