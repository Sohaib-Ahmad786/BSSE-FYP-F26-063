
enum LearningLevel {
  levelOne,
  levelTwo,
  levelThree;

  String get storageKey {
    switch (this) {
      case LearningLevel.levelOne:
        return 'level_1';
      case LearningLevel.levelTwo:
        return 'level_2';
      case LearningLevel.levelThree:
        return 'level_3';
    }
  }

  static LearningLevel? fromAge(int age) {
    if (age < 2 || age > 5) return null;
    if (age <= 3) return LearningLevel.levelOne;
    if (age == 4) return LearningLevel.levelTwo;
    return LearningLevel.levelThree;
  }

  static LearningLevel? fromStorageKey(String? key) {
    switch (key) {
      case 'level_1':
        return LearningLevel.levelOne;
      case 'level_2':
        return LearningLevel.levelTwo;
      case 'level_3':
        return LearningLevel.levelThree;
      default:
        return null;
    }
  }
}

class ChildProfile {
  static const int minAge = 2;
  static const int maxAge = 5;
  static const int maxDisplayNameLength = 24;

  final String id;
  final String displayName;
  final int ageInYears;
  final LearningLevel learningLevel;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ChildProfile({
    required this.id,
    required this.displayName,
    required this.ageInYears,
    required this.learningLevel,
    required this.createdAt,
    required this.updatedAt,
  });

  static Map<String, String> validate({
    required String displayName,
    required int ageInYears,
  }) {
    final errors = <String, String>{};
    final name = displayName.trim();

    if (name.isEmpty) {
      errors['displayName'] = 'Name is required.';
    } else if (name.length > maxDisplayNameLength) {
      errors['displayName'] = 'Name must be 24 characters or fewer.';
    }

    if (ageInYears < minAge || ageInYears > maxAge) {
      errors['ageInYears'] = 'Age must be between 2 and 5.';
    }

    return errors;
  }

  factory ChildProfile.create({
    required String id,
    required String displayName,
    required int ageInYears,
    DateTime? now,
  }) {
    final errors = validate(
      displayName: displayName,
      ageInYears: ageInYears,
    );

    if (errors.isNotEmpty) {
      throw ArgumentError('Invalid child profile: $errors');
    }

    final level = LearningLevel.fromAge(ageInYears);
    if (level == null) {
      throw ArgumentError.value(ageInYears, 'ageInYears');
    }

    final timestamp = (now ?? DateTime.now()).toUtc();

    return ChildProfile(
      id: id,
      displayName: displayName.trim(),
      ageInYears: ageInYears,
      learningLevel: level,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'ageInYears': ageInYears,
      'learningLevel': learningLevel.storageKey,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory ChildProfile.fromMap(
      String id,
      Map<String, dynamic> map,
      ) {
    final name = map['displayName'];
    final age = map['ageInYears'];
    final levelKey = map['learningLevel'];
    final created = map['createdAt'];
    final updated = map['updatedAt'];

    if (name is! String ||
        age is! int ||
        levelKey is! String ||
        created is! String ||
        updated is! String) {
      throw const FormatException('Invalid child profile data.');
    }

    final level = LearningLevel.fromStorageKey(levelKey);
    final expectedLevel = LearningLevel.fromAge(age);

    if (level == null || level != expectedLevel) {
      throw const FormatException('Invalid learning level for age.');
    }

    final errors = validate(
      displayName: name,
      ageInYears: age,
    );

    if (errors.isNotEmpty) {
      throw const FormatException('Child profile validation failed.');
    }

    final createdAt = DateTime.tryParse(created);
    final updatedAt = DateTime.tryParse(updated);

    if (createdAt == null || updatedAt == null) {
      throw const FormatException('Invalid profile timestamps.');
    }

    return ChildProfile(
      id: id,
      displayName: name.trim(),
      ageInYears: age,
      learningLevel: level,
      createdAt: createdAt.toUtc(),
      updatedAt: updatedAt.toUtc(),
    );
  }

  ChildProfile copyWith({
    String? displayName,
    int? ageInYears,
    DateTime? updatedAt,
  }) {
    final newName = displayName ?? this.displayName;
    final newAge = ageInYears ?? this.ageInYears;

    final errors = validate(
      displayName: newName,
      ageInYears: newAge,
    );

    if (errors.isNotEmpty) {
      throw ArgumentError('Invalid child profile: $errors');
    }

    final newLevel = LearningLevel.fromAge(newAge)!;

    return ChildProfile(
      id: id,
      displayName: newName.trim(),
      ageInYears: newAge,
      learningLevel: newLevel,
      createdAt: createdAt,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }
}
