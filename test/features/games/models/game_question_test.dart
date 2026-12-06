// test/features/games/models/game_question_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:toddl_ar/features/games/models/game_question.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  GameAnswerOption buildOption({
    String id = 'opt_apple',
    String labelEn = 'Apple',
    String labelUr = 'سیب',
    String? imageAsset = 'assets/images/apple.png',
    String? letter = 'A',
  }) {
    return GameAnswerOption(
      id: id,
      labelEn: labelEn,
      labelUr: labelUr,
      imageAsset: imageAsset,
      letter: letter,
    );
  }

  GameQuestion buildQuestion({
    String id = 'q_apple_01',
    String levelId = 'level_01',
    GameQuestionType type = GameQuestionType.pictureMatch,
    String promptEn = 'Which picture starts with A?',
    String promptUr = 'کون سی تصویر A سے شروع ہوتی ہے؟',
    String hintEn = 'Apple starts with A.',
    String hintUr = 'Apple A سے شروع ہوتا ہے۔',
    String correctOptionId = 'opt_apple',
    List<GameAnswerOption>? options,
    int order = 0,
    String? targetLetter = 'A',
    String? imageAsset,
    String? audioAsset,
  }) {
    return GameQuestion(
      id: id,
      levelId: levelId,
      type: type,
      promptEn: promptEn,
      promptUr: promptUr,
      hintEn: hintEn,
      hintUr: hintUr,
      correctOptionId: correctOptionId,
      options:
          options ??
          <GameAnswerOption>[
            buildOption(),
            buildOption(
              id: 'opt_ball',
              labelEn: 'Ball',
              labelUr: 'گیند',
              imageAsset: 'assets/images/ball.png',
              letter: 'B',
            ),
            buildOption(
              id: 'opt_cat',
              labelEn: 'Cat',
              labelUr: 'بلی',
              imageAsset: 'assets/images/cat.png',
              letter: 'C',
            ),
          ],
      order: order,
      targetLetter: targetLetter,
      imageAsset: imageAsset,
      audioAsset: audioAsset,
    );
  }

  Map<String, dynamic> buildQuestionMap({
    String id = 'q_apple_01',
    String levelId = 'level_01',
    String type = 'pictureMatch',
    String promptEn = 'Which picture starts with A?',
    String promptUr = 'کون سی تصویر A سے شروع ہوتی ہے؟',
    String hintEn = 'Apple starts with A.',
    String hintUr = 'Apple A سے شروع ہوتا ہے۔',
    String correctOptionId = 'opt_apple',
    List<Map<String, dynamic>>? options,
    int order = 0,
    String? targetLetter = 'A',
    String? imageAsset,
    String? audioAsset,
  }) {
    return <String, dynamic>{
      'id': id,
      'levelId': levelId,
      'type': type,
      'promptEn': promptEn,
      'promptUr': promptUr,
      'hintEn': hintEn,
      'hintUr': hintUr,
      'correctOptionId': correctOptionId,
      'options':
          options ??
          <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'opt_apple',
              'labelEn': 'Apple',
              'labelUr': 'سیب',
              'imageAsset': 'assets/images/apple.png',
              'letter': 'A',
            },
            <String, dynamic>{
              'id': 'opt_ball',
              'labelEn': 'Ball',
              'labelUr': 'گیند',
              'imageAsset': 'assets/images/ball.png',
              'letter': 'B',
            },
            <String, dynamic>{
              'id': 'opt_cat',
              'labelEn': 'Cat',
              'labelUr': 'بلی',
              'imageAsset': 'assets/images/cat.png',
              'letter': 'C',
            },
          ],
      'order': order,
      'targetLetter': targetLetter,
      'imageAsset': imageAsset,
      'audioAsset': audioAsset,
    };
  }

  // ---------------------------------------------------------------------------
  // GameAnswerOption
  // ---------------------------------------------------------------------------

  group('GameAnswerOption — construction', () {
    test('assigns every field from the constructor', () {
      final option = GameAnswerOption(
        id: 'opt_apple',
        labelEn: 'Apple',
        labelUr: 'سیب',
        imageAsset: 'assets/images/apple.png',
        letter: 'A',
      );

      expect(option.id, 'opt_apple');
      expect(option.labelEn, 'Apple');
      expect(option.labelUr, 'سیب');
      expect(option.imageAsset, 'assets/images/apple.png');
      expect(option.letter, 'A');
    });

    test('accepts null for optional fields', () {
      final option = GameAnswerOption(
        id: 'opt_x',
        labelEn: 'X',
        labelUr: 'ایکس',
      );

      expect(option.imageAsset, isNull);
      expect(option.letter, isNull);
    });

    test('supports const construction', () {
      const option = GameAnswerOption(
        id: 'opt_const',
        labelEn: 'Const',
        labelUr: 'کانسٹ',
      );
      expect(option.id, 'opt_const');
    });
  });

  group('GameAnswerOption — toMap', () {
    test('serializes all fields including optionals', () {
      final option = GameAnswerOption(
        id: 'opt_apple',
        labelEn: 'Apple',
        labelUr: 'سیب',
        imageAsset: 'assets/images/apple.png',
        letter: 'A',
      );

      final map = option.toMap();

      expect(map['id'], 'opt_apple');
      expect(map['labelEn'], 'Apple');
      expect(map['labelUr'], 'سیب');
      expect(map['imageAsset'], 'assets/images/apple.png');
      expect(map['letter'], 'A');
    });

    test('writes optional fields as null when absent', () {
      final option = GameAnswerOption(
        id: 'opt_x',
        labelEn: 'X',
        labelUr: 'ایکس',
      );

      final map = option.toMap();

      expect(map.containsKey('imageAsset'), isTrue);
      expect(map['imageAsset'], isNull);
      expect(map.containsKey('letter'), isTrue);
      expect(map['letter'], isNull);
    });
  });

  group('GameAnswerOption — fromMap', () {
    test('reconstructs an option from a full map', () {
      final map = <String, dynamic>{
        'id': 'opt_apple',
        'labelEn': 'Apple',
        'labelUr': 'سیب',
        'imageAsset': 'assets/images/apple.png',
        'letter': 'A',
      };

      final option = GameAnswerOption.fromMap(map);

      expect(option.id, 'opt_apple');
      expect(option.labelEn, 'Apple');
      expect(option.labelUr, 'سیب');
      expect(option.imageAsset, 'assets/images/apple.png');
      expect(option.letter, 'A');
    });

    test('defaults missing optional fields to null', () {
      final map = <String, dynamic>{
        'id': 'opt_x',
        'labelEn': 'X',
        'labelUr': 'ایکس',
      };

      final option = GameAnswerOption.fromMap(map);

      expect(option.imageAsset, isNull);
      expect(option.letter, isNull);
    });

    test('coerces wrong-typed optional fields to null', () {
      final map = <String, dynamic>{
        'id': 'opt_x',
        'labelEn': 'X',
        'labelUr': 'ایکس',
        'imageAsset': 42,
        'letter': 7,
      };

      final option = GameAnswerOption.fromMap(map);

      expect(option.imageAsset, isNull);
      expect(option.letter, isNull);
    });

    test('throws FormatException for an empty id', () {
      final map = <String, dynamic>{
        'id': '',
        'labelEn': 'Apple',
        'labelUr': 'سیب',
      };
      expect(
        () => GameAnswerOption.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException for a non-string id', () {
      final map = <String, dynamic>{
        'id': 123,
        'labelEn': 'Apple',
        'labelUr': 'سیب',
      };
      expect(
        () => GameAnswerOption.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException for an empty labelEn', () {
      final map = <String, dynamic>{
        'id': 'opt_x',
        'labelEn': '',
        'labelUr': 'سیب',
      };
      expect(
        () => GameAnswerOption.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException for an empty labelUr', () {
      final map = <String, dynamic>{
        'id': 'opt_x',
        'labelEn': 'X',
        'labelUr': '',
      };
      expect(
        () => GameAnswerOption.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException for missing required fields', () {
      final map = <String, dynamic>{'labelEn': 'X', 'labelUr': 'ایکس'};
      expect(
        () => GameAnswerOption.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('GameAnswerOption — round-trip', () {
    test('toMap / fromMap preserves every field', () {
      final original = GameAnswerOption(
        id: 'opt_apple',
        labelEn: 'Apple',
        labelUr: 'سیب',
        imageAsset: 'assets/images/apple.png',
        letter: 'A',
      );

      final restored = GameAnswerOption.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.labelEn, original.labelEn);
      expect(restored.labelUr, original.labelUr);
      expect(restored.imageAsset, original.imageAsset);
      expect(restored.letter, original.letter);
    });

    test('round-trip preserves null optional fields', () {
      final original = GameAnswerOption(
        id: 'opt_x',
        labelEn: 'X',
        labelUr: 'ایکس',
      );

      final restored = GameAnswerOption.fromMap(original.toMap());

      expect(restored.imageAsset, isNull);
      expect(restored.letter, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // GameQuestion — construction
  // ---------------------------------------------------------------------------

  group('GameQuestion — construction', () {
    test('assigns every field from the constructor', () {
      final question = buildQuestion();

      expect(question.id, 'q_apple_01');
      expect(question.levelId, 'level_01');
      expect(question.type, GameQuestionType.pictureMatch);
      expect(question.promptEn, 'Which picture starts with A?');
      expect(question.promptUr, 'کون سی تصویر A سے شروع ہوتی ہے؟');
      expect(question.hintEn, 'Apple starts with A.');
      expect(question.hintUr, 'Apple A سے شروع ہوتا ہے۔');
      expect(question.correctOptionId, 'opt_apple');
      expect(question.order, 0);
      expect(question.targetLetter, 'A');
      expect(question.imageAsset, isNull);
      expect(question.audioAsset, isNull);
      expect(question.options, hasLength(3));
    });

    test('supports every GameQuestionType enum value', () {
      for (final type in GameQuestionType.values) {
        final question = buildQuestion(type: type);
        expect(question.type, type);
      }
    });

    test('accepts an empty options list (validation catches it later)', () {
      final question = buildQuestion(options: <GameAnswerOption>[]);
      expect(question.options, isEmpty);
    });

    test('exposes options as an unmodifiable list', () {
      final question = buildQuestion();

      expect(
        () => question.options.add(buildOption(id: 'opt_x')),
        throwsUnsupportedError,
      );
      expect(() => question.options.removeAt(0), throwsUnsupportedError);
      expect(
        () => question.options[0] = buildOption(id: 'opt_y'),
        throwsUnsupportedError,
      );
    });

    test('defensively copies the caller-provided options list', () {
      final sourceOptions = <GameAnswerOption>[buildOption()];
      final question = buildQuestion(options: sourceOptions);

      sourceOptions.add(buildOption(id: 'opt_late'));

      expect(question.options, hasLength(1));
      expect(question.options.single.id, 'opt_apple');
    });
  });

  // ---------------------------------------------------------------------------
  // GameQuestion — toMap
  // ---------------------------------------------------------------------------

  group('GameQuestion — toMap', () {
    test('serializes every field with the expected keys', () {
      final question = buildQuestion(
        imageAsset: 'assets/images/prompt.png',
        audioAsset: 'assets/audio/prompt.mp3',
      );

      final map = question.toMap();

      expect(map['id'], 'q_apple_01');
      expect(map['levelId'], 'level_01');
      expect(map['type'], 'pictureMatch');
      expect(map['promptEn'], 'Which picture starts with A?');
      expect(map['promptUr'], 'کون سی تصویر A سے شروع ہوتی ہے؟');
      expect(map['hintEn'], 'Apple starts with A.');
      expect(map['hintUr'], 'Apple A سے شروع ہوتا ہے۔');
      expect(map['correctOptionId'], 'opt_apple');
      expect(map['order'], 0);
      expect(map['targetLetter'], 'A');
      expect(map['imageAsset'], 'assets/images/prompt.png');
      expect(map['audioAsset'], 'assets/audio/prompt.mp3');
      expect(map['options'], isA<List<Map<String, dynamic>>>());
    });

    test('serializes the enum by name', () {
      for (final type in GameQuestionType.values) {
        final map = buildQuestion(type: type).toMap();
        expect(map['type'], type.name);
      }
    });

    test('writes null optional fields', () {
      final map = buildQuestion().toMap();

      expect(map.containsKey('targetLetter'), isTrue);
      expect(map.containsKey('imageAsset'), isTrue);
      expect(map.containsKey('audioAsset'), isTrue);
    });

    test('serializes nested options recursively', () {
      final map = buildQuestion().toMap();
      final options = map['options'] as List<Map<String, dynamic>>;

      expect(options, hasLength(3));
      expect(options.first['id'], 'opt_apple');
      expect(options.first['labelEn'], 'Apple');
      expect(options.first['labelUr'], 'سیب');
      expect(options.first['imageAsset'], 'assets/images/apple.png');
      expect(options.first['letter'], 'A');
    });
  });

  // ---------------------------------------------------------------------------
  // GameQuestion — fromMap
  // ---------------------------------------------------------------------------

  group('GameQuestion — fromMap', () {
    test('reconstructs a question from a full map', () {
      final map = buildQuestionMap();

      final question = GameQuestion.fromMap(map);

      expect(question.id, 'q_apple_01');
      expect(question.levelId, 'level_01');
      expect(question.type, GameQuestionType.pictureMatch);
      expect(question.promptEn, 'Which picture starts with A?');
      expect(question.promptUr, 'کون سی تصویر A سے شروع ہوتی ہے؟');
      expect(question.hintEn, 'Apple starts with A.');
      expect(question.hintUr, 'Apple A سے شروع ہوتا ہے۔');
      expect(question.correctOptionId, 'opt_apple');
      expect(question.order, 0);
      expect(question.targetLetter, 'A');
      expect(question.options, hasLength(3));
      expect(question.options.first.id, 'opt_apple');
    });

    test('falls back to mixedChallenge for an unknown type string', () {
      final map = buildQuestionMap(type: 'someFutureType');

      final question = GameQuestion.fromMap(map);

      expect(question.type, GameQuestionType.mixedChallenge);
    });

    test('falls back to mixedChallenge for a non-string type', () {
      final map = buildQuestionMap();
      map['type'] = 42;

      final question = GameQuestion.fromMap(map);

      expect(question.type, GameQuestionType.mixedChallenge);
    });

    test('coerces wrong-typed optional fields to null', () {
      final map = buildQuestionMap();
      map['targetLetter'] = 7;
      map['imageAsset'] = 42;
      map['audioAsset'] = <String>['not-a-string'];

      final question = GameQuestion.fromMap(map);

      expect(question.targetLetter, isNull);
      expect(question.imageAsset, isNull);
      expect(question.audioAsset, isNull);
    });

    test('produces an unmodifiable options list', () {
      final question = GameQuestion.fromMap(buildQuestionMap());

      expect(
        () => question.options.add(buildOption(id: 'opt_x')),
        throwsUnsupportedError,
      );
    });

    test('throws FormatException for an empty id', () {
      final map = buildQuestionMap(id: '');
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for an empty levelId', () {
      final map = buildQuestionMap(levelId: '');
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for an empty correctOptionId', () {
      final map = buildQuestionMap(correctOptionId: '');
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string promptEn', () {
      final map = buildQuestionMap();
      map['promptEn'] = 123;
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-string hintUr', () {
      final map = buildQuestionMap();
      map['hintUr'] = false;
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a non-integer order', () {
      final map = buildQuestionMap();
      map['order'] = '0';
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException when options is not a list', () {
      final map = buildQuestionMap();
      map['options'] = <String, dynamic>{};
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException when an option item is not a map', () {
      final map = buildQuestionMap();
      map['options'] = <dynamic>['not-a-map'];
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a malformed nested option', () {
      final map = buildQuestionMap();
      map['options'] = <Map<String, dynamic>>[
        <String, dynamic>{'id': '', 'labelEn': 'Apple', 'labelUr': 'سیب'},
      ];
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });

    test('throws FormatException for a missing required field', () {
      final map = buildQuestionMap();
      map.remove('promptEn');
      expect(() => GameQuestion.fromMap(map), throwsA(isA<FormatException>()));
    });
  });

  // ---------------------------------------------------------------------------
  // GameQuestion — round-trip
  // ---------------------------------------------------------------------------

  group('GameQuestion — round-trip', () {
    test('toMap / fromMap preserves every field', () {
      final original = buildQuestion(
        imageAsset: 'assets/images/prompt.png',
        audioAsset: 'assets/audio/prompt.mp3',
      );

      final restored = GameQuestion.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.levelId, original.levelId);
      expect(restored.type, original.type);
      expect(restored.promptEn, original.promptEn);
      expect(restored.promptUr, original.promptUr);
      expect(restored.hintEn, original.hintEn);
      expect(restored.hintUr, original.hintUr);
      expect(restored.correctOptionId, original.correctOptionId);
      expect(restored.order, original.order);
      expect(restored.targetLetter, original.targetLetter);
      expect(restored.imageAsset, original.imageAsset);
      expect(restored.audioAsset, original.audioAsset);
      expect(restored.options.length, original.options.length);
      for (var i = 0; i < original.options.length; i++) {
        expect(restored.options[i].id, original.options[i].id);
        expect(restored.options[i].labelEn, original.options[i].labelEn);
        expect(restored.options[i].labelUr, original.options[i].labelUr);
        expect(restored.options[i].imageAsset, original.options[i].imageAsset);
        expect(restored.options[i].letter, original.options[i].letter);
      }
    });

    test('round-trip preserves null optional fields', () {
      final original = buildQuestion(targetLetter: null);

      final restored = GameQuestion.fromMap(original.toMap());

      expect(restored.targetLetter, isNull);
      expect(restored.imageAsset, isNull);
      expect(restored.audioAsset, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // GameQuestion — validate / isValid
  // ---------------------------------------------------------------------------

  group('GameQuestion — validate', () {
    test('returns an empty list for a valid question', () {
      expect(buildQuestion().validate(), isEmpty);
    });

    test('flags an empty id', () {
      final errors = buildQuestion(id: '').validate();
      expect(errors, isNotEmpty);
      expect(errors.any((e) => e.toLowerCase().contains('id')), isTrue);
    });

    test('flags an empty levelId', () {
      final errors = buildQuestion(levelId: '').validate();
      expect(errors, isNotEmpty);
    });

    test('flags an empty promptEn', () {
      final errors = buildQuestion(promptEn: '').validate();
      expect(errors, isNotEmpty);
    });

    test('flags an empty promptUr', () {
      final errors = buildQuestion(promptUr: '').validate();
      expect(errors, isNotEmpty);
    });

    test('flags an empty correctOptionId', () {
      final errors = buildQuestion(correctOptionId: '').validate();
      expect(errors, isNotEmpty);
    });

    test('flags a negative order', () {
      final errors = buildQuestion(order: -1).validate();
      expect(errors, isNotEmpty);
    });

    test('flags an empty options list', () {
      final errors = buildQuestion(options: <GameAnswerOption>[]).validate();
      expect(errors, isNotEmpty);
    });

    test('flags an option with an empty id', () {
      final errors = buildQuestion(
        options: <GameAnswerOption>[
          buildOption(id: ''),
          buildOption(id: 'opt_ball', labelEn: 'Ball', labelUr: 'گیند'),
        ],
      ).validate();
      expect(errors, isNotEmpty);
    });

    test('flags an option with an empty labelEn', () {
      final errors = buildQuestion(
        options: <GameAnswerOption>[
          buildOption(labelEn: ''),
          buildOption(id: 'opt_ball', labelEn: 'Ball', labelUr: 'گیند'),
        ],
      ).validate();
      expect(errors, isNotEmpty);
    });

    test('flags an option with an empty labelUr', () {
      final errors = buildQuestion(
        options: <GameAnswerOption>[
          buildOption(labelUr: ''),
          buildOption(id: 'opt_ball', labelEn: 'Ball', labelUr: 'گیند'),
        ],
      ).validate();
      expect(errors, isNotEmpty);
    });

    test('flags duplicate option ids', () {
      final errors = buildQuestion(
        options: <GameAnswerOption>[
          buildOption(id: 'opt_dup'),
          buildOption(id: 'opt_dup', labelEn: 'Duplicate', labelUr: 'ڈپلیکیٹ'),
        ],
      ).validate();
      expect(errors, isNotEmpty);
    });

    test('flags a correctOptionId that does not match any option', () {
      final errors = buildQuestion(correctOptionId: 'opt_missing').validate();
      expect(errors, isNotEmpty);
    });

    test('flags a multi-character targetLetter', () {
      final errors = buildQuestion(targetLetter: 'AB').validate();
      expect(errors, isNotEmpty);
    });

    test('flags a non-letter targetLetter', () {
      final errors = buildQuestion(targetLetter: '1').validate();
      expect(errors, isNotEmpty);
    });

    test('accepts an uppercase targetLetter', () {
      expect(buildQuestion(targetLetter: 'A').validate(), isEmpty);
    });

    test('accepts a lowercase targetLetter', () {
      expect(buildQuestion(targetLetter: 'a').validate(), isEmpty);
    });

    test('accepts a null targetLetter', () {
      expect(buildQuestion(targetLetter: null).validate(), isEmpty);
    });
  });

  group('GameQuestion — isValid', () {
    test('returns true for a valid question', () {
      expect(buildQuestion().isValid(), isTrue);
    });

    test('returns false for an invalid question', () {
      expect(buildQuestion(id: '').isValid(), isFalse);
    });

    test('returns false when correctOptionId is missing from options', () {
      expect(buildQuestion(correctOptionId: 'opt_unknown').isValid(), isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // GameQuestion — toString
  // ---------------------------------------------------------------------------

  group('GameQuestion — toString', () {
    test('includes the id, levelId, type, order and option count', () {
      final text = buildQuestion().toString();
      expect(text, contains('q_apple_01'));
      expect(text, contains('level_01'));
      expect(text, contains('pictureMatch'));
      expect(text, contains('order: 0'));
      expect(text, contains('options: 3'));
    });
  });
}
