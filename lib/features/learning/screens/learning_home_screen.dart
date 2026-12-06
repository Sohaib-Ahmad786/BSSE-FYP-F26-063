// lib/features/learning/screens/learning_home_screen.dart

import 'package:flutter/material.dart';

import '../models/child_profile.dart';
import '../progress/models/learning_progress.dart';
import '../progress/repositories/learning_progress_repository.dart';

/// Toddl-AR Learning Home screen.
///
/// Shown after a parent selects a [ChildProfile] from the Child Profiles
/// screen. Displays the child's identity, learning activities, real
/// Firestore-backed learning progress for that specific child, and a
/// parent-area entry point. All navigation is exposed as optional callbacks
/// so this screen never invents a route.
///
/// Activity callbacks receive the selected child so future destination
/// screens can identify which child opened the activity, including the
/// child's stable [ChildProfile.id].
class LearningHomeScreen extends StatefulWidget {
  const LearningHomeScreen({
    super.key,
    required this.child,

    // Activity callbacks — each receives the selected child.
    this.onLearnAlphabets,
    this.onLetterTracing,
    this.onCountingFun,
    this.onMyRewards,
    this.onArExplorer,

    // Parent / switch callbacks — each receives the selected child.
    this.onSwitchChild,
    this.onNavigateToParentArea,

    // Optional injection for tests / previews. Falls back to the default
    // Firestore-backed repository when omitted.
    this.progressRepository,
  });

  /// The child whose learning session this screen represents. Required.
  final ChildProfile child;

  final ValueChanged<ChildProfile>? onLearnAlphabets;
  final ValueChanged<ChildProfile>? onLetterTracing;
  final ValueChanged<ChildProfile>? onCountingFun;
  final ValueChanged<ChildProfile>? onMyRewards;
  final ValueChanged<ChildProfile>? onArExplorer;

  final ValueChanged<ChildProfile>? onSwitchChild;
  final ValueChanged<ChildProfile>? onNavigateToParentArea;

  /// Optional learning-progress repository. When null, the screen creates
  /// a default [LearningProgressRepository]. Injection keeps this widget
  /// testable without touching Firebase.
  final LearningProgressRepository? progressRepository;

  @override
  State<LearningHomeScreen> createState() => _LearningHomeScreenState();
}

class _LearningHomeScreenState extends State<LearningHomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  /// Lazily-resolved repository. Re-assigned when the injected repository
  /// changes between rebuilds (see [didUpdateWidget]).
  late LearningProgressRepository _repository;

  /// The in-flight (or completed) progress fetch for the current child.
  /// Replaced on child switch and on manual Retry.
  late Future<List<LearningProgress>> _progressFuture;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fade = CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic));
    _entrance.forward();

    _repository = widget.progressRepository ?? LearningProgressRepository();
    _progressFuture = _loadProgress();
  }

  @override
  void didUpdateWidget(covariant LearningHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final repositoryChanged =
        oldWidget.progressRepository != widget.progressRepository;
    final childChanged = oldWidget.child.id != widget.child.id;

    if (repositoryChanged) {
      _repository = widget.progressRepository ?? LearningProgressRepository();
    }

    if (repositoryChanged || childChanged) {
      // Replacing the future is enough — FutureBuilder rebuilds from
      // ConnectionState.waiting while the new request is in flight, so
      // the previous child's data is never shown as the new child's data.
      setState(() {
        _progressFuture = _loadProgress();
      });
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  /// Loads progress for the currently selected child.
  Future<List<LearningProgress>> _loadProgress() {
    return _repository.getAllProgress(childId: widget.child.id);
  }

  /// Manually re-triggers the progress fetch (used by the error Retry).
  void _retryProgress() {
    setState(() {
      _progressFuture = _loadProgress();
    });
  }

  /// Runs [callback] with the selected child, or shows a friendly
  /// "coming soon" SnackBar when no callback is wired.
  void _handleChildCallback(
    ValueChanged<ChildProfile>? callback,
    String label,
  ) {
    if (callback != null) {
      callback(widget.child);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label is coming soon!'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.sky,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            final hp = isWide ? 28.0 : 20.0;
            return FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(hp, 16, hp, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _WelcomeHeader(
                            child: widget.child,
                            onSwitchChild: widget.onSwitchChild == null
                                ? null
                                : () => widget.onSwitchChild!(widget.child),
                          ),
                          const SizedBox(height: 22),
                          const _SectionHeader(
                            title: 'Let\'s Learn!',
                            subtitle: 'Choose an activity and start exploring.',
                          ),
                          const SizedBox(height: 12),
                          _ActivityGrid(
                            isWide: isWide,
                            onLearnAlphabets: () => _handleChildCallback(
                              widget.onLearnAlphabets,
                              'Alphabet learning',
                            ),
                            onLetterTracing: () => _handleChildCallback(
                              widget.onLetterTracing,
                              'Letter tracing',
                            ),
                            onCountingFun: () => _handleChildCallback(
                              widget.onCountingFun,
                              'Counting fun',
                            ),
                            onMyRewards: () => _handleChildCallback(
                              widget.onMyRewards,
                              'Rewards',
                            ),
                            onArExplorer: () => _handleChildCallback(
                              widget.onArExplorer,
                              'AR Explorer',
                            ),
                          ),
                          const SizedBox(height: 24),
                          _ProgressSection(
                            progressFuture: _progressFuture,
                            onRetry: _retryProgress,
                          ),
                          const SizedBox(height: 24),
                          _ParentAreaTile(
                            onTap: () => _handleChildCallback(
                              widget.onNavigateToParentArea,
                              'The parent area',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// =====================================================================
// Local helpers
// =====================================================================

/// Human-readable level text used in the header pill. The model has no
/// `.label` getter, so this file supplies the mapping directly:
///   • Level 1 — Ages 2–3
///   • Level 2 — Age 4
///   • Level 3 — Age 5
String _levelDescription(LearningLevel level) {
  switch (level) {
    case LearningLevel.levelOne:
      return 'Level 1 (Ages 2–3)';
    case LearningLevel.levelTwo:
      return 'Level 2 (Age 4)';
    case LearningLevel.levelThree:
      return 'Level 3 (Age 5)';
  }
}

/// Maps [LearningActivityType] to a child-friendly display label.
/// Does not invent new activity types — only friendly names for the
/// existing enum values.
String _activityTypeLabel(LearningActivityType type) {
  switch (type) {
    case LearningActivityType.alphabet:
      return 'Alphabet';
    case LearningActivityType.letterTracing:
      return 'Letter Tracing';
    case LearningActivityType.counting:
      return 'Counting';
    case LearningActivityType.arLearning:
      return 'AR Learning';
  }
}

class _Palette {
  static const sky = Color(0xFFEAF6FF);
  static const skyDeep = Color(0xFFCDE8FF);
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF64708A);
  static const primary = Color(0xFF3A7BD5);
  static const mint = Color(0xFFA8E6CF);
  static const lavender = Color(0xFFCDB4F6);
  static const coral = Color(0xFFFFA69E);
  static const goldenYellow = Color(0xFFFFE29A);
  static const white = Colors.white;
}

// =====================================================================
// Header
// =====================================================================

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.child, required this.onSwitchChild});

  final ChildProfile child;

  /// Non-null only when the parent provided a switch-child callback. The
  /// switch control is hidden otherwise.
  final VoidCallback? onSwitchChild;

  @override
  Widget build(BuildContext context) {
    // Long names must not overflow the greeting — ellipsize at one line.
    final greetingName = child.displayName.trim().isEmpty
        ? 'Little Learner'
        : child.displayName.trim();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: _Palette.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Palette.skyDeep),
        boxShadow: [
          BoxShadow(
            color: _Palette.ink.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChildAvatar(name: greetingName),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, $greetingName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _Palette.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Are you ready for a fun learning adventure?',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Pill(
                      icon: Icons.cake_rounded,
                      label: 'Age ${child.ageInYears}',
                      color: _Palette.mint,
                    ),
                    _Pill(
                      icon: Icons.school_rounded,
                      label: _levelDescription(child.learningLevel),
                      color: _Palette.lavender,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onSwitchChild != null) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: 'Switch child',
              child: Material(
                color: _Palette.skyDeep.withValues(alpha: 0.5),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onSwitchChild,
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.switch_account_rounded,
                      size: 22,
                      color: _Palette.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChildAvatar extends StatelessWidget {
  const _ChildAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return Semantics(
      label: 'Avatar for $name',
      child: Container(
        width: 60,
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_Palette.goldenYellow, _Palette.coral],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: _Palette.ink,
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _Palette.ink),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _Palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// Section header
// =====================================================================

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 6,
          height: 22,
          decoration: BoxDecoration(
            color: _Palette.primary,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _Palette.ink,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 13, color: _Palette.inkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// =====================================================================
// Activity grid
// =====================================================================

class _ActivityGrid extends StatelessWidget {
  const _ActivityGrid({
    required this.isWide,
    required this.onLearnAlphabets,
    required this.onLetterTracing,
    required this.onCountingFun,
    required this.onMyRewards,
    required this.onArExplorer,
  });

  final bool isWide;

  /// Non-nullable — the parent state always supplies a closure that either
  /// invokes the real callback with the child or shows the SnackBar.
  final VoidCallback onLearnAlphabets;
  final VoidCallback onLetterTracing;
  final VoidCallback onCountingFun;
  final VoidCallback onMyRewards;
  final VoidCallback onArExplorer;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _ActivityCard(
        title: 'Learn Alphabets',
        subtitle: 'Learn letters and sounds.',
        tileColor: _Palette.goldenYellow,
        glyph: 'A',
        icon: Icons.menu_book_rounded,
        onTap: onLearnAlphabets,
      ),
      _ActivityCard(
        title: 'Letter Tracing',
        subtitle: 'Practice writing letters.',
        tileColor: _Palette.mint,
        glyph: 'B',
        icon: Icons.gesture_rounded,
        onTap: onLetterTracing,
      ),
      _ActivityCard(
        title: 'Counting Fun',
        subtitle: 'Learn numbers through fun.',
        tileColor: _Palette.lavender,
        glyph: '1',
        icon: Icons.looks_one_rounded,
        onTap: onCountingFun,
      ),
      _ActivityCard(
        title: 'My Rewards',
        subtitle: 'Celebrate your achievements.',
        tileColor: _Palette.coral,
        glyph: '★',
        icon: Icons.workspace_premium_rounded,
        onTap: onMyRewards,
      ),
      _ActivityCard(
        title: 'AR Explorer',
        subtitle: 'Explore learning in your world.',
        tileColor: _Palette.skyDeep,
        glyph: 'AR',
        icon: Icons.view_in_ar_rounded,
        onTap: onArExplorer,
      ),
    ];

    if (!isWide) {
      // Narrow phone: single column, full-width cards. Guarantees no
      // horizontal overflow and comfortable touch targets.
      return Column(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            cards[i],
            if (i != cards.length - 1) const SizedBox(height: 12),
          ],
        ],
      );
    }

    // Tablet / wide: two-column grid using explicit rows so children aren't
    // constrained to fixed aspect ratios.
    return Column(
      children: [
        for (var i = 0; i < cards.length; i += 2) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[i]),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < cards.length
                    ? cards[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          if (i + 2 < cards.length) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ActivityCard extends StatefulWidget {
  const _ActivityCard({
    required this.title,
    required this.subtitle,
    required this.tileColor,
    required this.glyph,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color tileColor;
  final String glyph;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<_ActivityCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.title}. ${widget.subtitle}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          scale: _pressed ? 0.97 : 1.0,
          child: Container(
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _Palette.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _Palette.skyDeep),
              boxShadow: [
                BoxShadow(
                  color: _Palette.ink.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.tileColor,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    widget.glyph,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _Palette.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(widget.icon, size: 16, color: _Palette.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: _Palette.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: _Palette.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _Palette.inkSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Real Firestore-backed learning progress section
// =====================================================================

/// Displays the selected child's learning progress from Firestore.
///
/// Handles four states driven by [progressFuture]:
///   • Loading — spinner + friendly message.
///   • Error   — friendly message + Retry button.
///   • Empty   — encouraging empty state, no zero statistics.
///   • Data    — four computed statistics plus a compact recent-activity
///               list limited to the latest [kRecentLimit] records.
class _ProgressSection extends StatelessWidget {
  const _ProgressSection({required this.progressFuture, required this.onRetry});

  final Future<List<LearningProgress>> progressFuture;
  final VoidCallback onRetry;

  static const int kRecentLimit = 5;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LearningProgress>>(
      future: progressFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _ProgressCard(child: _ProgressLoadingState());
        }

        if (snapshot.hasError) {
          return _ProgressCard(child: _ProgressErrorState(onRetry: onRetry));
        }

        final records = snapshot.data ?? const <LearningProgress>[];
        if (records.isEmpty) {
          return const _ProgressCard(child: _ProgressEmptyState());
        }

        return _ProgressCard(
          child: _ProgressDataState(
            records: records,
            recentLimit: kRecentLimit,
          ),
        );
      },
    );
  }
}

/// Shared rounded card container that keeps the section visually consistent
/// across all four states.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: _Palette.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Palette.skyDeep),
        boxShadow: [
          BoxShadow(
            color: _Palette.ink.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Small "Your Learning Journey" header used across every state.
class _ProgressTitle extends StatelessWidget {
  const _ProgressTitle({this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _Palette.skyDeep.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.insights_rounded,
            size: 24,
            color: _Palette.primary,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Your Learning Journey',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _Palette.ink,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _ProgressLoadingState extends StatelessWidget {
  const _ProgressLoadingState();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        _ProgressTitle(),
        SizedBox(height: 14),
        Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Loading your learning progress...',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: _Palette.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProgressEmptyState extends StatelessWidget {
  const _ProgressEmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        _ProgressTitle(),
        SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.auto_awesome_rounded, size: 22, color: _Palette.primary),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Your adventure is just beginning! Complete your first '
                'learning activity to see your progress here.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: _Palette.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProgressErrorState extends StatelessWidget {
  const _ProgressErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ProgressTitle(),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 22,
              color: _Palette.coral,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'We couldn\'t load your progress right now. Please try again.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: _Palette.inkSoft,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
            style: TextButton.styleFrom(
              foregroundColor: _Palette.primary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressDataState extends StatelessWidget {
  const _ProgressDataState({required this.records, required this.recentLimit});

  final List<LearningProgress> records;
  final int recentLimit;

  @override
  Widget build(BuildContext context) {
    // --- Statistics -----------------------------------------------------
    final totalActivities = records.length;
    final completedActivities = records.where((p) => p.isCompleted).length;
    final totalStars = records.fold<int>(0, (sum, p) => sum + p.starsEarned);

    // Average accuracy across all retrieved records. Guard against
    // division by zero even though the empty case is handled upstream.
    final averageAccuracy = totalActivities == 0
        ? 0.0
        : records.fold<double>(0.0, (sum, p) => sum + p.accuracy) /
              totalActivities;

    // --- Recent activity list -------------------------------------------
    // The repository returns records sorted by updatedAt descending, but
    // we defensively sort here as well so this widget does not depend on
    // that ordering guarantee from a future refactor.
    final sorted = [...records]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final recent = sorted.take(recentLimit).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ProgressTitle(),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _StatTile(
              icon: Icons.auto_awesome_motion_rounded,
              label: 'Activities Tried',
              value: '$totalActivities',
              color: _Palette.lavender,
            ),
            _StatTile(
              icon: Icons.check_circle_rounded,
              label: 'Completed',
              value: '$completedActivities',
              color: _Palette.mint,
            ),
            _StatTile(
              icon: Icons.track_changes_rounded,
              label: 'Average Accuracy',
              value: '${averageAccuracy.round()}%',
              color: _Palette.goldenYellow,
            ),
            _StatTile(
              icon: Icons.star_rounded,
              label: 'Stars Earned',
              value: '$totalStars',
              color: _Palette.coral,
            ),
          ],
        ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Recent Activity',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: _Palette.ink,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < recent.length; i++) ...[
            _RecentActivityRow(progress: recent[i]),
            if (i != recent.length - 1) const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: _Palette.ink),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _Palette.ink,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _Palette.inkSoft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentActivityRow extends StatelessWidget {
  const _RecentActivityRow({required this.progress});

  final LearningProgress progress;

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (progress.status) {
      LearningAttemptStatus.completed => 'Completed',
      LearningAttemptStatus.inProgress => 'In progress',
      LearningAttemptStatus.failed => 'Failed',
    };

    final statusColor = switch (progress.status) {
      LearningAttemptStatus.completed => _Palette.mint,
      LearningAttemptStatus.inProgress => _Palette.goldenYellow,
      LearningAttemptStatus.failed => _Palette.coral,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _Palette.sky.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Palette.skyDeep),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_activityTypeLabel(progress.activityType)} · '
                  '${progress.activityId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _Palette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Score ${progress.score}/${progress.maxScore} · '
            '${progress.accuracy.round()}% accuracy · '
            '${progress.starsEarned} star${progress.starsEarned == 1 ? '' : 's'}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.3,
              color: _Palette.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: _Palette.ink,
        ),
      ),
    );
  }
}

// =====================================================================
// Parent area
// =====================================================================

class _ParentAreaTile extends StatelessWidget {
  const _ParentAreaTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'For parents. Manage your little learner\'s profile.',
      child: Material(
        color: _Palette.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _Palette.skyDeep),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _Palette.skyDeep.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.family_restroom_rounded,
                    size: 22,
                    color: _Palette.primary,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'For Parents',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _Palette.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Manage your little learner\'s profile.',
                        style: TextStyle(fontSize: 12, color: _Palette.inkSoft),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: _Palette.inkSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
