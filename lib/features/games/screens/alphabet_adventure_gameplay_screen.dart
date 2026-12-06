// lib/features/games/screens/alphabet_adventure_gameplay_screen.dart

import 'package:flutter/material.dart';

import '../../learning/models/child_profile.dart';
import '../../learning/progress/repositories/learning_progress_repository.dart';
import '../data/alphabet_questions_data.dart';
import '../data/game_levels_data.dart';
import '../engine/game_session_controller.dart';
// import '../models/game_level.dart';
import '../models/game_question.dart';
import '../models/game_result.dart';
import '../services/game_progress_service.dart';
import '../widgets/game_answer_option_card.dart';
import '../widgets/game_background.dart';
import '../widgets/game_mascot.dart';

/// Feedback language selected by the child on this screen.
///
/// Local, in-memory, per-session state. Not persisted anywhere.
///
/// The Urdu variant intentionally uses **Roman Urdu** (Urdu written with
/// Latin letters), which is read left-to-right. All child-facing strings in
/// this file are therefore rendered LTR regardless of the selected language.
/// Question prompt data (`promptUr`, `labelUr`) is sourced verbatim from the
/// existing `alphabet_questions_data.dart`, which uses proper Urdu script;
/// those strings are rendered with RTL direction because they are Urdu
/// script, not Roman Urdu. The two conventions are intentionally not mixed
/// within a single string.
enum GameplayLanguage { urdu, english }

/// Milestone 1 — Enchanted Orchard gameplay screen.
///
/// Responsibilities (UI-only):
/// - Own exactly one [GameSessionController] and one [GameProgressService].
/// - Start a single Level 1 session with the configured
///   [AlphabetQuestionsData] questions.
/// - Present the current question's available answer options as large,
///   colorful cards.
/// - Submit the child's chosen option ID to the session controller and
///   react to [SubmitAnswerOutcome] returned by the controller.
/// - Advance the session only after the child has seen the celebration,
///   checking [NavigationOutcome.advanced] before showing the next question.
/// - On the final finalized question, call `completeSession()`, extract the
///   [GameResult] from the returned [CompleteSessionOutcome], and persist it
///   exactly once via [GameProgressService.saveGameResult].
///
/// This screen does NOT:
/// - Implement any answer validation, scoring, mastery, or unlock logic.
/// - Read or write Firestore directly.
/// - Save progress per question.
/// - Depend on assets that are not already present.
class AlphabetAdventureGameplayScreen extends StatefulWidget {
  const AlphabetAdventureGameplayScreen({
    super.key,
    required this.child,
    required this.learningProgressRepository,
  });

  /// The currently selected child. `displayName` is used for personalization
  /// (with a neutral fallback when empty), and `id` is used for the session.
  final ChildProfile child;

  /// The shared, existing repository instance supplied by the caller.
  /// Used only to construct [GameProgressService]; this screen never reads
  /// from it directly.
  final LearningProgressRepository learningProgressRepository;

  @override
  State<AlphabetAdventureGameplayScreen> createState() =>
      _AlphabetAdventureGameplayScreenState();
}

/// The high-level UI state of the screen.
enum _ScreenPhase { loading, ready, completed, saveFailed, error }

class _AlphabetAdventureGameplayScreenState
    extends State<AlphabetAdventureGameplayScreen> {
  // ---------------------------------------------------------------------------
  // Constants
  // ---------------------------------------------------------------------------
  static const double _horizontalPadding = 20.0;
  static const double _cardRadius = 24.0;
  static const double _cardSpacing = 14.0;

  static const Color _heroStart = Color(0xFFFF9A3D); // warm orange
  static const Color _heroEnd = Color(0xFFFFC93C); // golden yellow
  static const Color _textPrimary = Color(0xFF3B2F1A);
  static const Color _textSecondary = Color(0xFF6B5B45);
  static const Color _correctGlow = Color(0xFF7BC043);
  static const Color _softIncorrect = Color(0xFFF4C57A);

  // ---------------------------------------------------------------------------
  // Dependencies (created once in initState)
  // ---------------------------------------------------------------------------
  late final GameSessionController _session;
  late final GameProgressService _progressService;

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------
  _ScreenPhase _phase = _ScreenPhase.loading;
  String? _errorMessage;

  GameplayLanguage _language = GameplayLanguage.urdu;

  /// Transient per-question feedback state. Never persisted.
  String? _lastSelectedOptionId;
  bool _isCorrectFeedbackShowing = false;
  bool _isIncorrectFeedbackShowing = false;
  bool _isSubmitting = false;

  /// Guards against duplicate completion calls and duplicate save attempts.
  /// Set BEFORE the asynchronous save so re-entrant calls cannot slip in.
  bool _hasCompletedSession = false;
  bool _hasAttemptedSave = false;

  /// Personalization: resolved once from `ChildProfile.displayName`.
  late final String _childName;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();
    _childName = _resolveDisplayName(widget.child.displayName);

    _progressService = GameProgressService(
      repository: widget.learningProgressRepository,
    );
    _session = GameSessionController();

    _bootstrap();
  }

  @override
  void dispose() {
    // Only dispose resources this screen actually owns.
    // - GameSessionController exposes no dispose() in its API.
    // - GameProgressService has no lifecycle to dispose.
    // - Animations are managed by Flutter implicitly.
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Bootstrap
  // ---------------------------------------------------------------------------
  Future<void> _bootstrap() async {
    try {
      final level = GameLevelsData.levelById(AlphabetQuestionsData.levelId);
      if (level == null) {
        _setError(
          _t(
            'Level 1 was not found in the configured levels.',
            'Level 1 levels ki list mein nahi mila.',
          ),
        );
        return;
      }

      final questions = AlphabetQuestionsData.level01Questions;
      if (questions.isEmpty) {
        _setError(
          _t(
            'Level 1 has no questions configured.',
            'Level 1 mein koi sawal nahi hai.',
          ),
        );
        return;
      }

      // NOTE: The exact success field on `SessionStartOutcome` was not
      // specified. Rather than invent a field name, we verify success using
      // the controller's own public state: `_session.isActive` must be true
      // after startSession. This getter is part of the controller's public
      // surface (already relied on elsewhere in this screen) and is not
      // invented here.
      _session.startSession(
        sessionId: _makeSessionId(),
        childId: widget.child.id,
        levelId: level.id,
        level: level,
        questions: questions,
      );

      if (!_session.isActive) {
        _setError(
          _t(
            'We could not start the adventure. Please try again.',
            'Safar shuru nahi ho saka. Dobara koshish karein.',
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _phase = _ScreenPhase.ready;
        _errorMessage = null;
      });
    } catch (_) {
      _setError(
        _t(
          'We could not start the orchard adventure. Please try again.',
          'Bagh ka safar shuru nahi ho saka. Dobara koshish karein.',
        ),
      );
    }
  }

  void _setError(String message) {
    if (!mounted) return;
    setState(() {
      _phase = _ScreenPhase.error;
      _errorMessage = message;
    });
  }

  String _makeSessionId() {
    final childPart = widget.child.id.trim().isEmpty
        ? 'child'
        : widget.child.id;
    return 'l1_${childPart}_${DateTime.now().millisecondsSinceEpoch}';
  }

  // ---------------------------------------------------------------------------
  // Interaction
  // ---------------------------------------------------------------------------
  Future<void> _onOptionTapped(GameAnswerOption option) async {
    if (_isSubmitting || _isCorrectFeedbackShowing) return;
    if (_phase != _ScreenPhase.ready) return;
    if (!_session.isActive) return;

    setState(() {
      _isSubmitting = true;
      _lastSelectedOptionId = option.id;
    });

    try {
      // Confirmed signature:
      //   SubmitAnswerOutcome submitAnswer(String selectedOptionId)
      final SubmitAnswerOutcome outcome = _session.submitAnswer(option.id);

      if (!mounted) return;

      if (!outcome.accepted) {
        // A rejected submission is NOT a wrong answer. The controller did
        // not record an attempt (or could not accept the option). We do not
        // show the "try again" gentle banner because that would imply the
        // child answered and got it wrong. Instead, we clear the selection
        // marker and re-enable the cards only if the session is still
        // active. If the session is no longer active, we show a safe error
        // so the parent can leave.
        await _handleRejected();
        return;
      }

      if (outcome.isCorrect) {
        await _handleCorrectOutcome();
      } else {
        await _handleIncorrectOutcome();
      }
    } catch (_) {
      // Submission threw. Keep the screen in a safe state and show a
      // bilingual error card; no silent retry.
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _lastSelectedOptionId = null;
      });
      _setError(
        _t(
          'Something went wrong. Please try again.',
          'Kuch masla ho gaya. Dobara koshish karein.',
        ),
      );
    }
  }

  /// Rejected submission path.
  ///
  /// The controller refused to accept the answer. This is not a wrong answer;
  /// we do not show the gentle-retry banner. We clear the selected marker and
  /// re-enable interaction only if the controller still reports the session
  /// active. Otherwise, we surface a safe error so the parent can leave.
  Future<void> _handleRejected() async {
    if (!mounted) return;

    if (!_session.isActive) {
      setState(() {
        _isSubmitting = false;
        _lastSelectedOptionId = null;
      });
      _setError(
        _t(
          'The game is no longer active. Please start again.',
          'Khel ab active nahi hai. Dobara shuru karein.',
        ),
      );
      return;
    }

    // Session is still active. Clear the transient selection so the child
    // can pick again. No error message, no gentle-retry banner — the child
    // simply gets another clean attempt.
    setState(() {
      _isSubmitting = false;
      _lastSelectedOptionId = null;
    });
  }

  /// Incorrect accepted answer path.
  ///
  /// The controller recorded this as a wrong attempt. Same question stays
  /// active; the child retries after a short gentle delay. Interaction
  /// remains locked through the delay so a rapid tap cannot slip through.
  Future<void> _handleIncorrectOutcome() async {
    if (!mounted) return;

    // Surface a distinct incorrect-feedback window so the mascot can react
    // with the encouraging expression. This does not change any behavior —
    // interaction remains locked for the same duration as before.
    setState(() {
      _isIncorrectFeedbackShowing = true;
    });

    // Keep the gentle banner visible, then clear it and unlock interaction
    // together.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    setState(() {
      _isIncorrectFeedbackShowing = false;
      _lastSelectedOptionId = null;
      _isSubmitting = false;
    });
  }

  Future<void> _handleCorrectOutcome() async {
    if (!mounted) return;

    // Clear the "selected" marker BEFORE showing celebration so the
    // gentle-incorrect banner never flashes for a correct answer.
    setState(() {
      _isCorrectFeedbackShowing = true;
      _isSubmitting = false;
      _lastSelectedOptionId = null;
    });

    // Let the celebration animation show for a short, friendly moment.
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    setState(() {
      _isCorrectFeedbackShowing = false;
    });

    // Only advance if there is a next question. On the final question, the
    // session is complete; calling advanceToNextQuestion() would be wrong.
    if (!_session.hasNextQuestion) {
      await _finalizeAndSave();
      return;
    }

    // Confirmed field: NavigationOutcome.advanced
    try {
      final NavigationOutcome navOutcome = _session.advanceToNextQuestion();
      if (!mounted) return;

      if (!navOutcome.advanced) {
        _setError(
          _t(
            'We could not continue to the next letter. Please try again.',
            'Agli letter par nahi ja saka. Dobara koshish karein.',
          ),
        );
        return;
      }

      setState(() {});
    } catch (_) {
      if (!mounted) return;
      _setError(
        _t(
          'We could not continue to the next letter. Please try again.',
          'Agli letter par nahi ja saka. Dobara koshish karein.',
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Finalization
  // ---------------------------------------------------------------------------
  Future<void> _finalizeAndSave() async {
    if (_hasCompletedSession) return;
    _hasCompletedSession = true;

    CompleteSessionOutcome completion;
    try {
      // Confirmed signature:
      //   CompleteSessionOutcome completeSession()
      completion = _session.completeSession();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _phase = _ScreenPhase.error;
        _errorMessage = _t(
          'We could not finish the adventure. Please try again.',
          'Safar mukammal nahi ho saka. Dobara koshish karein.',
        );
      });
      return;
    }

    if (!completion.success || completion.result == null) {
      if (!mounted) return;
      setState(() {
        _phase = _ScreenPhase.error;
        _errorMessage = _t(
          'We could not finish the adventure. Please try again.',
          'Safar mukammal nahi ho saka. Dobara koshish karein.',
        );
      });
      return;
    }

    final GameResult result = completion.result!;

    // Guard: never save twice for the same result.
    if (_hasAttemptedSave) return;
    _hasAttemptedSave = true;

    // Confirmed signature:
    //   Future<SaveGameResultOutcome> saveGameResult(GameResult result)
    // On failure it may throw GameProgressException or FirebaseException.
    // This service is NOT idempotent — we must not retry automatically.
    try {
      final SaveGameResultOutcome saveOutcome = await _progressService
          .saveGameResult(result);

      if (!mounted) return;

      if (!saveOutcome.isSaved) {
        setState(() {
          _phase = _ScreenPhase.saveFailed;
          _errorMessage = null;
        });
        return;
      }

      setState(() {
        _phase = _ScreenPhase.completed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _phase = _ScreenPhase.saveFailed;
        _errorMessage = null;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Language
  // ---------------------------------------------------------------------------
  void _setLanguage(GameplayLanguage language) {
    if (_language == language) return;
    setState(() => _language = language);
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  static String _resolveDisplayName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'friend';
    return trimmed;
  }

  String _t(String en, String ur) =>
      _language == GameplayLanguage.urdu ? ur : en;

  String _greeting() => _t('Hi, $_childName!', 'Salam, $_childName!');

  String _praiseCorrect() =>
      _t('Wow $_childName! Great job!', 'Wao $_childName! Kia baat hai!');

  String _gentleRetry() => _t(
    'That is okay, $_childName. Try again!',
    'Koi baat nahi $_childName. Dobara koshish karo!',
  );

  /// Short, friendly idle line for the mascot's speech bubble during normal
  /// gameplay. Kept bilingual so it matches the selected language.
  String _mascotIdleMessage() => _t(
    "Let's find the matching letter!",
    'Aao milta-julta harf dhoondte hain!',
  );

  String _promptText(GameQuestion q) =>
      _language == GameplayLanguage.urdu ? q.promptUr : q.promptEn;

  /// Primary label follows the selected language.
  String _primaryLabel(GameAnswerOption option) =>
      _language == GameplayLanguage.urdu ? option.labelUr : option.labelEn;

  /// Secondary label shows the other language, when available.
  String _secondaryLabel(GameAnswerOption option) {
    if (_language == GameplayLanguage.urdu) {
      return option.labelEn;
    }
    return option.labelUr;
  }

  /// Resolves the mascot expression for the current feedback phase:
  /// - happy       → correct answer feedback is showing
  /// - encouraging → incorrect answer feedback is showing
  /// - idle        → normal gameplay
  MascotExpression _mascotExpression() {
    if (_isCorrectFeedbackShowing) return MascotExpression.happy;
    if (_isIncorrectFeedbackShowing) return MascotExpression.encouraging;
    return MascotExpression.idle;
  }

  /// Resolves the mascot speech bubble text to match the current phase and
  /// language.
  String _mascotMessage() {
    if (_isCorrectFeedbackShowing) return _praiseCorrect();
    if (_isIncorrectFeedbackShowing) return _gentleRetry();
    return _mascotIdleMessage();
  }

  /// Direction for hand-written bilingual UI strings.
  ///
  /// All literal strings in this file (loading, error, save-failed, banners,
  /// buttons, greeting) are Roman Urdu in Urdu mode and English in English
  /// mode — both are Latin script — so they render LTR in both languages.
  TextDirection get _uiTextDirection => TextDirection.ltr;

  /// Direction for option labels.
  ///
  /// In Urdu mode the primary label is `labelUr` (Urdu script) → RTL;
  /// the secondary is `labelEn` → LTR. In English mode the primary is
  /// `labelEn` → LTR; the secondary is `labelUr` → RTL.
  TextDirection get _primaryTextDirection => _language == GameplayLanguage.urdu
      ? TextDirection.rtl
      : TextDirection.ltr;

  TextDirection get _secondaryTextDirection =>
      _language == GameplayLanguage.urdu
      ? TextDirection.ltr
      : TextDirection.rtl;

  /// Direction for question prompts.
  ///
  /// `promptUr` is proper Urdu script → RTL; `promptEn` → LTR.
  TextDirection get _promptDirection => _language == GameplayLanguage.urdu
      ? TextDirection.rtl
      : TextDirection.ltr;

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Transparent so GameBackground can paint behind everything.
      backgroundColor: Colors.transparent,
      body: GameBackground(
        child: SafeArea(
          child: switch (_phase) {
            _ScreenPhase.loading => _buildLoading(context),
            _ScreenPhase.error => _buildError(context),
            _ScreenPhase.saveFailed => _buildSaveFailed(context),
            _ScreenPhase.completed => _buildCompleted(context),
            _ScreenPhase.ready => _buildReady(context),
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Ready
  // ---------------------------------------------------------------------------
  Widget _buildReady(BuildContext context) {
    final GameQuestion? question = _session.currentQuestion;
    if (question == null) {
      return _buildLoading(context);
    }

    final int number = _session.currentQuestionNumber;
    final int total = _session.totalQuestions;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            _horizontalPadding,
            20.0,
            _horizontalPadding,
            0,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate.fixed(<Widget>[
              _OrchardHeader(
                greeting: _greeting(),
                language: _language,
                onLanguageChanged: _setLanguage,
                questionNumber: number,
                totalQuestions: total,
                promptText: _promptText(question),
                promptDirection: _promptDirection,
                uiDirection: _uiTextDirection,
                heroStart: _heroStart,
                heroEnd: _heroEnd,
              ),
              const SizedBox(height: 14),
              // Mascot sits between the header and the feedback banner. It
              // is a plain child of the sliver list, so it takes part in the
              // normal scroll flow and cannot block taps on the answer grid.
              _MascotRow(
                expression: _mascotExpression(),
                message: _mascotMessage(),
                direction: _uiTextDirection,
              ),
              const SizedBox(height: 14),
              if (_isCorrectFeedbackShowing)
                _CelebrationBanner(
                  message: _praiseCorrect(),
                  color: _correctGlow,
                  direction: _uiTextDirection,
                )
              else if (_isIncorrectFeedbackShowing)
                _GentleBanner(
                  message: _gentleRetry(),
                  color: _softIncorrect,
                  direction: _uiTextDirection,
                ),
              const SizedBox(height: 14),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: _cardSpacing,
              mainAxisSpacing: _cardSpacing,
              childAspectRatio: 0.92,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final option = question.options[index];
              final isSelected = option.id == _lastSelectedOptionId;
              final isCorrect = option.id == question.correctOptionId;
              return GameAnswerOptionCard(
                option: option,
                primaryLabel: _primaryLabel(option),
                secondaryLabel: _secondaryLabel(option),
                primaryTextDirection: _primaryTextDirection,
                secondaryTextDirection: _secondaryTextDirection,
                isSelected: isSelected,
                isCorrect: _isCorrectFeedbackShowing && isCorrect,
                isEnabled: !(_isSubmitting || _isCorrectFeedbackShowing),
                onTap: () => _onOptionTapped(option),
              );
            }, childCount: question.options.length),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------
  Widget _buildLoading(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(strokeWidth: 3.5),
          ),
          const SizedBox(height: 16),
          Text(
            _t('Getting the orchard ready…', 'Bagh tayyar ho raha hai…'),
            textDirection: _uiTextDirection,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: _textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Error
  // ---------------------------------------------------------------------------
  Widget _buildError(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(_horizontalPadding),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(_cardRadius),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.local_florist_rounded,
                size: 44,
                color: _heroStart,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage ??
                    _t('Something went wrong.', 'Kuch masla ho gaya.'),
                textAlign: TextAlign.center,
                textDirection: _uiTextDirection,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: _textPrimary),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: FilledButton.styleFrom(
                  backgroundColor: _heroStart,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _t('Go back', 'Wapas jaayein'),
                  textDirection: _uiTextDirection,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Save-failed
  // ---------------------------------------------------------------------------
  Widget _buildSaveFailed(BuildContext context) {
    // Parent-facing message. We do NOT auto-retry saveGameResult because it
    // is not idempotent. We do not pretend the save succeeded. There is no
    // retry action because the service cannot be safely retried; we ask an
    // adult to help.
    return Padding(
      padding: const EdgeInsets.all(_horizontalPadding),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(_cardRadius),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: _softIncorrect,
              ),
              const SizedBox(height: 12),
              Text(
                _t(
                  'Your adventure is complete, but your progress could not be saved. Please ask an adult for help.',
                  'Tumhara safar mukammal ho gaya, lekin progress save nahi ho saki. Kisi baray se madad lo.',
                ),
                textAlign: TextAlign.center,
                textDirection: _uiTextDirection,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: _textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: FilledButton.styleFrom(
                  backgroundColor: _heroStart,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _t('Go back', 'Wapas jaayein'),
                  textDirection: _uiTextDirection,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Completed
  // ---------------------------------------------------------------------------
  Widget _buildCompleted(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(_horizontalPadding),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.star_rounded, size: 72, color: Color(0xFFFFC93C)),
            const SizedBox(height: 12),
            Text(
              _t('Beautiful work, $_childName!', 'Shabash $_childName!'),
              textAlign: TextAlign.center,
              textDirection: _uiTextDirection,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: _textPrimary, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              _t(
                'You explored the whole orchard today.',
                'Aaj tumne poora bagh dekha.',
              ),
              textAlign: TextAlign.center,
              textDirection: _uiTextDirection,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: _textSecondary),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: FilledButton.styleFrom(
                backgroundColor: _heroStart,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: Text(
                _t('Back to levels', 'Levels par wapas'),
                textDirection: _uiTextDirection,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Private widgets
// =============================================================================

/// A responsive row that places the animated [GameMascot] near the question
/// header. The mascot is constrained to a small size on narrow screens and
/// allowed to grow on wider screens, so it stays visually balanced without
/// ever overflowing or blocking the answer grid.
class _MascotRow extends StatelessWidget {
  const _MascotRow({
    required this.expression,
    required this.message,
    required this.direction,
  });

  final MascotExpression expression;
  final String message;
  final TextDirection direction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // On very narrow screens the mascot is smaller so the speech bubble
        // has room; on wider screens it can grow up to a comfortable size.
        final double mascotSize = constraints.maxWidth < 360
            ? 84.0
            : constraints.maxWidth < 480
            ? 100.0
            : 120.0;

        return Directionality(
          textDirection: direction,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: GameMascot(
              expression: expression,
              message: message,
              size: mascotSize,
              showSpeechBubble: true,
            ),
          ),
        );
      },
    );
  }
}

class _OrchardHeader extends StatelessWidget {
  const _OrchardHeader({
    required this.greeting,
    required this.language,
    required this.onLanguageChanged,
    required this.questionNumber,
    required this.totalQuestions,
    required this.promptText,
    required this.promptDirection,
    required this.uiDirection,
    required this.heroStart,
    required this.heroEnd,
  });

  final String greeting;
  final GameplayLanguage language;
  final ValueChanged<GameplayLanguage> onLanguageChanged;
  final int questionNumber;
  final int totalQuestions;
  final String promptText;
  final TextDirection promptDirection;
  final TextDirection uiDirection;
  final Color heroStart;
  final Color heroEnd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[heroStart, heroEnd],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: heroStart.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.28),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.park_rounded,
                  color: Colors.white,
                  size: 28,
                  semanticLabel: 'Enchanted Orchard',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: uiDirection,
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$questionNumber / $totalQuestions',
                      style: textTheme.labelLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _LanguagePill(language: language, onChanged: onLanguageChanged),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              promptText,
              textDirection: promptDirection,
              style: textTheme.titleMedium?.copyWith(
                color: _AlphabetAdventureGameplayScreenState._textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguagePill extends StatelessWidget {
  const _LanguagePill({required this.language, required this.onChanged});

  final GameplayLanguage language;
  final ValueChanged<GameplayLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _LangChip(
            label: 'اردو',
            selected: language == GameplayLanguage.urdu,
            onTap: () => onChanged(GameplayLanguage.urdu),
          ),
          const SizedBox(width: 4),
          _LangChip(
            label: 'EN',
            selected: language == GameplayLanguage.english,
            onTap: () => onChanged(GameplayLanguage.english),
          ),
        ],
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  const _LangChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? _AlphabetAdventureGameplayScreenState._heroStart
                : Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _CelebrationBanner extends StatelessWidget {
  const _CelebrationBanner({
    required this.message,
    required this.color,
    required this.direction,
  });

  final String message;
  final Color color;
  final TextDirection direction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.celebration_rounded, color: Colors.white, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              textDirection: direction,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GentleBanner extends StatelessWidget {
  const _GentleBanner({
    required this.message,
    required this.color,
    required this.direction,
  });

  final String message;
  final Color color;
  final TextDirection direction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              textDirection: direction,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
