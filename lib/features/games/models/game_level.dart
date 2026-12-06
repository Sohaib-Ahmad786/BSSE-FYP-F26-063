// lib/features/games/models/game_level.dart

import 'game_question.dart';

/// Difficulty rating for a [GameLevel].
///
/// The [name] of each enum value is persisted in Firestore, so these names are
/// part of the storage contract and must remain stable across releases.
enum GameDifficulty { easy, medium, hard }

/// One level within the Alphabet Adventure progression.
///
/// A level groups a sequence of [GameQuestionType]-typed questions and carries
/// the presentation, gating, and assessment metadata the game engine needs to
/// run it. The model is plain Dart — no Firebase or Flutter dependency — so it
/// can be reused by tests, seed scripts, and any future storage backend.
///
/// Immutable. All fields are `final`.
class GameLevel {
  const GameLevel({
    required this.id,
    required this.titleEn,
    required this.titleUr,
    required this.descriptionEn,
    required this.descriptionUr,
    required this.levelNumber,
    required this.questionType,
    required this.totalQuestions,
    this.passingPercentage = 80,
    required this.difficulty,
    required this.minAge,
    required this.maxAge,
    required this.isFinalAssessment,
    this.requiredStars,
    this.prerequisiteLevelId,
  });

  /// Stable identifier for the level. Stored in Firestore as the document
  /// body field `id`; the document ID itself may match or differ.
  final String id;

  final String titleEn;
  final String titleUr;
  final String descriptionEn;
  final String descriptionUr;

  /// 1-based position in the progression. Must be positive.
  final int levelNumber;

  /// The primary question type this level uses. Uses the existing
  /// [GameQuestionType] enum from `game_question.dart`; do not redefine it.
  final GameQuestionType questionType;

  /// Number of questions the level is authored to contain. Must be > 0.
  final int totalQuestions;

  /// Minimum percentage of correct first attempts required to pass.
  /// Must be between 1 and 100 inclusive.
  final int passingPercentage;

  final GameDifficulty difficulty;

  /// Inclusive lower bound of the child age range this level targets.
  final int minAge;

  /// Inclusive upper bound of the child age range this level targets.
  final int maxAge;

  /// Whether this level is a final assessment rather than a practice level.
  final bool isFinalAssessment;

  /// Optional number of stars a child must have earned before this level
  /// unlocks. When non-null, must be >= 0.
  final int? requiredStars;

  /// Optional ID of the level that must be completed before this one.
  /// When non-null, must not equal [id].
  final String? prerequisiteLevelId;

  /// Serializes this level to a Firestore-friendly map.
  ///
  /// Enum values ([questionType], [difficulty]) are stored by `.name` so they
  /// remain stable regardless of source ordering. Optional fields are written
  /// as `null` when absent so the schema stays uniform.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'titleEn': titleEn,
      'titleUr': titleUr,
      'descriptionEn': descriptionEn,
      'descriptionUr': descriptionUr,
      'levelNumber': levelNumber,
      'questionType': questionType.name,
      'totalQuestions': totalQuestions,
      'passingPercentage': passingPercentage,
      'difficulty': difficulty.name,
      'minAge': minAge,
      'maxAge': maxAge,
      'isFinalAssessment': isFinalAssessment,
      'requiredStars': requiredStars,
      'prerequisiteLevelId': prerequisiteLevelId,
    };
  }

  /// Safely reconstructs a level from a Firestore map.
  ///
  /// Required fields are strictly validated; a missing or wrong-typed required
  /// field raises [FormatException] rather than silently producing a broken
  /// level. Unknown enum strings fall back to safe defaults:
  /// - [questionType] → [GameQuestionType.mixedChallenge]
  /// - [difficulty]   → [GameDifficulty.easy]
  /// This matches the "forward-compatible reader" pattern used in
  /// `game_question.dart`.
  factory GameLevel.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final titleEn = map['titleEn'];
    final titleUr = map['titleUr'];
    final descriptionEn = map['descriptionEn'];
    final descriptionUr = map['descriptionUr'];
    final levelNumberRaw = map['levelNumber'];
    final questionTypeRaw = map['questionType'];
    final totalQuestionsRaw = map['totalQuestions'];
    final passingPercentageRaw = map['passingPercentage'];
    final difficultyRaw = map['difficulty'];
    final minAgeRaw = map['minAge'];
    final maxAgeRaw = map['maxAge'];
    final isFinalAssessmentRaw = map['isFinalAssessment'];
    final requiredStarsRaw = map['requiredStars'];
    final prerequisiteLevelIdRaw = map['prerequisiteLevelId'];

    if (id is! String || id.isEmpty) {
      throw const FormatException(
        'GameLevel.fromMap: "id" must be a non-empty string.',
      );
    }
    if (titleEn is! String) {
      throw const FormatException(
        'GameLevel.fromMap: "titleEn" must be a string.',
      );
    }
    if (titleUr is! String) {
      throw const FormatException(
        'GameLevel.fromMap: "titleUr" must be a string.',
      );
    }
    if (descriptionEn is! String) {
      throw const FormatException(
        'GameLevel.fromMap: "descriptionEn" must be a string.',
      );
    }
    if (descriptionUr is! String) {
      throw const FormatException(
        'GameLevel.fromMap: "descriptionUr" must be a string.',
      );
    }
    if (levelNumberRaw is! int) {
      throw const FormatException(
        'GameLevel.fromMap: "levelNumber" must be an integer.',
      );
    }
    if (totalQuestionsRaw is! int) {
      throw const FormatException(
        'GameLevel.fromMap: "totalQuestions" must be an integer.',
      );
    }
    if (passingPercentageRaw is! int) {
      throw const FormatException(
        'GameLevel.fromMap: "passingPercentage" must be an integer.',
      );
    }
    if (minAgeRaw is! int) {
      throw const FormatException(
        'GameLevel.fromMap: "minAge" must be an integer.',
      );
    }
    if (maxAgeRaw is! int) {
      throw const FormatException(
        'GameLevel.fromMap: "maxAge" must be an integer.',
      );
    }
    if (isFinalAssessmentRaw is! bool) {
      throw const FormatException(
        'GameLevel.fromMap: "isFinalAssessment" must be a boolean.',
      );
    }

    // Optional fields: coerce wrong types to null rather than throwing, so a
    // document written by an older client with a stray value still loads.
    final requiredStars = requiredStarsRaw is int ? requiredStarsRaw : null;
    final prerequisiteLevelId = prerequisiteLevelIdRaw is String
        ? prerequisiteLevelIdRaw
        : null;

    return GameLevel(
      id: id,
      titleEn: titleEn,
      titleUr: titleUr,
      descriptionEn: descriptionEn,
      descriptionUr: descriptionUr,
      levelNumber: levelNumberRaw,
      questionType: _parseQuestionType(questionTypeRaw),
      totalQuestions: totalQuestionsRaw,
      passingPercentage: passingPercentageRaw,
      difficulty: _parseDifficulty(difficultyRaw),
      minAge: minAgeRaw,
      maxAge: maxAgeRaw,
      isFinalAssessment: isFinalAssessmentRaw,
      requiredStars: requiredStars,
      prerequisiteLevelId: prerequisiteLevelId,
    );
  }

  static GameQuestionType _parseQuestionType(Object? raw) {
    if (raw is! String) return GameQuestionType.mixedChallenge;
    for (final t in GameQuestionType.values) {
      if (t.name == raw) return t;
    }
    return GameQuestionType.mixedChallenge;
  }

  static GameDifficulty _parseDifficulty(Object? raw) {
    if (raw is! String) return GameDifficulty.easy;
    for (final d in GameDifficulty.values) {
      if (d.name == raw) return d;
    }
    return GameDifficulty.easy;
  }

  /// Returns a [List] of human-readable problems with this level, or an empty
  /// list when the level is structurally valid.
  ///
  /// This is a pure, side-effect-free check intended for use by validators,
  /// seed scripts, and unit tests. It does not repair data; callers decide
  /// what to do with an invalid level.
  ///
  /// The checks performed are:
  /// - [id] is non-empty.
  /// - [titleEn] is non-empty.
  /// - [titleUr] is non-empty.
  /// - [levelNumber] is positive.
  /// - [totalQuestions] is greater than zero.
  /// - [passingPercentage] is between 1 and 100 inclusive.
  /// - [minAge] and [maxAge] are non-negative and `minAge <= maxAge`.
  /// - [requiredStars], when non-null, is not negative.
  /// - [prerequisiteLevelId], when non-null, is not equal to [id].
  List<String> validate() {
    final errors = <String>[];

    if (id.isEmpty) {
      errors.add('Level id must not be empty.');
    }
    if (titleEn.isEmpty) {
      errors.add('English title must not be empty.');
    }
    if (titleUr.isEmpty) {
      errors.add('Urdu title must not be empty.');
    }
    if (levelNumber <= 0) {
      errors.add('Level number must be positive.');
    }
    if (totalQuestions <= 0) {
      errors.add('Total questions must be greater than zero.');
    }
    if (passingPercentage < 1 || passingPercentage > 100) {
      errors.add('Passing percentage must be between 1 and 100 inclusive.');
    }
    if (minAge < 0) {
      errors.add('Minimum age must not be negative.');
    }
    if (maxAge < 0) {
      errors.add('Maximum age must not be negative.');
    }
    if (minAge >= 0 && maxAge >= 0 && minAge > maxAge) {
      errors.add('Minimum age must not exceed maximum age.');
    }

    final stars = requiredStars;
    if (stars != null && stars < 0) {
      errors.add('Required stars must not be negative when provided.');
    }

    final prerequisite = prerequisiteLevelId;
    if (prerequisite != null && prerequisite == id) {
      errors.add('Prerequisite level id must not equal this level\'s own id.');
    }

    return errors;
  }

  /// Convenience predicate: `true` when [validate] reports no problems.
  bool isValid() => validate().isEmpty;

  @override
  String toString() =>
      'GameLevel(id: $id, levelNumber: $levelNumber, '
      'questionType: ${questionType.name}, difficulty: ${difficulty.name}, '
      'totalQuestions: $totalQuestions)';
}
