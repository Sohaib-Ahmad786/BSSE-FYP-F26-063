// lib/features/games/models/game_question.dart

/// Types of questions supported by Alphabet Adventure.
///
/// The [name] of each enum value is persisted in Firestore, so these names
/// are part of the storage contract and must remain stable across releases.
enum GameQuestionType {
  pictureMatch,
  letterHunt,
  missingLetter,
  uppercaseLowercase,
  memoryMatch,
  letterTracing,
  listenAndFind,
  wordBuilder,
  alphabetSequence,
  mixedChallenge,
}

/// One selectable answer option for a [GameQuestion].
///
/// Immutable and Firestore-serializable. The optional [imageAsset] and
/// [letter] fields let a single option type serve picture questions, letter
/// questions, and mixed questions without a separate model per game mode.
class GameAnswerOption {
  const GameAnswerOption({
    required this.id,
    required this.labelEn,
    required this.labelUr,
    this.imageAsset,
    this.letter,
  });

  final String id;
  final String labelEn;
  final String labelUr;
  final String? imageAsset;
  final String? letter;

  /// Serializes this option to a Firestore-friendly map.
  ///
  /// Optional fields are always written (as `null` when absent) so the schema
  /// stays uniform and predictable across documents.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'labelEn': labelEn,
      'labelUr': labelUr,
      'imageAsset': imageAsset,
      'letter': letter,
    };
  }

  /// Safely reconstructs an option from a Firestore map.
  ///
  /// Required fields are strictly validated. Optional fields default to
  /// `null` when missing or when their stored value is not a `String`.
  /// Throws [FormatException] if any required field is missing, malformed,
  /// or empty.
  factory GameAnswerOption.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final labelEn = map['labelEn'];
    final labelUr = map['labelUr'];
    if (id is! String || id.isEmpty) {
      throw const FormatException(
        'GameAnswerOption.fromMap: "id" must be a non-empty string.',
      );
    }
    if (labelEn is! String || labelEn.isEmpty) {
      throw const FormatException(
        'GameAnswerOption.fromMap: "labelEn" must be a non-empty string.',
      );
    }
    if (labelUr is! String || labelUr.isEmpty) {
      throw const FormatException(
        'GameAnswerOption.fromMap: "labelUr" must be a non-empty string.',
      );
    }

    final imageAssetRaw = map['imageAsset'];
    final letterRaw = map['letter'];

    return GameAnswerOption(
      id: id,
      labelEn: labelEn,
      labelUr: labelUr,
      imageAsset: imageAssetRaw is String ? imageAssetRaw : null,
      letter: letterRaw is String ? letterRaw : null,
    );
  }

  @override
  String toString() =>
      'GameAnswerOption(id: $id, labelEn: $labelEn, letter: $letter)';
}

/// One educational question in an Alphabet Adventure level.
///
/// Immutable. Serialization is plain Dart (`Map<String, dynamic>`) with no
/// Firebase or Flutter dependency, so the model can be reused by tests,
/// previews, and any future storage backend.
///
/// [options] is stored internally as an unmodifiable list. Both the
/// constructor path and the [fromMap] path enforce this so callers cannot
/// mutate a question after construction.
class GameQuestion {
  /// Creates a [GameQuestion].
  ///
  /// The [options] list is defensively copied into an unmodifiable list, so
  /// later mutations of the caller's list cannot affect this instance. The
  /// public type remains `List<GameAnswerOption>` for compatibility.
  factory GameQuestion({
    required String id,
    required String levelId,
    required GameQuestionType type,
    required String promptEn,
    required String promptUr,
    required String hintEn,
    required String hintUr,
    required String correctOptionId,
    required List<GameAnswerOption> options,
    required int order,
    String? targetLetter,
    String? imageAsset,
    String? audioAsset,
  }) {
    return GameQuestion._internal(
      id: id,
      levelId: levelId,
      type: type,
      promptEn: promptEn,
      promptUr: promptUr,
      hintEn: hintEn,
      hintUr: hintUr,
      correctOptionId: correctOptionId,
      options: List<GameAnswerOption>.unmodifiable(options),
      order: order,
      targetLetter: targetLetter,
      imageAsset: imageAsset,
      audioAsset: audioAsset,
    );
  }

  const GameQuestion._internal({
    required this.id,
    required this.levelId,
    required this.type,
    required this.promptEn,
    required this.promptUr,
    required this.hintEn,
    required this.hintUr,
    required this.correctOptionId,
    required this.options,
    required this.order,
    this.targetLetter,
    this.imageAsset,
    this.audioAsset,
  });

  final String id;
  final String levelId;
  final GameQuestionType type;
  final String promptEn;
  final String promptUr;
  final String hintEn;
  final String hintUr;
  final String correctOptionId;

  /// Unmodifiable. Attempting to add/remove elements throws at runtime.
  final List<GameAnswerOption> options;

  final int order;
  final String? targetLetter;
  final String? imageAsset;
  final String? audioAsset;

  /// Serializes this question to a Firestore-friendly map.
  ///
  /// Enum values are stored by [GameQuestionType.name] (their source name) so
  /// they remain stable regardless of source ordering. Options are serialized
  /// recursively via [GameAnswerOption.toMap].
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'levelId': levelId,
      'type': type.name,
      'promptEn': promptEn,
      'promptUr': promptUr,
      'hintEn': hintEn,
      'hintUr': hintUr,
      'correctOptionId': correctOptionId,
      'options': options.map((o) => o.toMap()).toList(growable: false),
      'order': order,
      'targetLetter': targetLetter,
      'imageAsset': imageAsset,
      'audioAsset': audioAsset,
    };
  }

  /// Safely reconstructs a question from a Firestore map.
  ///
  /// Required fields are strictly validated. An unrecognised `type` string
  /// falls back to [GameQuestionType.mixedChallenge] so forward-compatible
  /// documents never crash the reader. A malformed `options` list or a missing
  /// required field raises [FormatException] rather than silently producing a
  /// broken question.
  factory GameQuestion.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final levelId = map['levelId'];
    final typeRaw = map['type'];
    final promptEn = map['promptEn'];
    final promptUr = map['promptUr'];
    final hintEn = map['hintEn'];
    final hintUr = map['hintUr'];
    final correctOptionId = map['correctOptionId'];
    final orderRaw = map['order'];
    final optionsRaw = map['options'];

    if (id is! String || id.isEmpty) {
      throw const FormatException(
        'GameQuestion.fromMap: "id" must be a non-empty string.',
      );
    }
    if (levelId is! String || levelId.isEmpty) {
      throw const FormatException(
        'GameQuestion.fromMap: "levelId" must be a non-empty string.',
      );
    }
    if (promptEn is! String) {
      throw const FormatException(
        'GameQuestion.fromMap: "promptEn" must be a string.',
      );
    }
    if (promptUr is! String) {
      throw const FormatException(
        'GameQuestion.fromMap: "promptUr" must be a string.',
      );
    }
    if (hintEn is! String) {
      throw const FormatException(
        'GameQuestion.fromMap: "hintEn" must be a string.',
      );
    }
    if (hintUr is! String) {
      throw const FormatException(
        'GameQuestion.fromMap: "hintUr" must be a string.',
      );
    }
    if (correctOptionId is! String || correctOptionId.isEmpty) {
      throw const FormatException(
        'GameQuestion.fromMap: "correctOptionId" must be a non-empty string.',
      );
    }
    if (orderRaw is! int) {
      throw const FormatException(
        'GameQuestion.fromMap: "order" must be an integer.',
      );
    }
    if (optionsRaw is! List) {
      throw const FormatException(
        'GameQuestion.fromMap: "options" must be a list.',
      );
    }

    final type = _parseType(typeRaw);
    final options = _parseOptions(optionsRaw);

    final targetLetterRaw = map['targetLetter'];
    final imageAssetRaw = map['imageAsset'];
    final audioAssetRaw = map['audioAsset'];

    return GameQuestion(
      id: id,
      levelId: levelId,
      type: type,
      promptEn: promptEn,
      promptUr: promptUr,
      hintEn: hintEn,
      hintUr: hintUr,
      correctOptionId: correctOptionId,
      options: options,
      order: orderRaw,
      targetLetter: targetLetterRaw is String ? targetLetterRaw : null,
      imageAsset: imageAssetRaw is String ? imageAssetRaw : null,
      audioAsset: audioAssetRaw is String ? audioAssetRaw : null,
    );
  }

  static GameQuestionType _parseType(Object? raw) {
    if (raw is! String) return GameQuestionType.mixedChallenge;
    for (final t in GameQuestionType.values) {
      if (t.name == raw) return t;
    }
    return GameQuestionType.mixedChallenge;
  }

  static List<GameAnswerOption> _parseOptions(List raw) {
    final result = <GameAnswerOption>[];
    for (final item in raw) {
      if (item is! Map) {
        throw const FormatException(
          'GameQuestion.fromMap: each option must be a map.',
        );
      }
      result.add(GameAnswerOption.fromMap(Map<String, dynamic>.from(item)));
    }
    return result;
  }

  /// Returns a [List] of human-readable problems with this question, or an
  /// empty list when the question is structurally valid.
  ///
  /// This is a pure, side-effect-free check intended for use by validators,
  /// seed scripts, and unit tests. It does not repair data; callers decide
  /// what to do with an invalid question.
  ///
  /// The checks performed are:
  /// - [id] is non-empty.
  /// - [levelId] is non-empty.
  /// - [promptEn] is non-empty.
  /// - [promptUr] is non-empty.
  /// - [correctOptionId] is non-empty.
  /// - [options] is not empty.
  /// - Every option's [GameAnswerOption.id] is non-empty.
  /// - Every option's [GameAnswerOption.labelEn] is non-empty.
  /// - Every option's [GameAnswerOption.labelUr] is non-empty.
  /// - Option ids are unique within this question.
  /// - [correctOptionId] matches exactly one option id.
  /// - [order] is not negative.
  /// - [targetLetter], when non-null, is exactly one character in A–Z or a–z.
  List<String> validate() {
    final errors = <String>[];

    if (id.isEmpty) {
      errors.add('Question id must not be empty.');
    }
    if (levelId.isEmpty) {
      errors.add('Level id must not be empty.');
    }
    if (promptEn.isEmpty) {
      errors.add('English prompt must not be empty.');
    }
    if (promptUr.isEmpty) {
      errors.add('Urdu prompt must not be empty.');
    }
    if (correctOptionId.isEmpty) {
      errors.add('Correct option id must not be empty.');
    }
    if (order < 0) {
      errors.add('Order must not be negative.');
    }
    if (options.isEmpty) {
      errors.add('Options must not be empty.');
    }

    if (options.isNotEmpty) {
      final ids = <String>{};
      var hasEmptyOptionId = false;
      var hasDuplicateOptionId = false;
      var hasEmptyOptionLabelEn = false;
      var hasEmptyOptionLabelUr = false;
      for (final option in options) {
        if (option.id.isEmpty) {
          hasEmptyOptionId = true;
        }
        if (option.labelEn.isEmpty) {
          hasEmptyOptionLabelEn = true;
        }
        if (option.labelUr.isEmpty) {
          hasEmptyOptionLabelUr = true;
        }
        if (!ids.add(option.id)) {
          hasDuplicateOptionId = true;
        }
      }
      if (hasEmptyOptionId) {
        errors.add('Every option id must not be empty.');
      }
      if (hasEmptyOptionLabelEn) {
        errors.add(
          'Every option must have a non-empty English label (labelEn).',
        );
      }
      if (hasEmptyOptionLabelUr) {
        errors.add('Every option must have a non-empty Urdu label (labelUr).');
      }
      if (hasDuplicateOptionId) {
        errors.add('Option ids must be unique within a question.');
      }
      if (correctOptionId.isNotEmpty && !ids.contains(correctOptionId)) {
        errors.add(
          'Correct option id "$correctOptionId" does not match any option id.',
        );
      }
    }

    final target = targetLetter;
    if (target != null) {
      if (target.length != 1) {
        errors.add('targetLetter must be exactly one character when provided.');
      } else {
        final code = target.codeUnitAt(0);
        final isUpper = code >= 0x41 && code <= 0x5A; // A–Z
        final isLower = code >= 0x61 && code <= 0x7A; // a–z
        if (!isUpper && !isLower) {
          errors.add('targetLetter must be an English letter A–Z or a–z.');
        }
      }
    }

    return errors;
  }

  /// Convenience predicate: `true` when [validate] reports no problems.
  bool isValid() => validate().isEmpty;

  @override
  String toString() =>
      'GameQuestion(id: $id, levelId: $levelId, type: ${type.name}, '
      'order: $order, options: ${options.length})';
}
