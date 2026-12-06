// lib/features/learning/tracing/screens/english_alphabet_selection_screen.dart

import 'package:flutter/material.dart';

import '../../models/child_profile.dart';

/// Toddl-AR Letter Tracing — English Alphabet Selection screen.
///
/// Presents all 26 uppercase English letters in a responsive, picture-based
/// grid so the child can pick one letter to start tracing.
///
/// Each tile shows:
/// - A large uppercase letter.
/// - A 3D cartoon illustration for the letter's word.
/// - The English word below the illustration.
///
/// Responsibilities (UI only):
/// - Receive the actual selected [ChildProfile] via the constructor.
/// - Show the child's name and age in a friendly header.
/// - Present A–Z as large, tappable cards.
/// - Invoke [onLetterSelected] with the chosen uppercase letter.
///
/// This screen does NOT:
/// - Implement any tracing canvas, scoring, persistence, or AI.
/// - Save progress.
/// - Push a destination screen or register a route. Navigation is the
///   parent's responsibility via [onLetterSelected]. When no callback is
///   supplied, a friendly "coming soon" SnackBar is shown — matching the
///   existing pattern already used in `LearningHomeScreen`.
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
  /// When null, a friendly "coming soon" SnackBar is shown instead, which
  /// keeps behavior consistent with `LearningHomeScreen._handleChildCallback`.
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
  });

  /// The uppercase letter, e.g. 'A'.
  final String letter;

  /// The English word illustrated on the tile, e.g. 'Apple'.
  final String word;

  /// Exact path for the illustration asset, e.g.
  /// `assets/images/tracing/english/a_apple.png`.
  final String assetPath;
}

/// The full A–Z dataset with the exact asset naming convention
/// `assets/images/tracing/english/<lowercase-letter>_<lowercase-word>.png`.
const List<_LetterEntry> _alphabet = <_LetterEntry>[
  _LetterEntry(
    letter: 'A',
    word: 'Apple',
    assetPath: 'assets/images/tracing/english/a_apple.png',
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
  // ---------------------------------------------------------------------------
  // Palette — matches the Toddl-AR visual language.
  // ---------------------------------------------------------------------------
  static const Color _sky = Color(0xFFEAF6FF);
  static const Color _skyDeep = Color(0xFFCDE8FF);
  static const Color _ink = Color(0xFF1F2A44);
  static const Color _inkSoft = Color(0xFF64708A);
  static const Color _primary = Color(0xFF3A7BD5);
  static const Color _white = Colors.white;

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

  void _handleLetterTap(_LetterEntry entry) {
    final callback = widget.onLetterSelected;
    if (callback != null) {
      callback(entry.letter);
      return;
    }
    // No callback wired yet. Match LearningHomeScreen's existing pattern:
    // a friendly "coming soon" SnackBar rather than crashing or
    // fabricating a route.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Tracing "${entry.letter}" is coming soon!'),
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
          'Choose a Letter',
          style: TextStyle(fontWeight: FontWeight.w800, color: _ink),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            final double hp = width >= 700 ? 28.0 : 20.0;

            // Responsive column count:
            //   • small phones (< 360): 2 columns
            //   • phones (360–599): 3 columns
            //   • large phones / small tablets (600–899): 4 columns
            //   • tablets (≥ 900): 5 columns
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
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildHeader(),
                          const SizedBox(height: 22),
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
                Text(
                  'Age ${widget.child.ageInYears} · Ready to trace?',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _inkSoft,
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
                'Pick a letter to start tracing',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              Text(
                'Tap any picture below.',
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
    // Use a manual row-based grid so tiles can size to their content
    // (letter + image + word) without needing a fixed aspect ratio that
    // would crop the illustration. This avoids overflow on small screens
    // while keeping a consistent 3-tier hierarchy.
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
                  sky: _sky,
                  skyDeep: _skyDeep,
                  ink: _ink,
                  inkSoft: _inkSoft,
                  primary: _primary,
                ),
                onTap: () => _handleLetterTap(_alphabet[index]),
              ),
            ),
          );
        } else {
          // Keep the last row's remaining cells balanced by adding empty
          // spacers of the same width as a real tile.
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
// Tile palette
// =============================================================================

/// Small value type to pass the screen palette into the tile without
/// exposing it as static constants on the public widget.
class _LetterTilePalette {
  const _LetterTilePalette({
    required this.white,
    required this.sky,
    required this.skyDeep,
    required this.ink,
    required this.inkSoft,
    required this.primary,
  });

  final Color white;
  final Color sky;
  final Color skyDeep;
  final Color ink;
  final Color inkSoft;
  final Color primary;
}

// =============================================================================
// Letter tile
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
          scale: _pressed ? 0.97 : 1.0,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.skyDeep),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: palette.ink.withValues(alpha: 0.06),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Large uppercase letter.
                Center(
                  child: Text(
                    widget.entry.letter,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      color: palette.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Illustration: square area so the 3D cartoon has equal
                // width and height and never crops. BoxFit.contain keeps
                // the full illustration visible regardless of the source
                // aspect ratio.
                AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double side = constraints.maxWidth;
                      return Container(
                        decoration: BoxDecoration(
                          color: palette.sky,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          widget.entry.assetPath,
                          fit: BoxFit.contain,
                          // Provide a graceful fallback if the asset is
                          // missing so the tile still looks intentional.
                          errorBuilder:
                              (
                                BuildContext context,
                                Object error,
                                StackTrace? stackTrace,
                              ) {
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
                // Word label. Ellipsized at one line so long words like
                // "Xylophone" never overflow on narrow tiles.
                Text(
                  widget.entry.word,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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
// Fallback
// =============================================================================

/// Graceful, on-brand fallback shown when an illustration asset is missing.
///
/// Draws a soft accent tile with the uppercase letter and word so the child
/// can still identify the letter, without ever showing the broken-image icon.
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
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFEAF6FF), Color(0xFFCDE8FF)],
        ),
        borderRadius: BorderRadius.circular(14),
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
