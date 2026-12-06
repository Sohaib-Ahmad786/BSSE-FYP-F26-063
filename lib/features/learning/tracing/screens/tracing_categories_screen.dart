// lib/features/learning/tracing/screens/tracing_categories_screen.dart

import 'package:flutter/material.dart';

import '../../models/child_profile.dart';
import '../../progress/repositories/learning_progress_repository.dart';

/// The three tracing categories supported by the Toddl-AR Letter Tracing
/// experience. Strongly typed so the future tracing engine can `switch`
/// exhaustively without magic strings.
enum TracingCategory {
  englishAlphabets,
  counting,
  urdu;

  /// Child-friendly display title. Kept here (not on the enum in the model
  /// layer) so this file owns its own UI copy.
  String get title {
    switch (this) {
      case TracingCategory.englishAlphabets:
        return 'English Alphabets';
      case TracingCategory.counting:
        return 'Counting';
      case TracingCategory.urdu:
        return 'Urdu';
    }
  }

  /// Short, child-friendly instruction shown under the title.
  String get subtitle {
    switch (this) {
      case TracingCategory.englishAlphabets:
        return 'Trace letters from A to Z.';
      case TracingCategory.counting:
        return 'Trace numbers from 0 to 9.';
      case TracingCategory.urdu:
        return 'Practice Urdu letters.';
    }
  }

  /// Exact asset path for the category illustration. Registered in
  /// `pubspec.yaml` under `assets/images/tracing/categories/`.
  String get assetPath {
    switch (this) {
      case TracingCategory.englishAlphabets:
        return 'assets/images/tracing/categories/english_tracing.png';
      case TracingCategory.counting:
        return 'assets/images/tracing/categories/counting_tracing.png';
      case TracingCategory.urdu:
        return 'assets/images/tracing/categories/urdu_tracing.png';
    }
  }
}

/// Toddl-AR Letter Tracing — Category Selection screen.
///
/// Presents three large, tappable cards (English Alphabets, Counting, Urdu)
/// so the child (or parent) can choose which tracing experience to open.
///
/// Responsibilities (UI only):
/// - Receive the actual selected [ChildProfile] via the constructor.
/// - Show the child's name in a friendly header.
/// - Present the three categories as large, visual, tappable cards.
/// - Invoke [onCategorySelected] with the chosen [TracingCategory].
///
/// This screen does NOT:
/// - Implement any tracing logic.
/// - Save progress (the tracing engine will handle that later).
/// - Push a destination screen or register a route. Navigation is the
///   parent's responsibility via [onCategorySelected]. When no callback is
///   supplied, a friendly "coming soon" SnackBar is shown — matching the
///   exact pattern already used in `LearningHomeScreen`.
class TracingCategoriesScreen extends StatefulWidget {
  const TracingCategoriesScreen({
    super.key,
    required this.child,
    this.onCategorySelected,
    this.progressRepository,
  });

  /// The currently selected child. Displayed in the header.
  final ChildProfile child;

  /// Invoked when the child taps a category card.
  ///
  /// Receives the chosen [TracingCategory]. The parent is responsible for
  /// navigating to the real tracing screen for that category — this widget
  /// never invents a route.
  ///
  /// When null, a friendly "coming soon" SnackBar is shown instead, which
  /// keeps behavior consistent with `LearningHomeScreen._handleChildCallback`.
  final void Function(TracingCategory category)? onCategorySelected;

  /// Optional injection point for the learning progress repository.
  ///
  /// Not consumed by this screen today — category selection does not record
  /// progress. Reserved so callers can supply the real repository later
  /// without changing this screen's public API. Matches the pattern used by
  /// `LearningHomeScreen` and `AlphabetLearningScreen`.
  final LearningProgressRepository? progressRepository;

  @override
  State<TracingCategoriesScreen> createState() =>
      _TracingCategoriesScreenState();
}

class _TracingCategoriesScreenState extends State<TracingCategoriesScreen>
    with SingleTickerProviderStateMixin {
  // ---------------------------------------------------------------------------
  // Palette — matches the Toddl-AR visual language.
  // ---------------------------------------------------------------------------
  static const Color _sky = Color(0xFFEAF6FF);
  static const Color _skyDeep = Color(0xFFCDE8FF);
  static const Color _ink = Color(0xFF1F2A44);
  static const Color _inkSoft = Color(0xFF64708A);
  static const Color _primary = Color(0xFF3A7BD5);
  static const Color _white = Colors.white;

  // Category accent colors (only used for the small accent bar and the
  // chevron affordance so the cards stay visually consistent while still
  // being color-coded).
  static const Color _accentEnglish = Color(0xFF3A7BD5); // blue
  static const Color _accentCounting = Color(0xFFFFB74D); // warm amber
  static const Color _accentUrdu = Color(0xFF4DB6AC); // mint green

  // ---------------------------------------------------------------------------
  // Animations
  // ---------------------------------------------------------------------------
  late final AnimationController _entrance;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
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

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  String get _greetingName {
    final raw = widget.child.displayName.trim();
    return raw.isEmpty ? 'Little Learner' : raw;
  }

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

  void _handleCategoryTap(TracingCategory category) {
    final callback = widget.onCategorySelected;
    if (callback != null) {
      callback(category);
      return;
    }
    // No callback wired yet. Match LearningHomeScreen's existing pattern:
    // a friendly "coming soon" SnackBar rather than crashing or
    // fabricating a route.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${category.title} tracing is coming soon!'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _sky,
      appBar: AppBar(
        backgroundColor: _sky,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ink),
        title: const Text(
          'Letter Tracing',
          style: TextStyle(fontWeight: FontWeight.w800, color: _ink),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            final hp = isWide ? 28.0 : 20.0;
            return FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(hp, 12, hp, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildHeader(),
                          const SizedBox(height: 22),
                          _buildSectionHeader(),
                          const SizedBox(height: 14),
                          _buildCategoryCards(isWide: isWide),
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

  // ---------------------------------------------------------------------------
  // Header
  // ---------------------------------------------------------------------------
  Widget _buildHeader() {
    final initial = _greetingName.characters.first.toUpperCase();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _skyDeep),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _ink.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            label: 'Avatar for $_greetingName',
            child: Container(
              width: 60,
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[Color(0xFFFFE29A), Color(0xFFFFA69E)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Hi, $_greetingName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pick a tracing adventure to begin.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: _inkSoft),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    _Pill(
                      icon: Icons.cake_rounded,
                      label: 'Age ${widget.child.ageInYears}',
                      color: const Color(0xFFA8E6CF),
                    ),
                    _Pill(
                      icon: Icons.school_rounded,
                      label: _levelDescription(widget.child.learningLevel),
                      color: const Color(0xFFCDB4F6),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 6,
          height: 22,
          decoration: BoxDecoration(
            color: _primary,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Choose a Category',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              Text(
                'Tap a card to start tracing.',
                style: TextStyle(fontSize: 13, color: _inkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Category cards
  // ---------------------------------------------------------------------------
  Widget _buildCategoryCards({required bool isWide}) {
    final cards = <Widget>[
      _buildCategoryCard(
        category: TracingCategory.englishAlphabets,
        accent: _accentEnglish,
      ),
      _buildCategoryCard(
        category: TracingCategory.counting,
        accent: _accentCounting,
      ),
      _buildCategoryCard(category: TracingCategory.urdu, accent: _accentUrdu),
    ];

    // Narrow phones: single column, full-width cards. Wide/tablet: two
    // columns with the third card stretching full width on its own row.
    if (!isWide) {
      return Column(
        children: <Widget>[
          for (var i = 0; i < cards.length; i++) ...<Widget>[
            cards[i],
            if (i != cards.length - 1) const SizedBox(height: 16),
          ],
        ],
      );
    }

    return Column(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: cards[0]),
            const SizedBox(width: 16),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 16),
        cards[2],
      ],
    );
  }

  Widget _buildCategoryCard({
    required TracingCategory category,
    required Color accent,
  }) {
    return _CategoryCard(
      category: category,
      accent: accent,
      onTap: () => _handleCategoryTap(category),
      palette: const _CategoryCardPalette(
        white: _white,
        skyDeep: _skyDeep,
        ink: _ink,
        inkSoft: _inkSoft,
        primary: _primary,
      ),
    );
  }
}

// =============================================================================
// Reusable card widget
// =============================================================================

/// Small value type to pass the screen palette into the card without
/// exposing it as static constants on the public widget.
class _CategoryCardPalette {
  const _CategoryCardPalette({
    required this.white,
    required this.skyDeep,
    required this.ink,
    required this.inkSoft,
    required this.primary,
  });

  final Color white;
  final Color skyDeep;
  final Color ink;
  final Color inkSoft;
  final Color primary;
}

class _CategoryCard extends StatefulWidget {
  const _CategoryCard({
    required this.category,
    required this.accent,
    required this.onTap,
    required this.palette,
  });

  final TracingCategory category;
  final Color accent;
  final VoidCallback onTap;
  final _CategoryCardPalette palette;

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return Semantics(
      button: true,
      label: '${widget.category.title}. ${widget.category.subtitle}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          scale: _pressed ? 0.98 : 1.0,
          child: Container(
            decoration: BoxDecoration(
              color: palette.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.skyDeep),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: palette.ink.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Square (1:1) image header, full-bleed to the card width.
                // BoxFit.contain is used because the illustrations include
                // complete A/B/C letters, digits, and Urdu script that must
                // never be cropped. The image fills the square area while
                // preserving its own aspect ratio, and the soft accent
                // ColoredBox behind it keeps the frame visually consistent
                // even when the source has letterboxing.
                AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ColoredBox(
                        color: widget.accent.withValues(alpha: 0.12),
                        child: Image.asset(
                          widget.category.assetPath,
                          fit: BoxFit.contain,
                          // No gaplessPlayback needed — the image is
                          // static and never swaps.
                          errorBuilder:
                              (
                              BuildContext context,
                              Object error,
                              StackTrace? stackTrace,
                              ) {
                            // If the asset is ever missing, show a
                            // friendly fallback that still looks
                            // intentional instead of a broken icon.
                            return _ImageFallback(accent: widget.accent);
                          },
                        ),
                      ),
                      // Small accent bar in the top-left corner to make the
                      // category visually distinct without covering the
                      // illustration.
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: widget.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Text block.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        widget.category.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: palette.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.category.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: palette.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: widget.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.touch_app_rounded,
                                  size: 14,
                                  color: widget.accent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Tap to start',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: palette.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            color: palette.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Supporting widgets
// =============================================================================

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(Icons.image_rounded, size: 42, color: accent),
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
        children: <Widget>[
          Icon(icon, size: 14, color: const Color(0xFF1F2A44)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F2A44),
            ),
          ),
        ],
      ),
    );
  }
}