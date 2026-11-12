
import 'package:flutter_test/flutter_test.dart';
import 'package:toddl_ar/features/learning/models/child_profile.dart';

void main() {
  group('LearningLevel', () {
    test('maps ages to the correct learning level', () {
      expect(
        LearningLevel.fromAge(2),
        LearningLevel.levelOne,
      );
      expect(
        LearningLevel.fromAge(3),
        LearningLevel.levelOne,
      );
      expect(
        LearningLevel.fromAge(4),
        LearningLevel.levelTwo,
      );
      expect(
        LearningLevel.fromAge(5),
        LearningLevel.levelThree,
      );
    });

    test('rejects ages outside the supported range', () {
      expect(LearningLevel.fromAge(1), isNull);
      expect(LearningLevel.fromAge(6), isNull);
    });

    test('converts storage keys correctly', () {
      expect(
        LearningLevel.fromStorageKey('level_1'),
        LearningLevel.levelOne,
      );
      expect(
        LearningLevel.fromStorageKey('level_2'),
        LearningLevel.levelTwo,
      );
      expect(
        LearningLevel.fromStorageKey('level_3'),
        LearningLevel.levelThree,
      );
      expect(
        LearningLevel.fromStorageKey('unknown'),
        isNull,
      );
    });
  });

  group('ChildProfile validation', () {
    test('accepts a valid profile', () {
      final errors = ChildProfile.validate(
        displayName: 'Ali',
        ageInYears: 3,
      );

      expect(errors, isEmpty);
    });

    test('rejects an empty name', () {
      final errors = ChildProfile.validate(
        displayName: '   ',
        ageInYears: 3,
      );

      expect(errors.containsKey('displayName'), isTrue);
    });

    test('rejects a name longer than 24 characters', () {
      final errors = ChildProfile.validate(
        displayName: 'A' * 25,
        ageInYears: 3,
      );

      expect(errors.containsKey('displayName'), isTrue);
    });

    test('rejects ages outside 2 to 5', () {
      expect(
        ChildProfile.validate(
          displayName: 'Ali',
          ageInYears: 1,
        ).containsKey('ageInYears'),
        isTrue,
      );

      expect(
        ChildProfile.validate(
          displayName: 'Ali',
          ageInYears: 6,
        ).containsKey('ageInYears'),
        isTrue,
      );
    });
  });

  group('ChildProfile creation and serialization', () {
    final fixedTime = DateTime.utc(2026, 10, 27, 10);

    test('creates a profile with the correct level and timestamps', () {
      final profile = ChildProfile.create(
        id: 'child_1',
        displayName: '  Ali  ',
        ageInYears: 3,
        now: fixedTime,
      );

      expect(profile.id, 'child_1');
      expect(profile.displayName, 'Ali');
      expect(profile.ageInYears, 3);
      expect(profile.learningLevel, LearningLevel.levelOne);
      expect(profile.createdAt, fixedTime);
      expect(profile.updatedAt, fixedTime);
    });

    test('throws when creating a profile with invalid data', () {
      expect(
            () => ChildProfile.create(
          id: 'child_2',
          displayName: '',
          ageInYears: 3,
          now: fixedTime,
        ),
        throwsArgumentError,
      );

      expect(
            () => ChildProfile.create(
          id: 'child_3',
          displayName: 'Ali',
          ageInYears: 7,
          now: fixedTime,
        ),
        throwsArgumentError,
      );
    });

    test('converts a profile to a map and back', () {
      final original = ChildProfile.create(
        id: 'child_1',
        displayName: 'Ali',
        ageInYears: 4,
        now: fixedTime,
      );

      final restored = ChildProfile.fromMap(
        original.id,
        original.toMap(),
      );

      expect(restored.id, original.id);
      expect(restored.displayName, original.displayName);
      expect(restored.ageInYears, original.ageInYears);
      expect(restored.learningLevel, original.learningLevel);
      expect(restored.createdAt, original.createdAt);
      expect(restored.updatedAt, original.updatedAt);
    });

    test('rejects a learning level that does not match the age', () {
      final invalidData = {
        'displayName': 'Ali',
        'ageInYears': 4,
        'learningLevel': 'level_1',
        'createdAt': fixedTime.toIso8601String(),
        'updatedAt': fixedTime.toIso8601String(),
      };

      expect(
            () => ChildProfile.fromMap('child_1', invalidData),
        throwsFormatException,
      );
    });

    test('copyWith updates age and learning level together', () {
      final original = ChildProfile.create(
        id: 'child_1',
        displayName: 'Ali',
        ageInYears: 3,
        now: fixedTime,
      );

      final updated = original.copyWith(
        ageInYears: 4,
        updatedAt: fixedTime.add(const Duration(days: 1)),
      );

      expect(updated.ageInYears, 4);
      expect(updated.learningLevel, LearningLevel.levelTwo);
      expect(updated.createdAt, original.createdAt);
      expect(
        updated.updatedAt,
        fixedTime.add(const Duration(days: 1)),
      );
    });
  });
}
