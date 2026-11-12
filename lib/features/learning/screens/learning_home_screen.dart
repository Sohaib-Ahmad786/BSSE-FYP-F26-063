// lib/features/learning/screens/learning_home_screen.dart

import 'package:flutter/material.dart';

import '../models/child_profile.dart';

/// Toddl-AR Learning Home screen.
///
/// Shown after a parent selects a [ChildProfile] from the Child Profiles
/// screen. Displays the child's identity, learning activities, and a
/// ready-for-later progress placeholder. All navigation is exposed as
/// optional callbacks so this screen never invents a route.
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

  @override
  State<LearningHomeScreen> createState() => _LearningHomeScreenState();
}

class _LearningHomeScreenState extends State<LearningHomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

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
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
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
                          const _ProgressPreview(),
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
// Progress preview (no fake data — real backend not implemented)
// =====================================================================

class _ProgressPreview extends StatelessWidget {
  const _ProgressPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: _Palette.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Palette.skyDeep),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Learning Journey',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _Palette.ink,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Your achievements and progress will appear here as '
                  'you learn.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _Palette.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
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
