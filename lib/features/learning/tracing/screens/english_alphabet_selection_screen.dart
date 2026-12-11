// lib/features/learning/tracing/screens/english_alphabet_selection_screen.dart

import 'package:flutter/material.dart';

import '../../models/child_profile.dart';

/// Toddl-AR Letter Tracing — English Alphabet Selection screen.
///
/// Presents all 26 uppercase English letters in a responsive, picture-based
/// 3D cartoon garden grid so the child can explore the alphabet and pick a
/// letter to start tracing.
///
/// Each tile shows:
/// - A large uppercase letter with vibrant color-coding.
/// - An active visual indicator for available letters (Letter A).
/// - A 3D cartoon illustration for the letter's word.
/// - The English word below the illustration.
///
/// Responsibilities (UI only):
/// - Receive the actual selected [ChildProfile] via the constructor.
/// - Show the child's name and age in a friendly header.
/// - Present A–Z as large, tappable 3D cards.
/// - Invoke [onLetterSelected] with the chosen uppercase letter.
///
/// This screen does NOT:
/// - Implement any tracing canvas, scoring, persistence, or AI.
/// - Save progress.
/// - Push a destination screen or register a route. Navigation is the
///   parent's responsibility via [onLetterSelected]. When no callback is
///   supplied, a friendly "coming soon" SnackBar is shown.
class EnglishAlphabetSelectionScreen extends StatefulWidget {
  const EnglishAlphabetSelectionScreen({
    super.key,
    required this.child,
    this.onLetterSelected,
  });

  /// The currently selected child. Displayed in the header.
  final ChildProfile child;

  /// Invoked when the child taps a letter tile.
  ///
  /// Receives the chosen uppercase letter as a single-character [String]
  /// (e.g. 'A', 'B', … 'Z'). The parent is responsible for navigating to
  /// the real tracing experience for that letter — this widget never
  /// invents a route.
  ///
  /// When null, a friendly "coming soon" SnackBar is shown instead.
  final ValueChanged<String>? onLetterSelected;

  @override
  State<EnglishAlphabetSelectionScreen> createState() =>
      _EnglishAlphabetSelectionScreenState();
}

// ---------------------------------------------------------------------------
// Letter data
// ---------------------------------------------------------------------------

/// A single English alphabet entry with its associated word and asset path.
class _LetterEntry {
  const _LetterEntry({
    required this.letter,
    required this.word,
    required this.assetPath,
    this.isTraceable = false,
  });

  /// The uppercase letter, e.g. 'A'.
  final String letter;

  /// The English word illustrated on the tile, e.g. 'Apple'.
  final String word;

  /// Exact path for the illustration asset, e.g.
  /// `assets/images/tracing/english/a_apple.png`.
  final String assetPath;

  /// Whether active interactive tracing definition exists today (Letter A).
  final bool isTraceable;
}

/// The full A–Z dataset with exact asset paths under
/// `assets/images/tracing/english/<lowercase-letter>_<lowercase-word>.png`.
const List<_LetterEntry> _alphabet = <_LetterEntry>[
  _LetterEntry(
    letter: 'A',
    word: 'Apple',
    assetPath: 'assets/images/tracing/english/a_apple.png',
    isTraceable: true,
  ),
  _LetterEntry(
    letter: 'B',
    word: 'Ball',
    assetPath: 'assets/images/tracing/english/b_ball.png',
  ),
  _LetterEntry(
    letter: 'C',
    word: 'Cat',
    assetPath: 'assets/images/tracing/english/c_cat.png',
  ),
  _LetterEntry(
    letter: 'D',
    word: 'Duck',
    assetPath: 'assets/images/tracing/english/d_duck.png',
  ),
  _LetterEntry(
    letter: 'E',
    word: 'Elephant',
    assetPath: 'assets/images/tracing/english/e_elephant.png',
  ),
  _LetterEntry(
    letter: 'F',
    word: 'Fish',
    assetPath: 'assets/images/tracing/english/f_fish.png',
  ),
  _LetterEntry(
    letter: 'G',
    word: 'Grapes',
    assetPath: 'assets/images/tracing/english/g_grapes.png',
  ),
  _LetterEntry(
    letter: 'H',
    word: 'House',
    assetPath: 'assets/images/tracing/english/h_house.png',
  ),
  _LetterEntry(
    letter: 'I',
    word: 'Ice Cream',
    assetPath: 'assets/images/tracing/english/i_ice_cream.png',
  ),
  _LetterEntry(
    letter: 'J',
    word: 'Jug',
    assetPath: 'assets/images/tracing/english/j_jug.png',
  ),
  _LetterEntry(
    letter: 'K',
    word: 'Kite',
    assetPath: 'assets/images/tracing/english/k_kite.png',
  ),
  _LetterEntry(
    letter: 'L',
    word: 'Lion',
    assetPath: 'assets/images/tracing/english/l_lion.png',
  ),
  _LetterEntry(
    letter: 'M',
    word: 'Mango',
    assetPath: 'assets/images/tracing/english/m_mango.png',
  ),
  _LetterEntry(
    letter: 'N',
    word: 'Nest',
    assetPath: 'assets/images/tracing/english/n_nest.png',
  ),
  _LetterEntry(
    letter: 'O',
    word: 'Orange',
    assetPath: 'assets/images/tracing/english/o_orange.png',
  ),
  _LetterEntry(
    letter: 'P',
    word: 'Parrot',
    assetPath: 'assets/images/tracing/english/p_parrot.png',
  ),
  _LetterEntry(
    letter: 'Q',
    word: 'Queen',
    assetPath: 'assets/images/tracing/english/q_queen.png',
  ),
  _LetterEntry(
    letter: 'R',
    word: 'Rabbit',
    assetPath: 'assets/images/tracing/english/r_rabbit.png',
  ),
  _LetterEntry(
    letter: 'S',
    word: 'Sun',
    assetPath: 'assets/images/tracing/english/s_sun.png',
  ),
  _LetterEntry(
    letter: 'T',
    word: 'Tiger',
    assetPath: 'assets/images/tracing/english/t_tiger.png',
  ),
  _LetterEntry(
    letter: 'U',
    word: 'Umbrella',
    assetPath: 'assets/images/tracing/english/u_umbrella.png',
  ),
  _LetterEntry(
    letter: 'V',
    word: 'Van',
    assetPath: 'assets/images/tracing/english/v_van.png',
  ),
  _LetterEntry(
    letter: 'W',
    word: 'Watch',
    assetPath: 'assets/images/tracing/english/w_watch.png',
  ),
  _LetterEntry(
    letter: 'X',
    word: 'Xylophone',
    assetPath: 'assets/images/tracing/english/x_xylophone.png',
  ),
  _LetterEntry(
    letter: 'Y',
    word: 'Yo-yo',
    assetPath: 'assets/images/tracing/english/y_yo-yo.png',
  ),
  _LetterEntry(
    letter: 'Z',
    word: 'Zebra',
    assetPath: 'assets/images/tracing/english/z_zebra.png',
  ),
];

// ---------------------------------------------------------------------------
// Screen state
// ---------------------------------------------------------------------------

class _EnglishAlphabetSelectionScreenState
    extends State<EnglishAlphabetSelectionScreen>
    with SingleTickerProviderStateMixin {
  // Palette — refined Toddl-AR pastel garden language.
  static const Color _skyTop = Color(0xFFE8F4FF);
  static const Color _skyMid = Color(0xFFF4F0FF);
  static const Color _skyBottom = Color(0xFFFFF4E6);
  static const Color _skyDeep = Color(0xFFCDE8FF);
  static const Color _ink = Color(0xFF2B3A55);
  static const Color _inkSoft = Color(0xFF7A879C);
  static const Color _primary = Color(0xFF5C9CF5);
  static const Color _accentGreen = Color(0xFF5FBF6E);
  static const Color _white = Colors.white;

  static const String _orchardBackgroundAsset =
      'assets/images/backgrounds/enchanted_orchard_bg.webp';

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
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic));
    _entrance.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1.0;
    }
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

  void _handleLetterTap(_LetterEntry entry) {
    final callback = widget.onLetterSelected;
    if (callback != null) {
      callback(entry.letter);
      return;
    }

    // Fallback when no parent callback is attached.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Tracing "${entry.letter}" is coming soon!'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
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
      backgroundColor: _skyTop,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Layer 0: Enchanted orchard background image with pastel wash.
          Positioned.fill(
            child: Image.asset(
              _orchardBackgroundAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[_skyTop, _skyMid, _skyBottom],
                    ),
                  ),
                );
              },
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Color(0x66E8F4FF),
                    Color(0x99F4F0FF),
                    Color(0xCCFFF4E6),
                  ],
                  stops: <double>[0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Layer 1: Interactive content.
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth;
                final double hp = width >= 700 ? 28.0 : 18.0;

                // Responsive column layout:
                // Small phones (< 360): 2 cols
                // Phones (360–599): 3 cols
                // Large phones / small tablets (600–899): 4 cols
                // Tablets (≥ 900): 5 cols
                final int columns;
                if (width < 360) {
                  columns = 2;
                } else if (width < 600) {
                  columns = 3;
                } else if (width < 900) {
                  columns = 4;
                } else {
                  columns = 5;
                }

                return FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(hp, 12, hp, 32),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 960),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              _buildTopBar(),
                              const SizedBox(height: 14),
                              _buildHeader(),
                              const SizedBox(height: 18),
                              _buildSectionHeader(),
                              const SizedBox(height: 14),
                              _buildGrid(columns),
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
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top Bar
  // ---------------------------------------------------------------------------
  Widget _buildTopBar() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        // Soft white circular back button.
        Material(
          color: _white,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.maybePop(context),
            child: const SizedBox(
              width: 46,
              height: 46,
              child: Icon(Icons.arrow_back_rounded, size: 22, color: _ink),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Title pill with garden leaf icon.
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: _white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE1EAF5)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: _ink.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFBFE4A8).withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: _ink,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Alphabet Adventure',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Child Header
  // ---------------------------------------------------------------------------
  Widget _buildHeader() {
    final initial = _greetingName.characters.first.toUpperCase();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE1EAF5)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _ink.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                label: 'Avatar for $_greetingName',
                child: Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[Color(0xFFFFE2A6), Color(0xFFF8B0A6)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _white, width: 2.5),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: const Color(0xFFFFC79A).withValues(alpha: 0.45),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Hi, $_greetingName!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Explore and trace letters from A to Z!',
                      style: TextStyle(
                        fontSize: 13,
                        color: _inkSoft,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _Pill(
                          icon: Icons.cake_rounded,
                          label: 'Age ${widget.child.ageInYears}',
                          color: const Color(0xFFB8E6C8),
                        ),
                        _Pill(
                          icon: Icons.school_rounded,
                          label: _levelDescription(widget.child.learningLevel),
                          color: const Color(0xFFCFC3F2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Clean progress indicator.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F4FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: <Widget>[
                Icon(
                  Icons.stars_rounded,
                  size: 18,
                  color: _accentGreen,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '1 Letter Ready to Trace (Letter A)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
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
                'Choose a Letter',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              Text(
                'Tap any letter card below to begin.',
                style: TextStyle(fontSize: 13, color: _inkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Grid
  // ---------------------------------------------------------------------------
  Widget _buildGrid(int columns) {
    final List<Widget> rows = <Widget>[];

    for (int i = 0; i < _alphabet.length; i += columns) {
      final List<Widget> rowChildren = <Widget>[];
      for (int j = 0; j < columns; j++) {
        final int index = i + j;
        if (index < _alphabet.length) {
          rowChildren.add(
            Expanded(
              child: _LetterTile(
                entry: _alphabet[index],
                palette: const _LetterTilePalette(
                  white: _white,
                  sky: _skyTop,
                  skyDeep: _skyDeep,
                  ink: _ink,
                  inkSoft: _inkSoft,
                  primary: _primary,
                  accentGreen: _accentGreen,
                ),
                onTap: () => _handleLetterTap(_alphabet[index]),
              ),
            ),
          );
        } else {
          rowChildren.add(const Expanded(child: SizedBox.shrink()));
        }
        if (j < columns - 1) {
          rowChildren.add(const SizedBox(width: 12));
        }
      }
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rowChildren,
        ),
      );
      if (i + columns < _alphabet.length) {
        rows.add(const SizedBox(height: 12));
      }
    }

    return Column(children: rows);
  }
}

// =============================================================================
// Tile Palette
// =============================================================================

class _LetterTilePalette {
  const _LetterTilePalette({
    required this.white,
    required this.sky,
    required this.skyDeep,
    required this.ink,
    required this.inkSoft,
    required this.primary,
    required this.accentGreen,
  });

  final Color white;
  final Color sky;
  final Color skyDeep;
  final Color ink;
  final Color inkSoft;
  final Color primary;
  final Color accentGreen;
}

// =============================================================================
// Letter Tile
// =============================================================================

class _LetterTile extends StatefulWidget {
  const _LetterTile({
    required this.entry,
    required this.palette,
    required this.onTap,
  });

  final _LetterEntry entry;
  final _LetterTilePalette palette;
  final VoidCallback onTap;

  @override
  State<_LetterTile> createState() => _LetterTileState();
}

class _LetterTileState extends State<_LetterTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final isTraceable = widget.entry.isTraceable;

    return Semantics(
      button: true,
      label: '${widget.entry.letter} for ${widget.entry.word}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          scale: _pressed ? 0.95 : 1.0,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isTraceable
                    ? palette.accentGreen.withValues(alpha: 0.6)
                    : palette.skyDeep,
                width: isTraceable ? 2.0 : 1.0,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: isTraceable
                      ? palette.accentGreen.withValues(alpha: 0.15)
                      : palette.ink.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Letter header with active badge for Letter A.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      widget.entry.letter,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                        color: isTraceable ? palette.accentGreen : palette.primary,
                      ),
                    ),
                    if (isTraceable) ...<Widget>[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accentGreen,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Trace',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                // Illustration area.
                AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double side = constraints.maxWidth;
                      return Container(
                        decoration: BoxDecoration(
                          color: palette.sky,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          widget.entry.assetPath,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return _LetterImageFallback(
                              letter: widget.entry.letter,
                              palette: palette,
                              size: side,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                // Word label.
                Text(
                  widget.entry.word,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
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
// Fallback & Supporting Widgets
// =============================================================================

class _LetterImageFallback extends StatelessWidget {
  const _LetterImageFallback({
    required this.letter,
    required this.palette,
    required this.size,
  });

  final String letter;
  final _LetterTilePalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFEAF6FF), Color(0xFFCDE8FF)],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.emoji_objects_rounded,
            size: size * 0.28,
            color: palette.primary,
          ),
          const SizedBox(height: 4),
          Text(
            letter,
            style: TextStyle(
              fontSize: size * 0.22,
              fontWeight: FontWeight.w900,
              color: palette.ink,
            ),
          ),
        ],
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
        color: color.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: const Color(0xFF2B3A55)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2B3A55),
            ),
          ),
        ],
      ),
    );
  }
}
