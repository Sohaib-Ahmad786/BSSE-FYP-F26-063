// lib/features/games/data/alphabet_questions_data.dart

import 'package:toddl_ar/features/games/models/game_question.dart';

/// Static question bank for Level 1 of Alphabet Adventure.
///
/// ## Scope
/// Only Level 1 (`level_01`) questions live here. Additional levels will be
/// added in separate data files or expanded incrementally later; this file is
/// intentionally limited to what the task asked for.
///
/// ## Language contract
/// Toddl-AR displays English on screen and plays Urdu as voice-over. So:
/// * [GameQuestion.promptEn] and [GameQuestion.hintEn] are the on-screen
///   strings.
/// * [GameQuestion.promptUr] and [GameQuestion.hintUr] are metadata for the
///   voice-over / narration layer only. This file does not implement voice
///   playback, TTS, or language selection.
///
/// ## Design notes
/// * [GameQuestion] is the single question model — no duplicate question
///   types, no per-game wrappers.
/// * All options use the same shape (`id`, `labelEn`, `labelUr`). Only
///   `letter` is populated where the question is fundamentally about
///   letters; `imageAsset` is left null because the model makes it optional
///   and no image-asset catalog is in scope here.
/// * `targetLetter` is set on every question to make the learning target
///   explicit; its value is the uppercase letter the child must recognize.
/// * IDs are stable, human-readable, and unique
///   (`l1_q01_upper_lower`, …). They are part of the eventual storage
///   contract and must not be renamed casually.
/// * [level01Questions] is `static final` and wrapped by
///   `List<GameQuestion>.unmodifiable`, so the data is immutable (callers
///   cannot add, remove, or replace entries) and safe to share across tests
///   without state leakage. It cannot be `static const` because
///   [GameQuestion] exposes a factory constructor rather than a const one.
class AlphabetQuestionsData {
  AlphabetQuestionsData._(); // Non-instantiable namespace.

  /// Level ID these questions belong to. Kept as a named constant so callers
  /// (and the validator below) do not repeat the literal string.
  static const String levelId = 'level_01';

  /// The ten Level 1 questions, in teaching order.
  ///
  /// Question ordering walks A → B → C → D → E twice:
  /// 1. Recognize the uppercase letter and pick the matching lowercase letter.
  /// 2. Pick the matching uppercase letter given a lowercase prompt.
  ///
  /// This gives the child a gentle two-pass exposure to each letter before the
  /// level ends. Each question has exactly three options: one correct and two
  /// distractors drawn from the same A–E target set, which the task allows
  /// ("unless the existing model requires distractors").
  static final List<GameQuestion> level01Questions =
  List<GameQuestion>.unmodifiable(<GameQuestion>[
    // -------------------------------------------------------------------
    // q01 — A / a
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q01_upper_lower_a',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the small letter for A?',
      promptUr: 'بتائیں کون سا چھوٹا حرف A کے لیے ہے؟',
      hintEn: 'A and a look like the same letter in different sizes.',
      hintUr: 'A اور a ایک ہی حرف کی دو شکلیں ہیں۔',
      correctOptionId: 'l1_q01_opt_a_lower',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q01_opt_a_lower',
          labelEn: 'a',
          labelUr: 'اے',
          letter: 'a',
        ),
        GameAnswerOption(
          id: 'l1_q01_opt_b_lower',
          labelEn: 'b',
          labelUr: 'بی',
          letter: 'b',
        ),
        GameAnswerOption(
          id: 'l1_q01_opt_c_lower',
          labelEn: 'c',
          labelUr: 'سی',
          letter: 'c',
        ),
      ],
      order: 1,
      targetLetter: 'A',
    ),

    // -------------------------------------------------------------------
    // q02 — B / b
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q02_upper_lower_b',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the small letter for B?',
      promptUr: 'بتائیں کون سا چھوٹا حرف B کے لیے ہے؟',
      hintEn: 'B has two bumps; its small form has one.',
      hintUr: 'B کی دو گولیاں ہیں؛ اس کی چھوٹی شکل میں ایک ہے۔',
      correctOptionId: 'l1_q02_opt_b_lower',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q02_opt_d_lower',
          labelEn: 'd',
          labelUr: 'ڈی',
          letter: 'd',
        ),
        GameAnswerOption(
          id: 'l1_q02_opt_b_lower',
          labelEn: 'b',
          labelUr: 'بی',
          letter: 'b',
        ),
        GameAnswerOption(
          id: 'l1_q02_opt_e_lower',
          labelEn: 'e',
          labelUr: 'ای',
          letter: 'e',
        ),
      ],
      order: 2,
      targetLetter: 'B',
    ),

    // -------------------------------------------------------------------
    // q03 — C / c
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q03_upper_lower_c',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the small letter for C?',
      promptUr: 'بتائیں کون سا چھوٹا حرف C کے لیے ہے؟',
      hintEn: 'C is open on the right side, both big and small.',
      hintUr: 'C دائیں طرف سے کھلا ہوتا ہے، بڑا اور چھوٹا دونوں۔',
      correctOptionId: 'l1_q03_opt_c_lower',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q03_opt_e_lower',
          labelEn: 'e',
          labelUr: 'ای',
          letter: 'e',
        ),
        GameAnswerOption(
          id: 'l1_q03_opt_a_lower',
          labelEn: 'a',
          labelUr: 'اے',
          letter: 'a',
        ),
        GameAnswerOption(
          id: 'l1_q03_opt_c_lower',
          labelEn: 'c',
          labelUr: 'سی',
          letter: 'c',
        ),
      ],
      order: 3,
      targetLetter: 'C',
    ),

    // -------------------------------------------------------------------
    // q04 — D / d
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q04_upper_lower_d',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the small letter for D?',
      promptUr: 'بتائیں کون سا چھوٹا حرف D کے لیے ہے؟',
      hintEn: 'D has one big curve; the small d has a tall line.',
      hintUr: 'D میں ایک بڑا گول حصہ ہے؛ چھوٹے d میں ایک لمبی لکیر ہے۔',
      correctOptionId: 'l1_q04_opt_d_lower',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q04_opt_b_lower',
          labelEn: 'b',
          labelUr: 'بی',
          letter: 'b',
        ),
        GameAnswerOption(
          id: 'l1_q04_opt_d_lower',
          labelEn: 'd',
          labelUr: 'ڈی',
          letter: 'd',
        ),
        GameAnswerOption(
          id: 'l1_q04_opt_a_lower',
          labelEn: 'a',
          labelUr: 'اے',
          letter: 'a',
        ),
      ],
      order: 4,
      targetLetter: 'D',
    ),

    // -------------------------------------------------------------------
    // q05 — E / e
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q05_upper_lower_e',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the small letter for E?',
      promptUr: 'بتائیں کون سا چھوٹا حرف E کے لیے ہے؟',
      hintEn: 'E has three lines; its small form is a loop.',
      hintUr: 'E میں تین لکیریں ہیں؛ اس کی چھوٹی شکل ایک گول ہے۔',
      correctOptionId: 'l1_q05_opt_e_lower',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q05_opt_c_lower',
          labelEn: 'c',
          labelUr: 'سی',
          letter: 'c',
        ),
        GameAnswerOption(
          id: 'l1_q05_opt_e_lower',
          labelEn: 'e',
          labelUr: 'ای',
          letter: 'e',
        ),
        GameAnswerOption(
          id: 'l1_q05_opt_d_lower',
          labelEn: 'd',
          labelUr: 'ڈی',
          letter: 'd',
        ),
      ],
      order: 5,
      targetLetter: 'E',
    ),

    // -------------------------------------------------------------------
    // q06 — a → A (reverse direction)
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q06_lower_upper_a',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the BIG letter for a?',
      promptUr: 'بتائیں کون سا بڑا حرف a کے لیے ہے؟',
      hintEn: 'The big letter is taller than the small one.',
      hintUr: 'بڑا حرف چھوٹے سے لمبا ہوتا ہے۔',
      correctOptionId: 'l1_q06_opt_a_upper',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q06_opt_c_upper',
          labelEn: 'C',
          labelUr: 'سی',
          letter: 'C',
        ),
        GameAnswerOption(
          id: 'l1_q06_opt_a_upper',
          labelEn: 'A',
          labelUr: 'اے',
          letter: 'A',
        ),
        GameAnswerOption(
          id: 'l1_q06_opt_e_upper',
          labelEn: 'E',
          labelUr: 'ای',
          letter: 'E',
        ),
      ],
      order: 6,
      targetLetter: 'A',
    ),

    // -------------------------------------------------------------------
    // q07 — b → B
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q07_lower_upper_b',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the BIG letter for b?',
      promptUr: 'بتائیں کون سا بڑا حرف b کے لیے ہے؟',
      hintEn: 'Look for the tall letter with two bumps.',
      hintUr: 'وہ لمبا حرف دیکھیں جس میں دو گولیاں ہیں۔',
      correctOptionId: 'l1_q07_opt_b_upper',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q07_opt_d_upper',
          labelEn: 'D',
          labelUr: 'ڈی',
          letter: 'D',
        ),
        GameAnswerOption(
          id: 'l1_q07_opt_a_upper',
          labelEn: 'A',
          labelUr: 'اے',
          letter: 'A',
        ),
        GameAnswerOption(
          id: 'l1_q07_opt_b_upper',
          labelEn: 'B',
          labelUr: 'بی',
          letter: 'B',
        ),
      ],
      order: 7,
      targetLetter: 'B',
    ),

    // -------------------------------------------------------------------
    // q08 — c → C
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q08_lower_upper_c',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the BIG letter for c?',
      promptUr: 'بتائیں کون سا بڑا حرف c کے لیے ہے؟',
      hintEn: 'Both forms curve the same way.',
      hintUr: 'دونوں شکلیں ایک ہی طرف مڑتی ہیں۔',
      correctOptionId: 'l1_q08_opt_c_upper',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q08_opt_c_upper',
          labelEn: 'C',
          labelUr: 'سی',
          letter: 'C',
        ),
        GameAnswerOption(
          id: 'l1_q08_opt_e_upper',
          labelEn: 'E',
          labelUr: 'ای',
          letter: 'E',
        ),
        GameAnswerOption(
          id: 'l1_q08_opt_d_upper',
          labelEn: 'D',
          labelUr: 'ڈی',
          letter: 'D',
        ),
      ],
      order: 8,
      targetLetter: 'C',
    ),

    // -------------------------------------------------------------------
    // q09 — d → D
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q09_lower_upper_d',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the BIG letter for d?',
      promptUr: 'بتائیں کون سا بڑا حرف d کے لیے ہے؟',
      hintEn: 'The big form has one round side.',
      hintUr: 'بڑی شکل کا ایک گول کنارہ ہوتا ہے۔',
      correctOptionId: 'l1_q09_opt_d_upper',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q09_opt_b_upper',
          labelEn: 'B',
          labelUr: 'بی',
          letter: 'B',
        ),
        GameAnswerOption(
          id: 'l1_q09_opt_e_upper',
          labelEn: 'E',
          labelUr: 'ای',
          letter: 'E',
        ),
        GameAnswerOption(
          id: 'l1_q09_opt_d_upper',
          labelEn: 'D',
          labelUr: 'ڈی',
          letter: 'D',
        ),
      ],
      order: 9,
      targetLetter: 'D',
    ),

    // -------------------------------------------------------------------
    // q10 — e → E
    // -------------------------------------------------------------------
    GameQuestion(
      id: 'l1_q10_lower_upper_e',
      levelId: levelId,
      type: GameQuestionType.uppercaseLowercase,
      promptEn: 'Which one is the BIG letter for e?',
      promptUr: 'بتائیں کون سا بڑا حرف e کے لیے ہے؟',
      hintEn: 'The big form has three straight lines.',
      hintUr: 'بڑی شکل میں تین سیدھی لکیریں ہوتی ہیں۔',
      correctOptionId: 'l1_q10_opt_e_upper',
      options: <GameAnswerOption>[
        GameAnswerOption(
          id: 'l1_q10_opt_a_upper',
          labelEn: 'A',
          labelUr: 'اے',
          letter: 'A',
        ),
        GameAnswerOption(
          id: 'l1_q10_opt_c_upper',
          labelEn: 'C',
          labelUr: 'سی',
          letter: 'C',
        ),
        GameAnswerOption(
          id: 'l1_q10_opt_e_upper',
          labelEn: 'E',
          labelUr: 'ای',
          letter: 'E',
        ),
      ],
      order: 10,
      targetLetter: 'E',
    ),
  ]);

  // ---------------------------------------------------------------------------
  // Lookup
  // ---------------------------------------------------------------------------

  /// Returns the questions that belong to [levelId], or `null` when this
  /// data source has no questions for that level.
  ///
  /// Today only `level_01` is covered. The method is intentionally written to
  /// return `null` (not an empty list) for unknown levels so callers can
  /// distinguish "we don't ship this level's questions here" from "we ship
  /// zero questions for it" — the latter would be a data bug.
  ///
  /// Matching is case-sensitive and exact, matching the storage contract used
  /// by [GameLevelsData] and the `GameQuestion` model.
  static List<GameQuestion>? questionsForLevel(String levelId) {
    if (levelId == AlphabetQuestionsData.levelId) {
      return level01Questions;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Validation
  // ---------------------------------------------------------------------------

  /// Returns a list of human-readable problems with the Level 1 question data,
  /// or an empty list when the data is internally consistent.
  ///
  /// Checks performed:
  /// 1. There are exactly 10 Level 1 questions.
  /// 2. Every question's `levelId` equals [levelId].
  /// 3. Every question passes [GameQuestion.validate].
  /// 4. Question IDs are unique.
  /// 5. Question `order` values are unique and form `1..N`.
  /// 6. Every question's `questionType` is
  ///    [GameQuestionType.uppercaseLowercase].
  ///
  /// Intended for development / test-time use. Performs no I/O and no
  /// mutation.
  static List<String> validateConfiguration() {
    final errors = <String>[];

    // 1. Exactly 10 questions.
    if (level01Questions.length != 10) {
      errors.add(
        'Level 1 must contain exactly 10 questions '
            '(found ${level01Questions.length}).',
      );
    }

    // 2, 3. Level ownership and model-level validity.
    for (final q in level01Questions) {
      if (q.levelId != levelId) {
        errors.add(
          'Question "${q.id}" belongs to level "${q.levelId}", '
              'not to "$levelId".',
        );
      }
      final modelErrors = q.validate();
      for (final e in modelErrors) {
        errors.add('Question "${q.id}": $e');
      }
    }

    // 4. Unique IDs.
    final seenIds = <String>{};
    for (final q in level01Questions) {
      if (!seenIds.add(q.id)) {
        errors.add('Duplicate question id "${q.id}".');
      }
    }

    // 5. Sequential, unique `order` values 1..N.
    final seenOrders = <int>{};
    for (final q in level01Questions) {
      if (!seenOrders.add(q.order)) {
        errors.add(
          'Duplicate question order ${q.order} (question "${q.id}").',
        );
      }
    }
    final expectedOrders =
    List<int>.generate(level01Questions.length, (i) => i + 1);
    final actualOrders =
    level01Questions.map((q) => q.order).toList(growable: false);
    for (var i = 0; i < actualOrders.length; i++) {
      if (actualOrders[i] != expectedOrders[i]) {
        errors.add(
          'Question order values must be sequential '
              '1..${level01Questions.length}: position ${i + 1} has '
              'order ${actualOrders[i]} instead of ${expectedOrders[i]}.',
        );
        break;
      }
    }

    // 6. All questions are the intended type.
    for (final q in level01Questions) {
      if (q.type != GameQuestionType.uppercaseLowercase) {
        errors.add(
          'Question "${q.id}" must use '
              'GameQuestionType.uppercaseLowercase '
              '(found ${q.type.name}).',
        );
      }
    }

    return errors;
  }

  /// Convenience predicate: `true` when [validateConfiguration] reports no
  /// problems.
  static bool get isValidConfiguration => validateConfiguration().isEmpty;
}