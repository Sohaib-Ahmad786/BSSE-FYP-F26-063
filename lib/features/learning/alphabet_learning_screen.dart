// lib/features/learning/alphabet_learning_screen.dart

import 'dart:math';

import 'package:flutter/material.dart';

import 'models/child_profile.dart';
import 'progress/models/learning_progress.dart';
import 'progress/repositories/learning_progress_repository.dart';

import 'package:flutter_tts/flutter_tts.dart' as tts_pkg;

/// Toddl-AR Alphabet Learning screen.
///
/// Browse mode lets the child explore all 26 letters with Previous / Next
/// navigation and TTS pronunciation.
///
/// Play mode is a voice-guided mini-game session with four modes:
///   • Find the Letter
///   • Picture Match
///   • Pop the Balloon
///   • Feed the Monster
///
/// Scoring counts only first attempts. Retries never inflate accuracy.
/// On completion a [LearningProgress] is saved via
/// [LearningProgressRepository.createProgress].
///
/// Audio is a hard requirement for gameplay. A genuine TTS failure mid-session
/// aborts the game cleanly without saving a completed record, and the
/// audio-unavailable UI with a retry option is shown. An overlapping-speech
/// request (the "skipped" case) is NOT a failure and never aborts.
class AlphabetLearningScreen extends StatefulWidget {
  const AlphabetLearningScreen({
    super.key,
    required this.child,
    this.progressRepository,
  });

  final ChildProfile child;
  final LearningProgressRepository? progressRepository;

  @override
  State<AlphabetLearningScreen> createState() => _AlphabetLearningScreenState();
}

// ---------------------------------------------------------------------------
// Alphabet dataset
// ---------------------------------------------------------------------------

class _LetterEntry {
  const _LetterEntry({
    required this.upper,
    required this.lower,
    required this.word,
    required this.emoji,
  });

  final String upper;
  final String lower;
  final String word;
  final String emoji;
}

const List<_LetterEntry> _alphabet = <_LetterEntry>[
  _LetterEntry(upper: 'A', lower: 'a', word: 'Apple', emoji: '🍎'),
  _LetterEntry(upper: 'B', lower: 'b', word: 'Ball', emoji: '⚽'),
  _LetterEntry(upper: 'C', lower: 'c', word: 'Cat', emoji: '🐱'),
  _LetterEntry(upper: 'D', lower: 'd', word: 'Dog', emoji: '🐶'),
  _LetterEntry(upper: 'E', lower: 'e', word: 'Elephant', emoji: '🐘'),
  _LetterEntry(upper: 'F', lower: 'f', word: 'Fish', emoji: '🐟'),
  _LetterEntry(upper: 'G', lower: 'g', word: 'Grapes', emoji: '🍇'),
  _LetterEntry(upper: 'H', lower: 'h', word: 'House', emoji: '🏠'),
  _LetterEntry(upper: 'I', lower: 'i', word: 'Ice Cream', emoji: '🍦'),
  _LetterEntry(upper: 'J', lower: 'j', word: 'Juice', emoji: '🧃'),
  _LetterEntry(upper: 'K', lower: 'k', word: 'Kite', emoji: '🪁'),
  _LetterEntry(upper: 'L', lower: 'l', word: 'Lion', emoji: '🦁'),
  _LetterEntry(upper: 'M', lower: 'm', word: 'Monkey', emoji: '🐒'),
  _LetterEntry(upper: 'N', lower: 'n', word: 'Nest', emoji: '🪺'),
  _LetterEntry(upper: 'O', lower: 'o', word: 'Orange', emoji: '🍊'),
  _LetterEntry(upper: 'P', lower: 'p', word: 'Penguin', emoji: '🐧'),
  _LetterEntry(upper: 'Q', lower: 'q', word: 'Queen', emoji: '👑'),
  _LetterEntry(upper: 'R', lower: 'r', word: 'Rabbit', emoji: '🐰'),
  _LetterEntry(upper: 'S', lower: 's', word: 'Sun', emoji: '☀️'),
  _LetterEntry(upper: 'T', lower: 't', word: 'Tiger', emoji: '🐯'),
  _LetterEntry(upper: 'U', lower: 'u', word: 'Umbrella', emoji: '☂️'),
  _LetterEntry(upper: 'V', lower: 'v', word: 'Van', emoji: '🚐'),
  _LetterEntry(upper: 'W', lower: 'w', word: 'Watch', emoji: '⌚'),
  _LetterEntry(upper: 'X', lower: 'x', word: 'Xylophone', emoji: '🎼'),
  _LetterEntry(upper: 'Y', lower: 'y', word: 'Yo-yo', emoji: '🪀'),
  _LetterEntry(upper: 'Z', lower: 'z', word: 'Zebra', emoji: '🦓'),
];

// ---------------------------------------------------------------------------
// Game model
// ---------------------------------------------------------------------------

enum _GameMode { findLetter, pictureMatch, popBalloon, feedMonster }

class _GameRound {
  const _GameRound({
    required this.mode,
    required this.target,
    required this.options,
    required this.correctIndex,
  });

  final _GameMode mode;
  final _LetterEntry target;
  final List<_LetterEntry> options;
  final int correctIndex;

  String get instruction {
    switch (mode) {
      case _GameMode.findLetter:
        return 'Find the letter ${target.upper}.';
      case _GameMode.pictureMatch:
        return 'Where is the ${target.word}?';
      case _GameMode.popBalloon:
        return 'Pop the letter ${target.upper}.';
      case _GameMode.feedMonster:
        return 'Feed me a ${target.word}.';
    }
  }

  String get successSpeech {
    switch (mode) {
      case _GameMode.findLetter:
        return 'Amazing! You found ${target.upper}!';
      case _GameMode.pictureMatch:
        return 'Wonderful! ${target.word} starts with ${target.upper}!';
      case _GameMode.popBalloon:
        return 'Pop! Great job!';
      case _GameMode.feedMonster:
        return 'Yummy! Thank you!';
    }
  }

  String get retrySpeech {
    switch (mode) {
      case _GameMode.findLetter:
        return 'Good try! Look for ${target.upper}.';
      case _GameMode.pictureMatch:
        return 'Good try! Find the ${target.word}.';
      case _GameMode.popBalloon:
        return 'Good try! Pop ${target.upper}.';
      case _GameMode.feedMonster:
        return 'Good try! I want ${target.word}.';
    }
  }
}

class _QuestionGenerator {
  _QuestionGenerator({required this.optionCount, Random? random})
    : _rng = random ?? Random();

  final int optionCount;
  final Random _rng;

  List<_GameRound> buildSession({required int roundCount}) {
    final rounds = <_GameRound>[];
    int? previousTargetIndex;
    final modeHistory = <_GameMode>[];

    for (var i = 0; i < roundCount; i++) {
      final targetIndex = _pickTargetIndex(previousTargetIndex);
      previousTargetIndex = targetIndex;
      final target = _alphabet[targetIndex];

      final mode = _pickMode(modeHistory);
      modeHistory.add(mode);

      final options = _buildOptions(targetIndex);
      final correctPosition = options.indexOf(target);

      rounds.add(
        _GameRound(
          mode: mode,
          target: target,
          options: options,
          correctIndex: correctPosition,
        ),
      );
    }
    return rounds;
  }

  int _pickTargetIndex(int? avoid) {
    if (avoid == null) return _rng.nextInt(_alphabet.length);
    int pick;
    do {
      pick = _rng.nextInt(_alphabet.length);
    } while (pick == avoid);
    return pick;
  }

  _GameMode _pickMode(List<_GameMode> history) {
    final modes = _GameMode.values.toList()..shuffle(_rng);
    if (history.length >= 2 &&
        history[history.length - 1] == history[history.length - 2]) {
      final forbidden = history.last;
      modes.removeWhere((m) => m == forbidden);
    }
    return modes.first;
  }

  List<_LetterEntry> _buildOptions(int correctIndex) {
    final target = _alphabet[correctIndex];
    final pool = List<int>.generate(_alphabet.length, (i) => i)
      ..remove(correctIndex)
      ..shuffle(_rng);
    final distractors = pool.take(optionCount - 1).map((i) => _alphabet[i]);
    return <_LetterEntry>[target, ...distractors]..shuffle(_rng);
  }
}

// ---------------------------------------------------------------------------
// TTS status and speech result
// ---------------------------------------------------------------------------

enum _TtsStatus { initializing, ready, unavailable }

/// Explicit outcome of a single `_speak()` call.
///
/// Conflating "failed" with "skipped" into a single `bool` caused a bug
/// where pressing "Say It Again" during the instruction speech aborted the
/// game. These three states are kept distinct so callers can react correctly.
enum _SpeakResult {
  /// The phrase was fully spoken (or at least dispatched to a working TTS).
  spoken,

  /// A speech request was rejected because another speech was already in
  /// progress. This is *not* a failure. Callers must never abort on this.
  skipped,

  /// An actual TTS failure occurred. The status has been set to unavailable
  /// and the caller should abort the current game.
  failed,
}

// ---------------------------------------------------------------------------
// Screen state
// ---------------------------------------------------------------------------

class _AlphabetLearningScreenState extends State<AlphabetLearningScreen> {
  int _selectedIndex = 0;

  bool _gameActive = false;
  bool _gameFinished = false;
  int _roundIndex = 0;
  List<_GameRound> _rounds = const <_GameRound>[];
  int? _selectedOption;
  bool _answeredCorrectly = false;
  bool _roundLocked = false;
  bool _processingAnswer = false;
  bool _hasRetriedThisRound = false;
  int _firstTryCorrect = 0;
  int _totalRetries = 0;

  bool _saving = false;
  bool _saveSucceeded = false;
  String? _saveError;

  tts_pkg.FlutterTts? _tts;
  _TtsStatus _ttsStatus = _TtsStatus.initializing;
  bool _speaking = false;

  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    if (!mounted) return;
    _safeSetState(() => _ttsStatus = _TtsStatus.initializing);
    try {
      final instance = tts_pkg.FlutterTts();
      await instance.setLanguage('en-US');
      await instance.setSpeechRate(0.42);
      await instance.setVolume(1.0);
      await instance.setPitch(1.05);
      try {
        await instance.awaitSpeakCompletion(true);
      } catch (_) {
        // Older plugin versions may not expose this.
      }
      if (!mounted) return;
      _safeSetState(() {
        _tts = instance;
        _ttsStatus = _TtsStatus.ready;
      });
    } catch (_) {
      if (!mounted) return;
      _safeSetState(() {
        _tts = null;
        _ttsStatus = _TtsStatus.unavailable;
      });
    }
  }

  @override
  void dispose() {
    _disposed = true;
    try {
      _tts?.stop();
    } catch (_) {}
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!mounted || _disposed) return;
    setState(fn);
  }

  // -----------------------------------------------------------------------
  // Browse-mode helpers
  // -----------------------------------------------------------------------

  _LetterEntry get _currentLetter => _alphabet[_selectedIndex];

  void _selectLetter(int index) {
    if (index < 0 || index >= _alphabet.length) return;
    _safeSetState(() => _selectedIndex = index);
  }

  void _previous() {
    if (_selectedIndex > 0) _safeSetState(() => _selectedIndex -= 1);
  }

  void _next() {
    if (_selectedIndex < _alphabet.length - 1) {
      _safeSetState(() => _selectedIndex += 1);
    }
  }

  Future<void> _speakLetter() async {
    final entry = _currentLetter;
    await _speak('${entry.upper} is for ${entry.word}');
  }

  /// Speak [phrase] and report the outcome via [_SpeakResult].
  ///
  /// The three outcomes are deliberately distinct:
  ///   • [spoken]  — the phrase was played.
  ///   • [skipped] — another speech is already in progress; the request was
  ///                 ignored on purpose. Callers must not treat this as a
  ///                 failure.
  ///   • [failed]  — the TTS engine raised an error. `_ttsStatus` has been
  ///                 flipped to unavailable and callers should abort.
  Future<_SpeakResult> _speak(String phrase) async {
    if (_disposed) return _SpeakResult.skipped;
    if (_ttsStatus != _TtsStatus.ready || _tts == null) {
      // TTS not ready is a real, persistent condition, but from the caller's
      // perspective we want them to abort with the retry card only when we
      // genuinely couldn't speak. Treating "not ready" as failed is correct.
      _safeSetState(() => _ttsStatus = _TtsStatus.unavailable);
      return _SpeakResult.failed;
    }
    if (_speaking) {
      // Overlapping request: reject gracefully, do not touch TTS, do not
      // flip status, do not fail the game.
      return _SpeakResult.skipped;
    }

    _speaking = true;
    try {
      await _tts!.stop();
      await _tts!.speak(phrase);
      return _SpeakResult.spoken;
    } catch (_) {
      if (!mounted) return _SpeakResult.failed;
      _safeSetState(() => _ttsStatus = _TtsStatus.unavailable);
      return _SpeakResult.failed;
    } finally {
      _speaking = false;
    }
  }

  // -----------------------------------------------------------------------
  // Game session flow
  // -----------------------------------------------------------------------

  int get _optionsPerRound => widget.child.ageInYears >= 5 ? 4 : 3;

  void _startGame() {
    if (_ttsStatus != _TtsStatus.ready) return;
    final generator = _QuestionGenerator(optionCount: _optionsPerRound);
    final rounds = generator.buildSession(roundCount: 10);
    _safeSetState(() {
      _gameActive = true;
      _gameFinished = false;
      _roundIndex = 0;
      _rounds = rounds;
      _selectedOption = null;
      _answeredCorrectly = false;
      _roundLocked = false;
      _processingAnswer = false;
      _hasRetriedThisRound = false;
      _firstTryCorrect = 0;
      _totalRetries = 0;
      _saving = false;
      _saveSucceeded = false;
      _saveError = null;
    });
    _announceRound();
  }

  /// Announce the current round's instruction.
  ///
  /// Outcomes:
  ///   • spoken  — fine, wait for the child's tap.
  ///   • skipped — overlapping request; do nothing. Do NOT abort.
  ///   • failed  — genuine TTS failure; abort the game and show retry card.
  Future<void> _announceRound() async {
    if (_disposed || _rounds.isEmpty) return;
    if (_roundIndex >= _rounds.length) return;
    if (_speaking) {
      // Pre-empt here too: do not even attempt to speak while speech is
      // already active. This makes "skipped" a rare safety net rather than
      // the normal path.
      return;
    }
    final round = _rounds[_roundIndex];
    final result = await _speak(round.instruction);
    if (_disposed) return;
    if (result == _SpeakResult.failed) {
      _abortGameDueToAudioFailure();
    }
    // `_SpeakResult.skipped` and `_SpeakResult.spoken` are both fine.
  }

  /// Abort because of a genuine TTS failure (not an overlap).
  void _abortGameDueToAudioFailure() {
    if (_disposed) return;
    _safeSetState(() {
      _gameActive = false;
      _gameFinished = false;
      _rounds = const <_GameRound>[];
      _roundIndex = 0;
      _selectedOption = null;
      _answeredCorrectly = false;
      _roundLocked = false;
      _processingAnswer = false;
      _hasRetriedThisRound = false;
      _saveError = null;
      _saveSucceeded = false;
      _saving = false;
      // _ttsStatus has already been set to unavailable by `_speak`.
    });
  }

  Future<void> _handleAnswer(int optionIndex) async {
    if (_processingAnswer || _roundLocked || _answeredCorrectly) return;
    if (_rounds.isEmpty || _roundIndex >= _rounds.length) return;
    if (_speaking) return; // never accept answers mid-instruction/feedback

    final round = _rounds[_roundIndex];
    final isCorrect = optionIndex == round.correctIndex;

    if (isCorrect) {
      _safeSetState(() {
        _selectedOption = optionIndex;
        _answeredCorrectly = true;
        _roundLocked = true;
        _processingAnswer = true;
        if (!_hasRetriedThisRound) _firstTryCorrect += 1;
      });

      final result = await _speak(round.successSpeech);
      if (_disposed) return;
      if (result == _SpeakResult.failed) {
        _safeSetState(() => _processingAnswer = false);
        _abortGameDueToAudioFailure();
        return;
      }
      // `skipped` here would mean an overlapping speech we couldn't queue;
      // it's not fatal, so proceed.

      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (_disposed) return;
      _safeSetState(() => _processingAnswer = false);
      await _advanceRound();
    } else {
      _safeSetState(() {
        _selectedOption = optionIndex;
        _processingAnswer = true;
        _totalRetries += 1;
        _hasRetriedThisRound = true;
      });

      final result = await _speak(round.retrySpeech);
      if (_disposed) return;
      if (result == _SpeakResult.failed) {
        _safeSetState(() => _processingAnswer = false);
        _abortGameDueToAudioFailure();
        return;
      }

      _safeSetState(() {
        _processingAnswer = false;
        // Keep _selectedOption so the child still sees the "Good try" hint.
      });
    }
  }

  Future<void> _advanceRound() async {
    if (_disposed) return;
    if (_roundIndex + 1 >= _rounds.length) {
      _safeSetState(() {
        _gameActive = false;
        _gameFinished = true;
      });
      // The final congrats line is best-effort. A failure here does not
      // abort the already-completed session.
      await _speak('Great job! You did it!');
      if (_disposed) return;
      await _saveProgress();
    } else {
      _safeSetState(() {
        _roundIndex += 1;
        _selectedOption = null;
        _answeredCorrectly = false;
        _roundLocked = false;
        _processingAnswer = false;
        _hasRetriedThisRound = false;
      });
      await _announceRound();
    }
  }

  // -----------------------------------------------------------------------
  // Scoring and persistence
  // -----------------------------------------------------------------------

  int get _totalRounds => _rounds.length;

  int get _starsEarned {
    if (_totalRounds == 0) return 0;
    final ratio = _firstTryCorrect / _totalRounds;
    if (ratio >= 0.8) return 3;
    if (ratio >= 0.5) return 2;
    if (ratio > 0) return 1;
    return 0;
  }

  Future<void> _saveProgress() async {
    if (_disposed) return;
    _safeSetState(() {
      _saving = true;
      _saveSucceeded = false;
      _saveError = null;
    });

    try {
      final repo = widget.progressRepository ?? LearningProgressRepository();
      final now = DateTime.now();
      final total = _totalRounds;
      final accuracy = total == 0 ? 0.0 : (_firstTryCorrect / total) * 100.0;

      final progress = LearningProgress(
        id: '',
        childId: widget.child.id,
        activityType: LearningActivityType.alphabet,
        activityId: 'alphabet_game_${now.millisecondsSinceEpoch}',
        score: _firstTryCorrect,
        maxScore: total,
        accuracy: accuracy,
        isCompleted: true,
        starsEarned: _starsEarned,
        status: LearningAttemptStatus.completed,
        createdAt: now,
        updatedAt: now,
        completedAt: now,
      );

      await repo.createProgress(childId: widget.child.id, progress: progress);

      if (_disposed) return;
      _safeSetState(() {
        _saving = false;
        _saveSucceeded = true;
      });
    } catch (_) {
      if (_disposed) return;
      _safeSetState(() {
        _saving = false;
        _saveError =
            'We couldn\'t save your progress right now. Please try again.';
      });
    }
  }

  // -----------------------------------------------------------------------
  // Build
  // -----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final inPlay = _gameActive || _gameFinished;
    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        title: Text(
          inPlay ? 'Fun Games' : 'Learn Alphabets',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF1F2A44),
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF1F2A44)),
        actions: [
          if (inPlay)
            IconButton(
              tooltip: 'Exit game',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                try {
                  _tts?.stop();
                } catch (_) {}
                _safeSetState(() {
                  _gameActive = false;
                  _gameFinished = false;
                  _rounds = const <_GameRound>[];
                  _roundIndex = 0;
                  _selectedOption = null;
                  _answeredCorrectly = false;
                  _roundLocked = false;
                  _processingAnswer = false;
                  _hasRetriedThisRound = false;
                });
              },
            ),
        ],
      ),
      body: SafeArea(
        child: _gameFinished
            ? _buildGameResult()
            : _gameActive
            ? _buildGameArea()
            : _buildBrowseArea(),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Browse area
  // -----------------------------------------------------------------------

  Widget _buildBrowseArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hp = constraints.maxWidth >= 600 ? 28.0 : 16.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hp, 8, hp, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildChildHeader(),
                  const SizedBox(height: 16),
                  _buildBrowseProgressBar(),
                  const SizedBox(height: 16),
                  _buildLetterGrid(),
                  const SizedBox(height: 20),
                  _buildMainLearningCard(),
                  const SizedBox(height: 20),
                  _buildStartGameArea(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChildHeader() {
    final name = widget.child.displayName.trim().isEmpty
        ? 'Little Learner'
        : widget.child.displayName.trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFE29A), Color(0xFFFFA69E)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              name.characters.first.toUpperCase(),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F2A44),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, $name!',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F2A44),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Age ${widget.child.ageInYears} · Let\'s learn A to Z!',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64708A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrowseProgressBar() {
    final current = _selectedIndex + 1;
    const total = 26;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Letter $current of $total',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F2A44),
                ),
              ),
              Text(
                '${(current / total * 100).round()}%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3A7BD5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: current / total,
              minHeight: 8,
              backgroundColor: const Color(0xFFCDE8FF),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF3A7BD5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLetterGrid() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: List<Widget>.generate(_alphabet.length, (i) {
          final selected = i == _selectedIndex;
          final entry = _alphabet[i];
          return GestureDetector(
            onTap: () => _selectLetter(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFF3A7BD5)
                    : const Color(0xFFEAF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF3A7BD5)
                      : const Color(0xFFCDE8FF),
                ),
              ),
              child: Text(
                entry.upper,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : const Color(0xFF1F2A44),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMainLearningCard() {
    final entry = _currentLetter;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey<int>(_selectedIndex),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFCDE8FF)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1F2A44).withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  entry.upper,
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF3A7BD5),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  entry.lower,
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64708A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(entry.emoji, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 8),
            Text(
              entry.word,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F2A44),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${entry.upper} is for ${entry.word}',
              style: const TextStyle(fontSize: 14, color: Color(0xFF64708A)),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _NavButton(
                  icon: Icons.chevron_left_rounded,
                  label: 'Previous',
                  onTap: _selectedIndex > 0 ? _previous : null,
                ),
                const SizedBox(width: 12),
                _SpeakerButton(onTap: _speakLetter),
                const SizedBox(width: 12),
                _NavButton(
                  icon: Icons.chevron_right_rounded,
                  label: 'Next',
                  iconOnRight: true,
                  onTap: _selectedIndex < _alphabet.length - 1 ? _next : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartGameArea() {
    switch (_ttsStatus) {
      case _TtsStatus.initializing:
        return const SizedBox(
          height: 56,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          ),
        );
      case _TtsStatus.unavailable:
        return _AudioUnavailableCard(onRetry: _initTts);
      case _TtsStatus.ready:
        return SizedBox(
          height: 56,
          child: FilledButton.icon(
            onPressed: _startGame,
            icon: const Icon(Icons.play_circle_fill_rounded),
            label: const Text(
              'Play & Learn',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF3A7BD5),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        );
    }
  }

  // -----------------------------------------------------------------------
  // Active game area
  // -----------------------------------------------------------------------

  Widget _buildGameArea() {
    if (_rounds.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final round = _rounds[_roundIndex];
    // "Say It Again" must be disabled whenever speech is already active,
    // as well as when an answer is being processed or the round is locked.
    final canReplay = !_speaking && !_processingAnswer && !_roundLocked;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RoundHeader(
                index: _roundIndex,
                total: _totalRounds,
                modeLabel: _modeLabel(round.mode),
              ),
              const SizedBox(height: 16),
              _buildGameBody(round),
              const SizedBox(height: 16),
              _buildFeedbackBar(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: canReplay ? _announceRound : null,
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('Say It Again'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF3A7BD5),
                        side: const BorderSide(color: Color(0xFF3A7BD5)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _modeLabel(_GameMode mode) {
    switch (mode) {
      case _GameMode.findLetter:
        return 'Find the Letter';
      case _GameMode.pictureMatch:
        return 'Picture Match';
      case _GameMode.popBalloon:
        return 'Pop the Balloon';
      case _GameMode.feedMonster:
        return 'Feed the Monster';
    }
  }

  Widget _buildGameBody(_GameRound round) {
    switch (round.mode) {
      case _GameMode.findLetter:
        return _FindLetterGame(round: round, onAnswer: _handleAnswer);
      case _GameMode.pictureMatch:
        return _PictureMatchGame(round: round, onAnswer: _handleAnswer);
      case _GameMode.popBalloon:
        return _PopBalloonGame(
          key: ValueKey<int>(_roundIndex),
          round: round,
          onAnswer: _handleAnswer,
          selectedIndex: _selectedOption,
          answeredCorrectly: _answeredCorrectly,
        );
      case _GameMode.feedMonster:
        return _FeedMonsterGame(
          key: ValueKey<int>(_roundIndex),
          round: round,
          onAnswer: _handleAnswer,
          selectedIndex: _selectedOption,
          answeredCorrectly: _answeredCorrectly,
        );
    }
  }

  Widget _buildFeedbackBar() {
    if (_answeredCorrectly) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFA8E6CF).withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            Icon(Icons.celebration_rounded, color: Color(0xFF1F2A44)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Amazing! You got it!',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F2A44),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (_selectedOption != null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE29A).withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            Icon(Icons.favorite_rounded, color: Color(0xFFFFA69E)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Good try! Let\'s try again.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F2A44),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox(height: 46);
  }

  // -----------------------------------------------------------------------
  // Result
  // -----------------------------------------------------------------------

  Widget _buildGameResult() {
    final accuracy = _totalRounds == 0
        ? 0
        : ((_firstTryCorrect / _totalRounds) * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFCDE8FF)),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      size: 72,
                      color: Color(0xFFFFE29A),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Fantastic!',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2A44),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You got $_firstTryCorrect out of $_totalRounds correct.',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF64708A),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        final earned = i < _starsEarned;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            earned
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 42,
                            color: earned
                                ? const Color(0xFFFFC107)
                                : const Color(0xFFCDE8FF),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    _ResultRow(label: 'Accuracy', value: '$accuracy%'),
                    _ResultRow(label: 'Stars Earned', value: '$_starsEarned ⭐'),
                    _ResultRow(label: 'Retries', value: '$_totalRetries'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildSaveStatus(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _ttsStatus == _TtsStatus.ready
                          ? _startGame
                          : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF3A7BD5),
                        side: const BorderSide(color: Color(0xFF3A7BD5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Play Again'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF3A7BD5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaveStatus() {
    if (_saving) {
      return const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text(
            'Saving your progress...',
            style: TextStyle(fontSize: 13, color: Color(0xFF64708A)),
          ),
        ],
      );
    }
    if (_saveSucceeded) {
      return const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_rounded, color: Color(0xFFA8E6CF)),
          SizedBox(width: 8),
          Text(
            'Progress saved!',
            style: TextStyle(fontSize: 13, color: Color(0xFF64708A)),
          ),
        ],
      );
    }
    if (_saveError != null) {
      return Column(
        children: [
          Text(
            _saveError!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFFFFA69E)),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _saving ? null : _saveProgress,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry Saving'),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

// =====================================================================
// Game-round widgets
// =====================================================================

class _RoundHeader extends StatelessWidget {
  const _RoundHeader({
    required this.index,
    required this.total,
    required this.modeLabel,
  });

  final int index;
  final int total;
  final String modeLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Round ${index + 1} of $total',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F2A44),
                ),
              ),
              Text(
                modeLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3A7BD5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : (index + 1) / total,
              minHeight: 8,
              backgroundColor: const Color(0xFFCDE8FF),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF3A7BD5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FindLetterGame extends StatelessWidget {
  const _FindLetterGame({required this.round, required this.onAnswer});

  final _GameRound round;
  final Future<void> Function(int) onAnswer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Column(
        children: [
          const _VoiceHintPill(text: 'Listen and tap the right letter'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            alignment: WrapAlignment.center,
            children: List<Widget>.generate(round.options.length, (i) {
              final option = round.options[i];
              return _BigTapCard(
                width: 96,
                height: 96,
                color: const Color(0xFFEAF6FF),
                child: Text(
                  option.upper,
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF3A7BD5),
                  ),
                ),
                onTap: () => onAnswer(i),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _PictureMatchGame extends StatelessWidget {
  const _PictureMatchGame({required this.round, required this.onAnswer});

  final _GameRound round;
  final Future<void> Function(int) onAnswer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Column(
        children: [
          const _VoiceHintPill(text: 'Listen and tap the right picture'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            alignment: WrapAlignment.center,
            children: List<Widget>.generate(round.options.length, (i) {
              final option = round.options[i];
              return _BigTapCard(
                width: 110,
                height: 130,
                color: const Color(0xFFFFF7E6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(option.emoji, style: const TextStyle(fontSize: 46)),
                    const SizedBox(height: 4),
                    Text(
                      option.word,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F2A44),
                      ),
                    ),
                  ],
                ),
                onTap: () => onAnswer(i),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _PopBalloonGame extends StatelessWidget {
  const _PopBalloonGame({
    super.key,
    required this.round,
    required this.onAnswer,
    required this.selectedIndex,
    required this.answeredCorrectly,
  });

  final _GameRound round;
  final Future<void> Function(int) onAnswer;
  final int? selectedIndex;
  final bool answeredCorrectly;

  static const List<Color> _balloonColors = <Color>[
    Color(0xFFFFA69E),
    Color(0xFFA8E6CF),
    Color(0xFFCDB4F6),
    Color(0xFFFFE29A),
    Color(0xFFCDE8FF),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Column(
        children: [
          const _VoiceHintPill(text: 'Listen and pop the right balloon'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 18,
            runSpacing: 20,
            alignment: WrapAlignment.center,
            children: List<Widget>.generate(round.options.length, (i) {
              final option = round.options[i];
              final isCorrect = i == round.correctIndex;
              final wasSelected = selectedIndex == i;
              final isPopped = answeredCorrectly && isCorrect;
              final wasWrong =
                  selectedIndex != null &&
                  wasSelected &&
                  !isCorrect &&
                  !answeredCorrectly;
              return _Balloon(
                letter: option.upper,
                color: _balloonColors[i % _balloonColors.length],
                isCorrect: isCorrect,
                wasSelected: wasSelected,
                isPopped: isPopped,
                wasWrong: wasWrong,
                onTap: () => onAnswer(i),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Balloon extends StatefulWidget {
  const _Balloon({
    required this.letter,
    required this.color,
    required this.isCorrect,
    required this.wasSelected,
    required this.isPopped,
    required this.wasWrong,
    required this.onTap,
  });

  final String letter;
  final Color color;
  final bool isCorrect;
  final bool wasSelected;
  final bool isPopped;
  final bool wasWrong;
  final VoidCallback onTap;

  @override
  State<_Balloon> createState() => _BalloonState();
}

class _BalloonState extends State<_Balloon> with TickerProviderStateMixin {
  late final AnimationController _shakeCtrl;
  late final AnimationController _popCtrl;
  late final Animation<double> _shakeOffset;
  late final Animation<double> _popScale;
  late final Animation<double> _popOpacity;

  bool _popped = false;
  bool _lastWasWrong = false;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _popCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _shakeOffset = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem(tween: Tween<double>(begin: 0, end: -8), weight: 1),
      TweenSequenceItem(tween: Tween<double>(begin: -8, end: 8), weight: 2),
      TweenSequenceItem(tween: Tween<double>(begin: 8, end: -6), weight: 2),
      TweenSequenceItem(tween: Tween<double>(begin: -6, end: 4), weight: 1),
      TweenSequenceItem(tween: Tween<double>(begin: 4, end: 0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut));
    _popScale = Tween<double>(
      begin: 1.0,
      end: 1.6,
    ).animate(CurvedAnimation(parent: _popCtrl, curve: Curves.easeOutBack));
    _popOpacity = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _popCtrl, curve: Curves.easeIn));
    _lastWasWrong = widget.wasWrong;
  }

  @override
  void didUpdateWidget(covariant _Balloon oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only shake when `wasWrong` transitions from false → true, i.e. on a
    // brand-new wrong tap. Unrelated parent rebuilds leave `wasWrong`
    // unchanged, so this branch won't restart the shake.
    if (widget.wasWrong && !_lastWasWrong) {
      _shakeCtrl.forward(from: 0);
    }
    if (widget.isPopped && !_popped) {
      _popped = true;
      _popCtrl.forward(from: 0);
    }
    _lastWasWrong = widget.wasWrong;
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _popCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_popped) return;
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final balloon = _buildBalloon();
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_shakeCtrl, _popCtrl]),
      builder: (context, _) {
        final shakeX = _shakeCtrl.isAnimating ? _shakeOffset.value : 0.0;
        final scale = _popped ? _popScale.value : 1.0;
        final opacity = _popped ? _popOpacity.value : 1.0;
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(shakeX, 0),
            child: Transform.scale(scale: scale, child: balloon),
          ),
        );
      },
    );
  }

  Widget _buildBalloon() {
    return GestureDetector(
      onTap: _handleTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  widget.color,
                  Color.lerp(widget.color, Colors.white, 0.35)!,
                ],
              ),
              borderRadius: BorderRadius.circular(42),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Text(
              widget.letter,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1F2A44),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(width: 2, height: 22, color: const Color(0xFF64708A)),
        ],
      ),
    );
  }
}

class _FeedMonsterGame extends StatefulWidget {
  const _FeedMonsterGame({
    super.key,
    required this.round,
    required this.onAnswer,
    required this.selectedIndex,
    required this.answeredCorrectly,
  });

  final _GameRound round;
  final Future<void> Function(int) onAnswer;
  final int? selectedIndex;
  final bool answeredCorrectly;

  @override
  State<_FeedMonsterGame> createState() => _FeedMonsterGameState();
}

class _FeedMonsterGameState extends State<_FeedMonsterGame>
    with TickerProviderStateMixin {
  late final AnimationController _foodCtrl;
  late final Animation<double> _foodProgress;
  late final AnimationController _monsterCtrl;
  late final Animation<double> _monsterScale;

  bool _eatingAnimationPlayed = false;
  int? _eatingIndex;

  @override
  void initState() {
    super.initState();
    _foodCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _foodProgress = CurvedAnimation(
      parent: _foodCtrl,
      curve: Curves.easeInCubic,
    );
    _monsterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _monsterScale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.18), weight: 1),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.18, end: 0.95),
        weight: 1,
      ),
      TweenSequenceItem(tween: Tween<double>(begin: 0.95, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _monsterCtrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(covariant _FeedMonsterGame oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybePlayEating();
  }

  void _maybePlayEating() {
    if (widget.answeredCorrectly && !_eatingAnimationPlayed) {
      _eatingAnimationPlayed = true;
      _eatingIndex = widget.round.correctIndex;
      _foodCtrl.forward(from: 0).then((_) {
        if (!mounted) return;
        _monsterCtrl.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _foodCtrl.dispose();
    _monsterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _maybePlayEating();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCDE8FF)),
      ),
      child: Column(
        children: [
          const _VoiceHintPill(text: 'Listen and feed the right item'),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _monsterScale,
            builder: (context, child) {
              return Transform.scale(scale: _monsterScale.value, child: child);
            },
            child: Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFCDB4F6),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFCDB4F6).withValues(alpha: 0.5),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Text('👾', style: TextStyle(fontSize: 64)),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            alignment: WrapAlignment.center,
            children: List<Widget>.generate(widget.round.options.length, (i) {
              final option = widget.round.options[i];
              final isEating = _eatingIndex == i && _foodCtrl.isAnimating;
              final hidden = _eatingIndex == i && _eatingAnimationPlayed;
              return AnimatedBuilder(
                animation: _foodProgress,
                builder: (context, child) {
                  if (!isEating) {
                    return Opacity(opacity: hidden ? 0.0 : 1.0, child: child);
                  }
                  final p = _foodProgress.value;
                  return Transform.translate(
                    offset: Offset(0, -80 * p),
                    child: Transform.scale(
                      scale: 1.0 - 0.7 * p,
                      child: Opacity(opacity: 1.0 - p, child: child),
                    ),
                  );
                },
                child: _BigTapCard(
                  width: 96,
                  height: 110,
                  color: const Color(0xFFFFF7E6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(option.emoji, style: const TextStyle(fontSize: 40)),
                      const SizedBox(height: 4),
                      Text(
                        option.word,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F2A44),
                        ),
                      ),
                    ],
                  ),
                  onTap: () => widget.onAnswer(i),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// Shared small widgets
// =====================================================================

class _AudioUnavailableCard extends StatelessWidget {
  const _AudioUnavailableCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFA69E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.volume_off_rounded, color: Color(0xFF64708A)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sound is not available right now.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F2A44),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'The games need sound so your child can hear the instructions. '
            'Please check the device volume and try again.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: Color(0xFF64708A),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry Audio'),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceHintPill extends StatelessWidget {
  const _VoiceHintPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF6FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.volume_up_rounded,
            size: 16,
            color: Color(0xFF3A7BD5),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF3A7BD5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BigTapCard extends StatelessWidget {
  const _BigTapCard({
    required this.width,
    required this.height,
    required this.color,
    required this.child,
    required this.onTap,
  });

  final double width;
  final double height;
  final Color color;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: width,
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFCDE8FF), width: 1.5),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconOnRight = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool iconOnRight;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!iconOnRight) Icon(icon, size: 20),
        if (!iconOnRight) const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        if (iconOnRight) const SizedBox(width: 4),
        if (iconOnRight) Icon(icon, size: 20),
      ],
    );

    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: enabled
            ? const Color(0xFF3A7BD5)
            : const Color(0xFF64708A),
        side: BorderSide(
          color: enabled ? const Color(0xFF3A7BD5) : const Color(0xFFCDE8FF),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      child: content,
    );
  }
}

class _SpeakerButton extends StatelessWidget {
  const _SpeakerButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Hear the letter and word',
      child: Material(
        color: const Color(0xFF3A7BD5),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox(
            width: 48,
            height: 48,
            child: Icon(Icons.volume_up_rounded, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: Color(0xFF64708A)),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F2A44),
            ),
          ),
        ],
      ),
    );
  }
}
