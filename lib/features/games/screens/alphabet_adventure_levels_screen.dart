import 'package:flutter/material.dart';

import '../../learning/models/child_profile.dart';
import '../../learning/progress/repositories/learning_progress_repository.dart';
import '../data/game_levels_data.dart';
import '../engine/mastery_manager.dart';
import '../models/game_level.dart';
import '../services/game_progress_service.dart';
import '../services/level_unlock_service.dart';
import 'alphabet_adventure_gameplay_screen.dart';

/// Level selection screen for the Alphabet Adventure game.
///
/// Responsibilities:
/// - Loads unlocked levels using [LevelUnlockService].
/// - Displays all configured levels from [GameLevelsData].
/// - Navigates to the existing [AlphabetAdventureGameplayScreen] when the
///   unlocked Level 1 card is tapped.
/// - For other unlocked levels that have no gameplay implementation yet,
///   shows a friendly "coming soon" message.
/// - Never mutates progress or unlock state directly.
///
/// The only externally owned dependencies are:
/// - the selected [ChildProfile]
/// - the existing [LearningProgressRepository]
/// - an optional Classic Practice callback
/// - an optional [MasteryManager]
class AlphabetAdventureLevelsScreen extends StatefulWidget {
  const AlphabetAdventureLevelsScreen({
    super.key,
    required this.child,
    this.onClassicPractice,
    required this.learningProgressRepository,
    this.masteryManager,
  });

  /// The currently selected child. All unlock lookups use [ChildProfile.id].
  final ChildProfile child;

  /// Optional callback to launch the existing classic alphabet practice flow.
  /// If null, the "Classic Alphabet Practice" button is not shown.
  final VoidCallback? onClassicPractice;

  /// Existing project repository used to construct [GameProgressService]
  /// and to open gameplay.
  final LearningProgressRepository learningProgressRepository;

  /// Optional existing [MasteryManager]. If null, [LevelUnlockService]
  /// falls back to its own default (as defined by its constructor).
  final MasteryManager? masteryManager;

  @override
  State<AlphabetAdventureLevelsScreen> createState() =>
      _AlphabetAdventureLevelsScreenState();
}

class _AlphabetAdventureLevelsScreenState
    extends State<AlphabetAdventureLevelsScreen> {
  // ---------------------------------------------------------------------------
  // Level ID for the currently implemented gameplay.
  //
  // Only Level 1 (`level_01`) has a working gameplay screen. Other levels
  // are configured but not implemented yet. The value here matches
  // `AlphabetQuestionsData.levelId`.
  // ---------------------------------------------------------------------------
  static const String _implementedGameplayLevelId = 'level_01';

  // ---------------------------------------------------------------------------
  // Constants
  // ---------------------------------------------------------------------------
  static const double _horizontalPadding = 20.0;
  static const double _verticalPadding = 24.0;
  static const double _cardRadius = 22.0;
  static const double _heroRadius = 28.0;
  static const double _cardSpacing = 14.0;
  static const double _minTouchTarget = 48.0;

  static const Color _backgroundTop = Color(0xFFF4F1FB);
  static const Color _backgroundBottom = Color(0xFFEAF2FF);
  static const Color _heroStart = Color(0xFF5B7CFA);
  static const Color _heroEnd = Color(0xFF8A5CF6);
  static const Color _accentGold = Color(0xFFFFC94D);
  static const Color _lockedCardBg = Color(0xFFF1F1F6);
  static const Color _lockedBorder = Color(0xFFDADAE6);
  static const Color _unlockedCardBg = Colors.white;
  static const Color _textPrimary = Color(0xFF2B2D42);
  static const Color _textSecondary = Color(0xFF6B6F8A);

  // ---------------------------------------------------------------------------
  // Dependencies (rebuilt when widget dependencies change)
  // ---------------------------------------------------------------------------
  late GameProgressService _gameProgressService;
  late LevelUnlockService _levelUnlockService;

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------
  bool _isLoading = true;
  String? _errorMessage;
  Set<String> _unlockedLevelIds = <String>{};

  /// Guards against a double navigation push if the child taps very quickly.
  bool _isNavigating = false;

  /// Monotonic token used to invalidate stale in-flight requests.
  /// Every reload increments it; a completed request may only apply its
  /// result to state if its captured token still matches [_requestToken].
  int _requestToken = 0;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();
    _buildServices();
    _loadUnlockedLevels();
  }

  @override
  void didUpdateWidget(covariant AlphabetAdventureLevelsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final childChanged = oldWidget.child.id != widget.child.id;
    final repoChanged = !identical(
      oldWidget.learningProgressRepository,
      widget.learningProgressRepository,
    );
    final masteryChanged = !identical(
      oldWidget.masteryManager,
      widget.masteryManager,
    );

    if (childChanged || repoChanged || masteryChanged) {
      _buildServices();
      _loadUnlockedLevels();
    }
  }

  void _buildServices() {
    _gameProgressService = GameProgressService(
      repository: widget.learningProgressRepository,
    );
    _levelUnlockService = LevelUnlockService(
      progressService: _gameProgressService,
      masteryManager: widget.masteryManager,
    );
  }

  // ---------------------------------------------------------------------------
  // Data loading
  // ---------------------------------------------------------------------------
  Future<void> _loadUnlockedLevels() async {
    // Always bump the token so any prior in-flight request becomes stale.
    final int token = ++_requestToken;

    final childId = widget.child.id;
    if (childId.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
        'We could not find this child profile. Please select a child and try again.';
        _unlockedLevelIds = <String>{};
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final unlocked = await _levelUnlockService.getUnlockedLevelIds(childId);
      if (!mounted || token != _requestToken) return;
      setState(() {
        _unlockedLevelIds = unlocked.toSet();
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
        'We could not load your progress right now. Please check your connection and try again.';
        // Clear potentially stale unlocked-level data so the error state
        // cannot be paired with old "unlocked" cards.
        _unlockedLevelIds = <String>{};
      });
    }
  }

  Future<void> _onRetryPressed() async {
    await _loadUnlockedLevels();
  }

  // ---------------------------------------------------------------------------
  // Interactions
  // ---------------------------------------------------------------------------
  void _onLevelTap(GameLevel level, bool isUnlocked) {
    if (!isUnlocked) {
      _showSnack(
        'Finish the previous level and reach at least 80% mastery to unlock this one!',
      );
      return;
    }

    // Only Level 1 has an implemented gameplay screen.
    if (level.id != _implementedGameplayLevelId) {
      _showSnack('More adventures coming soon!');
      return;
    }

    _openGameplay();
  }

  Future<void> _openGameplay() async {
    if (_isNavigating) return;
    if (!mounted) return;

    _isNavigating = true;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AlphabetAdventureGameplayScreen(
            child: widget.child,
            learningProgressRepository: widget.learningProgressRepository,
          ),
        ),
      );
    } finally {
      if (mounted) {
        // Returning from gameplay may have produced a new saved
        // GameResult that unlocks additional levels. Reload the unlock
        // state so the cards reflect the latest progress.
        await _loadUnlockedLevels();
        if (mounted) {
          setState(() {
            _isNavigating = false;
          });
        } else {
          _isNavigating = false;
        }
      } else {
        _isNavigating = false;
      }
    }
  }

  void _onClassicPracticePressed() {
    widget.onClassicPractice?.call();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final levels = GameLevelsData.allLevels;
    final totalLevels = levels.length;
    final unlockedCount =
        levels.where((l) => _unlockedLevelIds.contains(l.id)).length;
    final progress = totalLevels == 0
        ? 0.0
        : (unlockedCount / totalLevels).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: _backgroundTop,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[_backgroundTop, _backgroundBottom],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  _horizontalPadding,
                  _verticalPadding,
                  _horizontalPadding,
                  0,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate.fixed(<Widget>[
                    _HeroHeader(
                      childName: _safeDisplayName(widget.child.displayName),
                      unlockedCount: unlockedCount,
                      totalLevels: totalLevels,
                      progress: progress,
                      isLoading: _isLoading,
                    ),
                    const SizedBox(height: 22),
                    if (widget.onClassicPractice != null) ...<Widget>[
                      _ClassicPracticeButton(
                        onPressed: _onClassicPracticePressed,
                        radius: _cardRadius,
                      ),
                      const SizedBox(height: 18),
                    ],
                    const _SectionHeader(
                      title: 'Choose a Level',
                      subtitle:
                      'Master each level with at least 80% to unlock the next.',
                    ),
                    const SizedBox(height: 14),
                  ]),
                ),
              ),
              _buildLevelsSliver(),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLevelsSliver() {
    if (_isLoading) {
      return const SliverToBoxAdapter(child: _LoadingView());
    }

    if (_errorMessage != null) {
      return SliverToBoxAdapter(
        child: _ErrorView(
          message: _errorMessage!,
          onRetry: _onRetryPressed,
          radius: _cardRadius,
        ),
      );
    }

    final levels = GameLevelsData.allLevels;
    if (levels.isEmpty) {
      return const SliverToBoxAdapter(child: _EmptyView());
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      sliver: SliverList.separated(
        itemCount: levels.length,
        separatorBuilder: (context, index) =>
        const SizedBox(height: _cardSpacing),
        itemBuilder: (context, index) {
          final level = levels[index];
          final isUnlocked = _unlockedLevelIds.contains(level.id);
          return _LevelCard(
            level: level,
            isUnlocked: isUnlocked,
            onTap: () => _onLevelTap(level, isUnlocked),
            radius: _cardRadius,
            minTouchTarget: _minTouchTarget,
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  static String _safeDisplayName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'Explorer';
    return trimmed;
  }
}

// =============================================================================
// Private widgets (unchanged)
// =============================================================================

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.childName,
    required this.unlockedCount,
    required this.totalLevels,
    required this.progress,
    required this.isLoading,
  });

  final String childName;
  final int unlockedCount;
  final int totalLevels;
  final double progress;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          _AlphabetAdventureLevelsScreenState._heroRadius,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            _AlphabetAdventureLevelsScreenState._heroStart,
            _AlphabetAdventureLevelsScreenState._heroEnd,
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF5B7CFA).withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: _AlphabetAdventureLevelsScreenState._accentGold,
                  size: 28,
                  semanticLabel: 'Alphabet Adventure',
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Hi, $childName!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ready for an alphabet adventure?',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Alphabet Adventure',
            style: textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Unlock levels by mastering each one.',
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isLoading
                      ? 'Loading your progress…'
                      : '$unlockedCount of $totalLevels levels unlocked',
                  style: textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!isLoading)
                Text(
                  '${(progress * 100).round()}%',
                  style: textTheme.labelLarge?.copyWith(
                    color: _AlphabetAdventureLevelsScreenState._accentGold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: isLoading ? null : progress,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(
                _AlphabetAdventureLevelsScreenState._accentGold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: textTheme.titleLarge?.copyWith(
            color: _AlphabetAdventureLevelsScreenState._textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: _AlphabetAdventureLevelsScreenState._textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ClassicPracticeButton extends StatelessWidget {
  const _ClassicPracticeButton({required this.onPressed, required this.radius});

  final VoidCallback onPressed;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: _AlphabetAdventureLevelsScreenState._heroStart,
          elevation: 2,
          shadowColor: _AlphabetAdventureLevelsScreenState._heroStart
              .withValues(alpha: 0.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        icon: const Icon(Icons.school_rounded),
        label: const Text(
          'Classic Alphabet Practice',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.isUnlocked,
    required this.onTap,
    required this.radius,
    required this.minTouchTarget,
  });

  final GameLevel level;
  final bool isUnlocked;
  final VoidCallback onTap;
  final double radius;
  final double minTouchTarget;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final description = _descriptionFor(level);
    final difficultyLabel = _difficultyLabel(level.difficulty);

    final semanticLabel = isUnlocked
        ? 'Level ${level.levelNumber}, ${level.titleEn}, unlocked. '
        '${level.totalQuestions} challenges, difficulty $difficultyLabel.'
        : 'Level ${level.levelNumber}, ${level.titleEn}, locked. '
        'Master the previous level with at least 80% to unlock.';

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: minTouchTarget * 2),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isUnlocked
                  ? _AlphabetAdventureLevelsScreenState._unlockedCardBg
                  : _AlphabetAdventureLevelsScreenState._lockedCardBg,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: isUnlocked
                    ? Colors.transparent
                    : _AlphabetAdventureLevelsScreenState._lockedBorder,
              ),
              boxShadow: isUnlocked
                  ? <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _LevelBadge(
                  levelNumber: level.levelNumber,
                  isUnlocked: isUnlocked,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              level.titleEn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: isUnlocked
                                    ? _AlphabetAdventureLevelsScreenState
                                    ._textPrimary
                                    : _AlphabetAdventureLevelsScreenState
                                    ._textSecondary,
                              ),
                            ),
                          ),
                          if (level.isFinalAssessment) ...<Widget>[
                            const SizedBox(width: 8),
                            const _Pill(
                              label: 'Final',
                              color: _AlphabetAdventureLevelsScreenState
                                  ._accentGold,
                            ),
                          ],
                        ],
                      ),
                      if (description.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: _AlphabetAdventureLevelsScreenState
                                ._textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          _MetaChip(
                            icon: Icons.quiz_rounded,
                            label: '${level.totalQuestions} challenges',
                            muted: !isUnlocked,
                          ),
                          _MetaChip(
                            icon: Icons.speed_rounded,
                            label: difficultyLabel,
                            muted: !isUnlocked,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _TrailingAction(isUnlocked: isUnlocked),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _descriptionFor(GameLevel level) {
    final en = level.descriptionEn.trim();
    if (en.isNotEmpty) return en;
    return level.descriptionUr.trim();
  }

  /// Handles both enum and string difficulties without assuming a specific type.
  static String _difficultyLabel(Object? raw) {
    if (raw == null) return 'Level';

    if (raw is Enum) {
      final name = raw.name;
      if (name.isEmpty) return 'Level';
      return _capitalize(name);
    }

    final value = raw.toString().trim();
    if (value.isEmpty) return 'Level';

    switch (value.toLowerCase()) {
      case 'easy':
        return 'Easy';
      case 'medium':
        return 'Medium';
      case 'hard':
        return 'Hard';
      default:
        return _capitalize(value);
    }
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.levelNumber, required this.isUnlocked});

  final int levelNumber;
  final bool isUnlocked;

  @override
  Widget build(BuildContext context) {
    final bg = isUnlocked
        ? const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        _AlphabetAdventureLevelsScreenState._heroStart,
        _AlphabetAdventureLevelsScreenState._heroEnd,
      ],
    )
        : const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[Color(0xFFE3E3EE), Color(0xFFD3D3E2)],
    );

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        gradient: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: Text(
        '$levelNumber',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 20,
        ),
      ),
    );
  }
}

class _TrailingAction extends StatelessWidget {
  const _TrailingAction({required this.isUnlocked});

  final bool isUnlocked;

  @override
  Widget build(BuildContext context) {
    if (!isUnlocked) {
      return Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: Color(0xFFE7E7F0),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.lock_rounded,
          color: _AlphabetAdventureLevelsScreenState._textSecondary,
          size: 22,
          semanticLabel: 'Locked',
        ),
      );
    }

    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            _AlphabetAdventureLevelsScreenState._heroStart,
            _AlphabetAdventureLevelsScreenState._heroEnd,
          ],
        ),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.play_arrow_rounded,
        color: Colors.white,
        size: 26,
        semanticLabel: 'Play',
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.muted,
  });

  final IconData icon;
  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final fg = muted
        ? _AlphabetAdventureLevelsScreenState._textSecondary
        : const Color(0xFF4A4E6E);
    final bg = muted ? const Color(0xFFE9E9F1) : const Color(0xFFF1F4FF);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Colors.black.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 48,
        horizontal: _AlphabetAdventureLevelsScreenState._horizontalPadding,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(
              width: 42,
              height: 42,
              child: CircularProgressIndicator(strokeWidth: 3.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading your adventure…',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: _AlphabetAdventureLevelsScreenState._textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.radius,
  });

  final String message;
  final VoidCallback onRetry;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _AlphabetAdventureLevelsScreenState._horizontalPadding,
        vertical: 24,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: _AlphabetAdventureLevelsScreenState._textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              'Something went wrong',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: _AlphabetAdventureLevelsScreenState._textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: _AlphabetAdventureLevelsScreenState._textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor:
                _AlphabetAdventureLevelsScreenState._heroStart,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _AlphabetAdventureLevelsScreenState._horizontalPadding,
        vertical: 32,
      ),
      child: Center(
        child: Text(
          'No levels are available right now. Please check back soon!',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: _AlphabetAdventureLevelsScreenState._textSecondary,
          ),
        ),
      ),
    );
  }
}