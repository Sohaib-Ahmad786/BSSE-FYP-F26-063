// lib/features/games/data/game_levels_data.dart

import 'package:toddl_ar/features/games/models/game_level.dart';
import 'package:toddl_ar/features/games/models/game_question.dart';

/// Static configuration of the ten Alphabet Adventure levels.
///
/// This file is a *data source only*. It contains [GameLevel] metadata — no
/// questions, no repositories, no Firebase, no UI. Consumers (level list
/// screens, the session controller, the level-unlock service, seed scripts)
/// read from [GameLevelsData.allLevels] or use the lookup helpers below.
///
/// ## Language contract
/// Toddl-AR supports English and Urdu, but only English is displayed as
/// on-screen text. Urdu metadata ([GameLevel.titleUr],
/// [GameLevel.descriptionUr]) is retained for voice-over / spoken narration
/// only. This file stores that metadata; it does not implement voice
/// playback, language selection, TTS, or UI display. Those belong to
/// dedicated services.
///
/// ## Design contract
/// * Ten sequential levels numbered 1 through 10.
/// * Levels 1–9 teach one [GameQuestionType] each.
/// * Level 10 is the final assessment (`mixedChallenge`,
///   `isFinalAssessment: true`).
/// * IDs follow a stable, human-readable scheme: `level_01` … `level_10`.
/// * Difficulty progresses `easy` → `medium` → `hard`.
/// * Age ranges stay within the 3–6 target audience.
/// * Every non-first level carries a `prerequisiteLevelId` pointing to the
///   immediately preceding level.
/// * `passingPercentage` is left at the model default (80) for every level.
///
/// The list is declared `static const`, so the data is:
/// * compile-time constant (no runtime initialization cost),
/// * immutable (callers cannot mutate the source of truth), and
/// * safe to share across tests without cross-test state leakage.
class GameLevelsData {
  GameLevelsData._(); // Non-instantiable namespace.

  /// Every Alphabet Adventure level, in ascending `levelNumber` order.
  ///
  /// This list is the single source of truth for level metadata. It is
  /// `const`, so callers cannot add, remove, or replace entries.
  static const List<GameLevel> allLevels = <GameLevel>[
    // ---------------------------------------------------------------------
    // Level 1 — Uppercase/Lowercase familiarization (easy, ages 3–4)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_01',
      titleEn: 'Letters A–E',
      titleUr: 'انگریزی حروف A سے E تک',
      descriptionEn: 'Meet the first letters of the alphabet and learn to '
          'recognize their uppercase and lowercase forms.',
      descriptionUr: 'حروف تہجی کے پہلے حروف سے ملیں اور ان کی بڑی اور '
          'چھوٹی شکلیں پہچانیں۔',
      levelNumber: 1,
      questionType: GameQuestionType.uppercaseLowercase,
      totalQuestions: 10,
      difficulty: GameDifficulty.easy,
      minAge: 3,
      maxAge: 4,
      isFinalAssessment: false,
    ),

    // ---------------------------------------------------------------------
    // Level 2 — Picture matching (easy, ages 3–4)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_02',
      titleEn: 'Match the Picture',
      titleUr: 'تصویر ملائیں',
      descriptionEn: 'Match each letter with the picture that begins with '
          'that letter.',
      descriptionUr: 'ہر حرف کو اس تصویر سے ملائیں جو اس حرف سے شروع ہوتی ہے۔',
      levelNumber: 2,
      questionType: GameQuestionType.pictureMatch,
      totalQuestions: 10,
      difficulty: GameDifficulty.easy,
      minAge: 3,
      maxAge: 4,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_01',
    ),

    // ---------------------------------------------------------------------
    // Level 3 — Letter hunt (easy, ages 3–5)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_03',
      titleEn: 'Letter Hunt',
      titleUr: 'حرف ڈھونڈیں',
      descriptionEn: 'Hunt for the target letter among a small set of '
          'distractors.',
      descriptionUr: 'چھوٹے مجموعے میں سے مطلوبہ حرف تلاش کریں۔',
      levelNumber: 3,
      questionType: GameQuestionType.letterHunt,
      totalQuestions: 10,
      difficulty: GameDifficulty.easy,
      minAge: 3,
      maxAge: 5,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_02',
    ),

    // ---------------------------------------------------------------------
    // Level 4 — Listen and find (easy, ages 4–5)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_04',
      titleEn: 'Listen and Find',
      titleUr: 'سنیں اور ڈھونڈیں',
      descriptionEn: 'Listen to the letter name and tap the matching letter.',
      descriptionUr: 'حرف کا نام سنیں اور ملتا جلتا حرف چنیں۔',
      levelNumber: 4,
      questionType: GameQuestionType.listenAndFind,
      totalQuestions: 10,
      difficulty: GameDifficulty.easy,
      minAge: 4,
      maxAge: 5,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_03',
    ),

    // ---------------------------------------------------------------------
    // Level 5 — Missing letter (medium, ages 4–5)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_05',
      titleEn: 'Missing Letter',
      titleUr: 'گم شدہ حرف',
      descriptionEn: 'Spot the missing letter in a short sequence.',
      descriptionUr: 'چھوٹی ترتیب میں گم شدہ حرف تلاش کریں۔',
      levelNumber: 5,
      questionType: GameQuestionType.missingLetter,
      totalQuestions: 10,
      difficulty: GameDifficulty.medium,
      minAge: 4,
      maxAge: 5,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_04',
    ),

    // ---------------------------------------------------------------------
    // Level 6 — Alphabet sequence (medium, ages 4–6)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_06',
      titleEn: 'Alphabet Order',
      titleUr: 'حروف تہجی کی ترتیب',
      descriptionEn: 'Put letters back into the correct alphabetical order.',
      descriptionUr: 'حروف کو صحیح حروف تہجی کی ترتیب میں رکھیں۔',
      levelNumber: 6,
      questionType: GameQuestionType.alphabetSequence,
      totalQuestions: 10,
      difficulty: GameDifficulty.medium,
      minAge: 4,
      maxAge: 6,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_05',
    ),

    // ---------------------------------------------------------------------
    // Level 7 — Memory match (medium, ages 4–6)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_07',
      titleEn: 'Letter Memory',
      titleUr: 'حروف کی یادداشت',
      descriptionEn: 'Flip cards and remember the pairs of letters you have '
          'already seen.',
      descriptionUr: 'کارڈ پلٹیں اور جوڑوں کو یاد رکھیں جو آپ نے دیکھے ہیں۔',
      levelNumber: 7,
      questionType: GameQuestionType.memoryMatch,
      totalQuestions: 10,
      difficulty: GameDifficulty.medium,
      minAge: 4,
      maxAge: 6,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_06',
    ),

    // ---------------------------------------------------------------------
    // Level 8 — Letter tracing (hard, ages 5–6)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_08',
      titleEn: 'Trace the Letter',
      titleUr: 'حرف لکھیں',
      descriptionEn: 'Trace each letter with your finger to learn its shape.',
      descriptionUr: 'اپنی انگلی سے ہر حرف کو لکھ کر اس کی شکل سیکھیں۔',
      levelNumber: 8,
      questionType: GameQuestionType.letterTracing,
      totalQuestions: 10,
      difficulty: GameDifficulty.hard,
      minAge: 5,
      maxAge: 6,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_07',
    ),

    // ---------------------------------------------------------------------
    // Level 9 — Word builder (hard, ages 5–6)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_09',
      titleEn: 'Build a Word',
      titleUr: 'لفظ بنائیں',
      descriptionEn: 'Assemble letters to build short, familiar words.',
      descriptionUr: 'حروف کو ملا کر مختصر اور مانوس الفاظ بنائیں۔',
      levelNumber: 9,
      questionType: GameQuestionType.wordBuilder,
      totalQuestions: 10,
      difficulty: GameDifficulty.hard,
      minAge: 5,
      maxAge: 6,
      isFinalAssessment: false,
      prerequisiteLevelId: 'level_08',
    ),

    // ---------------------------------------------------------------------
    // Level 10 — Mixed final assessment (hard, ages 5–6)
    // ---------------------------------------------------------------------
    GameLevel(
      id: 'level_10',
      titleEn: 'Final Challenge',
      titleUr: 'آخری چیلنج',
      descriptionEn: 'A mix of every skill you have learned so far. Show what '
          'you know!',
      descriptionUr: 'اب تک سیکھی ہوئی تمام مہارتوں کا امتحان۔ اپنی صلاحیت '
          'دکھائیں!',
      levelNumber: 10,
      questionType: GameQuestionType.mixedChallenge,
      totalQuestions: 20,
      difficulty: GameDifficulty.hard,
      minAge: 5,
      maxAge: 6,
      isFinalAssessment: true,
      prerequisiteLevelId: 'level_09',
    ),
  ];

  // ---------------------------------------------------------------------------
  // Lookups
  // ---------------------------------------------------------------------------

  /// Returns the level whose `id` equals [id], or `null` when no such level
  /// exists. Matching is case-sensitive and exact (IDs are part of the
  /// Firestore storage contract and must not be normalized).
  static GameLevel? levelById(String id) {
    for (final level in allLevels) {
      if (level.id == id) return level;
    }
    return null;
  }

  /// Returns the level whose `levelNumber` equals [levelNumber], or `null`
  /// when no such level exists.
  static GameLevel? levelByNumber(int levelNumber) {
    for (final level in allLevels) {
      if (level.levelNumber == levelNumber) return level;
    }
    return null;
  }

  /// Returns the level that follows [levelId] in numeric order, or `null` when
  /// [levelId] is unknown or already the final level.
  static GameLevel? nextLevel(String levelId) {
    final current = levelById(levelId);
    if (current == null) return null;
    return levelByNumber(current.levelNumber + 1);
  }

  // ---------------------------------------------------------------------------
  // Validation
  // ---------------------------------------------------------------------------

  /// Returns a list of human-readable problems with the static level
  /// configuration, or an empty list when the configuration is internally
  /// consistent.
  ///
  /// Checks performed:
  /// 1.  The level list is not empty.
  /// 2.  Every level passes [GameLevel.validate].
  /// 3.  Every level `id` is unique.
  /// 4.  Every `levelNumber` is unique.
  /// 5.  Level numbering is sequential from `1` through `allLevels.length`.
  /// 6.  Every non-null `prerequisiteLevelId` refers to a real level.
  /// 7.  No level references itself as its prerequisite.
  /// 8.  Level 1 has no prerequisite.
  /// 9.  Every level after Level 1 references the actual immediately
  ///     preceding level (resolved via [levelByNumber], not by string
  ///     pattern construction).
  /// 10. Exactly one level has `isFinalAssessment == true`.
  /// 11. The final assessment is the last level.
  /// 12. No earlier level is marked as a final assessment.
  /// 13. The final assessment uses [GameQuestionType.mixedChallenge].
  ///
  /// Intended for development / test-time use. This method performs no I/O
  /// and no mutation.
  static List<String> validateConfiguration() {
    final errors = <String>[];

    // 1. Non-empty.
    if (allLevels.isEmpty) {
      errors.add('Level list must not be empty.');
      return errors;
    }

    // 2. Per-level model validation.
    for (final level in allLevels) {
      final modelErrors = level.validate();
      for (final e in modelErrors) {
        errors.add('Level "${level.id}": $e');
      }
    }

    // 3. Unique IDs (also collect the set for prerequisite lookup below).
    final ids = <String>{};
    for (final level in allLevels) {
      if (!ids.add(level.id)) {
        errors.add('Duplicate level id "${level.id}".');
      }
    }

    // 4. Unique level numbers.
    final seenNumbers = <int>{};
    for (final level in allLevels) {
      if (!seenNumbers.add(level.levelNumber)) {
        errors.add(
          'Duplicate level number ${level.levelNumber} '
              '(level "${level.id}").',
        );
      }
    }

    // 5. Sequential numbering 1..N.
    final expectedNumbers = List<int>.generate(allLevels.length, (i) => i + 1);
    final actualNumbers =
    allLevels.map((l) => l.levelNumber).toList(growable: false);
    for (var i = 0; i < actualNumbers.length; i++) {
      if (actualNumbers[i] != expectedNumbers[i]) {
        errors.add(
          'Level numbering is not sequential 1..${allLevels.length}: '
              'position ${i + 1} has levelNumber ${actualNumbers[i]} '
              'instead of ${expectedNumbers[i]}.',
        );
        break;
      }
    }

    // 6 & 7. Prerequisite references are real and non-self-referential.
    for (final level in allLevels) {
      final prerequisite = level.prerequisiteLevelId;
      if (prerequisite == null) continue;
      if (prerequisite == level.id) {
        errors.add('Level "${level.id}" has a self-referencing prerequisite.');
      } else if (!ids.contains(prerequisite)) {
        errors.add(
          'Level "${level.id}" references unknown prerequisite '
              '"$prerequisite".',
        );
      }
    }

    // 8. Level 1 has no prerequisite.
    for (final level in allLevels) {
      if (level.levelNumber == 1 && level.prerequisiteLevelId != null) {
        errors.add(
          'Level 1 ("${level.id}") must not have a prerequisite '
              '(found "${level.prerequisiteLevelId}").',
        );
      }
    }

    // 9. Each level after Level 1 references the actual immediately preceding
    //    level. Resolved via levelByNumber so the check does not depend on
    //    any particular ID naming convention.
    for (final level in allLevels) {
      if (level.levelNumber <= 1) continue;

      final previousLevel = levelByNumber(level.levelNumber - 1);
      if (previousLevel == null) {
        // Report once per missing predecessor rather than producing a
        // contradictory "expected null" message for subsequent levels.
        if (level.levelNumber == 2) {
          errors.add(
            'Level ${level.levelNumber} ("${level.id}") has no preceding '
                'level to reference as its prerequisite.',
          );
        }
        continue;
      }

      final expectedPrerequisiteId = previousLevel.id;
      final actual = level.prerequisiteLevelId;
      if (actual == null) {
        errors.add(
          'Level ${level.levelNumber} ("${level.id}") must have '
              '"$expectedPrerequisiteId" as its prerequisite (found null).',
        );
      } else if (actual != expectedPrerequisiteId) {
        errors.add(
          'Level ${level.levelNumber} ("${level.id}") must have '
              '"$expectedPrerequisiteId" as its prerequisite '
              '(found "$actual").',
        );
      }
    }

    // 10. Exactly one final assessment.
    final finalAssessments =
    allLevels.where((l) => l.isFinalAssessment).toList(growable: false);
    if (finalAssessments.length != 1) {
      errors.add(
        'Exactly one level must be marked as the final assessment '
            '(found ${finalAssessments.length}).',
      );
    }

    // 11. Final assessment is the last level.
    if (finalAssessments.length == 1 &&
        finalAssessments.first != allLevels.last) {
      errors.add(
        'The final assessment must be the last level '
            '(found "${finalAssessments.first.id}" at levelNumber '
            '${finalAssessments.first.levelNumber}).',
      );
    }

    // 12. No earlier level is marked as a final assessment.
    for (var i = 0; i < allLevels.length - 1; i++) {
      final level = allLevels[i];
      if (level.isFinalAssessment) {
        errors.add(
          'Level "${level.id}" (levelNumber ${level.levelNumber}) is marked '
              'as a final assessment but is not the last level.',
        );
      }
    }

    // 13. Final assessment uses mixedChallenge.
    for (final level in allLevels) {
      if (level.isFinalAssessment &&
          level.questionType != GameQuestionType.mixedChallenge) {
        errors.add(
          'Final assessment "${level.id}" must use '
              'GameQuestionType.mixedChallenge '
              '(found ${level.questionType.name}).',
        );
      }
    }

    return errors;
  }

  /// Convenience predicate: `true` when [validateConfiguration] reports no
  /// problems.
  static bool get isValidConfiguration => validateConfiguration().isEmpty;
}