// lib/features/games/widgets/game_answer_option_card.dart

import 'package:flutter/material.dart';

import '../models/game_question.dart';

/// A reusable, premium-looking answer-option card for the Alphabet Adventure
/// educational game.
///
/// This widget is purely presentational:
/// - It never decides whether an answer is correct.
/// - It never records attempts, scores, or session state.
/// - It never navigates.
///
/// Two presentation modes are supported:
///
/// * **Letter mode** — when [GameAnswerOption.letter] is non-null and
///   non-empty. The letter is rendered with large, friendly typography on a
///   soft pastel tile. No object image is loaded in this mode.
/// * **Picture mode** — when [letter] is absent. The card resolves an image
///   from [GameAnswerOption.imageAsset], else from a slug built from
///   [GameAnswerOption.labelEn], and finally falls back to a warm,
///   icon-based placeholder.
///
/// The parent widget controls [isSelected], [isCorrect], and [isEnabled],
/// and receives a callback through [onTap] only when the card is enabled.
///
/// ### Label presentation
///
/// By default the card shows the option's English label (in picture mode) and
/// the Urdu label below it, matching the original single-language layout.
///
/// Parents that present a language toggle (English/Urdu) can supply
/// [primaryLabel], [secondaryLabel], [primaryTextDirection], and
/// [secondaryTextDirection]. When [primaryLabel] is provided, the supplied
/// labels and directions take precedence over the built-in defaults, allowing
/// the card to render the active language first with correct text direction.
/// In letter mode the letter remains the main visual. A label that merely
/// repeats the letter (case-insensitively) is not rendered beneath it.
class GameAnswerOptionCard extends StatelessWidget {
  const GameAnswerOptionCard({
    super.key,
    required this.option,
    this.isSelected = false,
    this.isCorrect = false,
    this.isEnabled = true,
    this.onTap,
    this.primaryLabel,
    this.secondaryLabel,
    this.primaryTextDirection,
    this.secondaryTextDirection,
  });

  /// The answer option data.
  final GameAnswerOption option;

  /// Whether this card is currently highlighted as the child's selection.
  /// Controlled by the parent.
  final bool isSelected;

  /// Whether this card represents the correct answer.
  ///
  /// Correct-answer styling takes priority over the disabled appearance so a
  /// correct answer that is also disabled still shows its green celebration
  /// state and checkmark.
  final bool isCorrect;

  /// Whether the card responds to taps.
  final bool isEnabled;

  /// Called when the card is tapped while [isEnabled] is true.
  final VoidCallback? onTap;

  /// Optional primary label supplied by the parent (e.g. the label in the
  /// currently selected language). When non-null, it replaces the default
  /// primary label resolution.
  final String? primaryLabel;

  /// Optional secondary label supplied by the parent. Shown below the primary
  /// label when non-empty. When null, the default secondary label resolution
  /// is used.
  final String? secondaryLabel;

  /// Optional text direction for [primaryLabel]. Defaults to LTR.
  final TextDirection? primaryTextDirection;

  /// Optional text direction for [secondaryLabel]. Defaults to RTL.
  final TextDirection? secondaryTextDirection;

  // ---------------------------------------------------------------------------
  // Design constants
  // ---------------------------------------------------------------------------
  static const double _radius = 22.0;
  static const Color _textPrimary = Color(0xFF2B2D42);
  static const Color _textSecondary = Color(0xFF6B6F8A);
  static const Color _defaultBorder = Color(0xFFE7D9B5);
  static const Color _selectedColor = Color(0xFF5B7CFA);
  static const Color _correctColor = Color(0xFF7BC043);
  static const Color _disabledText = Color(0xFF9A9AB0);

  /// Deep warm brown that reads cleanly on the pastel letter tile.
  static const Color _letterInk = Color(0xFF3B2F1A);

  @override
  Widget build(BuildContext context) {
    // -------------------------------------------------------------------------
    // Resolve labels and directions.
    //
    // Defaults reproduce the original behavior:
    //   - Primary   = English label (LTR)
    //   - Secondary = Urdu label (RTL)
    //
    // Parents that pass an explicit primaryLabel override the primary label;
    // an explicit secondaryLabel overrides the secondary label. Directions
    // default to LTR for primary and RTL for secondary when not supplied.
    // -------------------------------------------------------------------------
    final String defaultLabelEn = option.labelEn.trim();
    final String defaultLabelUr = option.labelUr.trim();

    final bool hasCustomPrimary = primaryLabel != null;
    final String resolvedPrimary = (primaryLabel ?? defaultLabelEn).trim();
    final String resolvedSecondary = (secondaryLabel ?? defaultLabelUr).trim();

    final TextDirection resolvedPrimaryDirection =
        primaryTextDirection ?? TextDirection.ltr;
    final TextDirection resolvedSecondaryDirection =
        secondaryTextDirection ?? TextDirection.rtl;

    final String letter = option.letter?.trim() ?? '';
    final bool isLetterMode = letter.isNotEmpty;

    // Resolve the visual state once so the styling below stays readable.
    final _CardVisualState state = _resolveState();

    // The card is interactive only when enabled AND a callback exists.
    final bool interactive = isEnabled && onTap != null;
    final VoidCallback? effectiveOnTap = interactive ? onTap : null;

    // In letter mode the letter is the main visual, so we never render a
    // label that merely repeats that letter (case-insensitive). This applies
    // to BOTH the primary and secondary labels so that, e.g., the letter "a"
    // is never followed by a redundant "a" in either language slot.
    final bool primaryMatchesLetter =
        isLetterMode && resolvedPrimary.toLowerCase() == letter.toLowerCase();
    final bool secondaryMatchesLetter =
        isLetterMode && resolvedSecondary.toLowerCase() == letter.toLowerCase();

    final bool showPrimaryLabel =
        resolvedPrimary.isNotEmpty && !primaryMatchesLetter;
    final bool showSecondaryLabel =
        resolvedSecondary.isNotEmpty && !secondaryMatchesLetter;

    return Semantics(
      button: interactive,
      enabled: interactive,
      selected: isSelected,
      label: _semanticLabel(
        letter: letter,
        labelEn: defaultLabelEn,
        labelUr: defaultLabelUr,
        primary: hasCustomPrimary ? resolvedPrimary : null,
        secondary: secondaryLabel,
      ),
      // Do NOT set `onTap` on Semantics — the InkWell below is the single
      // accessibility tap target. Duplicating it here would cause screen
      // readers to announce two tap actions for the same card.
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: state.background,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: state.border, width: state.borderWidth),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: state.shadowAlpha),
              blurRadius: state.shadowBlur,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(_radius),
          child: InkWell(
            borderRadius: BorderRadius.circular(_radius),
            onTap: effectiveOnTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: isLetterMode
                        ? _LetterHero(
                            letter: letter,
                            isEnabled: isEnabled,
                            isCorrect: isCorrect,
                          )
                        : _OptionImage(
                            option: option,
                            isEnabled: isEnabled,
                            // When the card's own labels already show the
                            // English label, the fallback should not repeat
                            // it a third time. It still shows its icon.
                            showLabelInFallback: !_labelsShowEnglish(
                              resolvedPrimary: showPrimaryLabel
                                  ? resolvedPrimary
                                  : '',
                              resolvedSecondary: showSecondaryLabel
                                  ? resolvedSecondary
                                  : '',
                              labelEn: defaultLabelEn,
                            ),
                          ),
                  ),
                  const SizedBox(height: 10),
                  if (showPrimaryLabel)
                    Text(
                      resolvedPrimary,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: resolvedPrimaryDirection,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: state.labelColor,
                      ),
                    ),
                  if (showSecondaryLabel)
                    Padding(
                      padding: EdgeInsets.only(top: showPrimaryLabel ? 2 : 0),
                      child: Text(
                        resolvedSecondary,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: resolvedSecondaryDirection,
                        style: TextStyle(
                          fontSize: isLetterMode ? 16 : 13,
                          fontWeight: FontWeight.w600,
                          color: state.subLabelColor,
                        ),
                      ),
                    ),
                  if (state.showCheckmark)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: _correctColor,
                        size: 22,
                        semanticLabel: 'Correct',
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // State resolution
  // ---------------------------------------------------------------------------

  /// Visual priority order:
  /// 1. Correct — always shows the green correct state, even when disabled.
  /// 2. Disabled — muted appearance.
  /// 3. Selected — indigo highlight.
  /// 4. Default — white card.
  _CardVisualState _resolveState() {
    if (isCorrect) {
      return _CardVisualState(
        background: _correctColor.withValues(alpha: 0.16),
        border: _correctColor,
        borderWidth: 3,
        labelColor: _textPrimary,
        subLabelColor: _textSecondary,
        shadowAlpha: 0.08,
        shadowBlur: 18,
        showCheckmark: true,
      );
    }

    if (!isEnabled) {
      return const _CardVisualState(
        background: Color(0xFFF4F4F8),
        border: Color(0xFFDDDDE6),
        borderWidth: 2,
        labelColor: _disabledText,
        subLabelColor: _disabledText,
        shadowAlpha: 0.02,
        shadowBlur: 8,
        showCheckmark: false,
      );
    }

    if (isSelected) {
      return _CardVisualState(
        background: _selectedColor.withValues(alpha: 0.14),
        border: _selectedColor,
        borderWidth: 3,
        labelColor: _textPrimary,
        subLabelColor: _textSecondary,
        shadowAlpha: 0.08,
        shadowBlur: 18,
        showCheckmark: false,
      );
    }

    return const _CardVisualState(
      background: Colors.white,
      border: _defaultBorder,
      borderWidth: 2,
      labelColor: _textPrimary,
      subLabelColor: _textSecondary,
      shadowAlpha: 0.06,
      shadowBlur: 14,
      showCheckmark: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Fallback label redundancy check
  // ---------------------------------------------------------------------------

  /// Returns true when the English label is already being displayed by one of
  /// the card's own label slots. Used to suppress the duplicate English text
  /// inside the picture-mode fallback (the fallback icon is always retained).
  static bool _labelsShowEnglish({
    required String resolvedPrimary,
    required String resolvedSecondary,
    required String labelEn,
  }) {
    if (labelEn.isEmpty) return false;
    final String target = labelEn.toLowerCase();
    return resolvedPrimary.toLowerCase() == target ||
        resolvedSecondary.toLowerCase() == target;
  }

  // ---------------------------------------------------------------------------
  // Semantics label
  // ---------------------------------------------------------------------------

  /// Produces the label announced by screen readers.
  ///
  /// For letter mode the letter is the primary content, so it comes first.
  /// Any label — primary or secondary — that merely repeats the letter
  /// (case-insensitively) is omitted so the same letter is never announced
  /// twice (e.g. never "Letter a, a").
  ///
  /// For picture mode the English word is primary. Urdu is appended when
  /// available so both languages are announced.
  ///
  /// When the parent supplies a custom primary/secondary label (language
  /// toggle support), those values are used instead of the option's built-in
  /// labels so the announcement matches what is shown on screen.
  static String _semanticLabel({
    required String letter,
    required String labelEn,
    required String labelUr,
    String? primary,
    String? secondary,
  }) {
    final StringBuffer buffer = StringBuffer();

    final String effectivePrimaryEn = (primary ?? labelEn).trim();
    final String effectiveSecondary = (secondary ?? labelUr).trim();

    final String loweredLetter = letter.toLowerCase();

    // Skip any label that duplicates the main letter — either slot.
    final bool primaryMatchesLetter =
        letter.isNotEmpty && effectivePrimaryEn.toLowerCase() == loweredLetter;
    final bool secondaryMatchesLetter =
        letter.isNotEmpty && effectiveSecondary.toLowerCase() == loweredLetter;

    if (letter.isNotEmpty) {
      buffer.write('Letter $letter');
      if (effectivePrimaryEn.isNotEmpty && !primaryMatchesLetter) {
        buffer
          ..write(', ')
          ..write(effectivePrimaryEn);
      }
    } else if (effectivePrimaryEn.isNotEmpty) {
      buffer.write(effectivePrimaryEn);
    }

    if (effectiveSecondary.isNotEmpty && !secondaryMatchesLetter) {
      if (buffer.isNotEmpty) buffer.write(', ');
      buffer.write(effectiveSecondary);
    }

    if (buffer.isEmpty) buffer.write('Answer option');
    return buffer.toString();
  }
}

// =============================================================================
// Internal state value type
// =============================================================================

/// Visual tokens for the card states (correct, disabled, selected, default).
/// Kept as a tiny immutable value type so the state resolution stays
/// readable and each branch returns one value.
class _CardVisualState {
  const _CardVisualState({
    required this.background,
    required this.border,
    required this.borderWidth,
    required this.labelColor,
    required this.subLabelColor,
    required this.shadowAlpha,
    required this.shadowBlur,
    required this.showCheckmark,
  });

  final Color background;
  final Color border;
  final double borderWidth;
  final Color labelColor;
  final Color subLabelColor;
  final double shadowAlpha;
  final double shadowBlur;
  final bool showCheckmark;
}

// =============================================================================
// Letter presentation
// =============================================================================

/// A large, playful letter tile used when the option has a populated
/// [GameAnswerOption.letter].
///
/// The tile uses a soft pastel gradient, a rounded inner frame, and a
/// radial inner glow to give the letter depth without requiring any image
/// assets. Both uppercase and lowercase letters are supported — the exact
/// case from the data is preserved.
class _LetterHero extends StatelessWidget {
  const _LetterHero({
    required this.letter,
    required this.isEnabled,
    required this.isCorrect,
  });

  final String letter;
  final bool isEnabled;
  final bool isCorrect;

  @override
  Widget build(BuildContext context) {
    // `isEnabled` only controls text opacity here. The tile itself is part
    // of the visual state managed by the parent card.
    //
    // A correct answer must stay fully legible even when the card is
    // disabled, so correctness overrides the muted opacity.
    final double inkAlpha = (isEnabled || isCorrect) ? 1.0 : 0.55;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFFFFF6DD), Color(0xFFFFE6A8)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Soft radial glow behind the letter for depth.
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    Colors.white.withValues(alpha: 0.9),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
            Text(
              letter,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                // Friendly, chunky typography sized for toddlers.
                fontSize: 72,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                height: 1.0,
                color: GameAnswerOptionCard._letterInk.withValues(
                  alpha: inkAlpha,
                ),
                shadows: <Shadow>[
                  Shadow(
                    color: Colors.white.withValues(alpha: 0.9),
                    offset: const Offset(0, 3),
                    blurRadius: 0,
                  ),
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    offset: const Offset(0, 5),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Image / fallback (picture mode)
// =============================================================================

/// Resolves and renders the picture for an answer option:
///
/// 1. Uses `option.imageAsset` when it is a non-empty string.
/// 2. Otherwise builds a slug-based path from `option.labelEn` under
///   `assets/images/objects/`.
/// 3. If the image cannot be loaded, shows a friendly fallback that uses
///    the option's label and a matching icon.
///
/// Missing assets never crash the app.
class _OptionImage extends StatelessWidget {
  const _OptionImage({
    required this.option,
    required this.isEnabled,
    this.showLabelInFallback = true,
  });

  final GameAnswerOption option;
  final bool isEnabled;

  /// Whether the fallback may render the option's English label as text.
  /// When false, the fallback still renders its icon but omits the label so
  /// the card does not display the same English text twice.
  final bool showLabelInFallback;

  @override
  Widget build(BuildContext context) {
    final String? imagePath = _resolveImagePath(option);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: const Color(0xFFFFF6DD),
        child: imagePath == null
            ? _OptionFallback(
                option: option,
                isEnabled: isEnabled,
                showLabel: showLabelInFallback,
              )
            : Image.asset(
                imagePath,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return _OptionFallback(
                        option: option,
                        isEnabled: isEnabled,
                        showLabel: showLabelInFallback,
                      );
                    },
              ),
      ),
    );
  }

  /// Returns the image path to try, or null when there is nothing to try.
  ///
  /// This helper never returns a path for an option with an empty English
  /// label — in that case there is nothing to slug and the fallback is used.
  static String? _resolveImagePath(GameAnswerOption option) {
    final String? rawAsset = option.imageAsset?.trim();
    if (rawAsset != null && rawAsset.isNotEmpty) {
      return rawAsset;
    }

    final String slug = _slugify(option.labelEn);
    if (slug.isEmpty) return null;
    return 'assets/images/objects/$slug.png';
  }

  /// Lowercases the label, replaces non-alphanumeric characters with
  /// underscores, collapses consecutive underscores, and trims
  /// leading/trailing underscores.
  static String _slugify(String raw) {
    final String lowered = raw.toLowerCase().trim();
    if (lowered.isEmpty) return '';

    final StringBuffer buffer = StringBuffer();
    for (final int rune in lowered.runes) {
      final bool isAlpha = rune >= 0x61 && rune <= 0x7A; // a-z
      final bool isDigit = rune >= 0x30 && rune <= 0x39; // 0-9
      buffer.write(isAlpha || isDigit ? String.fromCharCode(rune) : '_');
    }

    final String collapsed = buffer.toString().replaceAll(RegExp(r'_+'), '_');
    return collapsed.replaceAll(RegExp(r'^_+|_+$'), '');
  }
}

/// Friendly, attractive fallback shown when no image is available (or the
/// image fails to load).
///
/// The fallback shows a large icon derived from the option's label, plus
/// the label text (unless [showLabel] is false, in which case only the icon
/// is shown), on a warm gradient so it still feels like part of the game.
class _OptionFallback extends StatelessWidget {
  const _OptionFallback({
    required this.option,
    required this.isEnabled,
    this.showLabel = true,
  });

  final GameAnswerOption option;
  final bool isEnabled;

  /// Whether to render the option's English label beneath the icon. The icon
  /// is always rendered.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final IconData icon = _iconFor(option.labelEn);
    final String label = option.labelEn.trim();

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFFE6A8), Color(0xFFFFC93C)],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            icon,
            size: 44,
            color: Colors.white.withValues(alpha: isEnabled ? 1.0 : 0.7),
          ),
          if (showLabel && label.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withValues(alpha: isEnabled ? 1.0 : 0.85),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Maps supported A–Z picture words to a suitable Material icon.
  /// Unknown labels get a generic picture icon.
  static IconData _iconFor(String rawLabel) {
    switch (rawLabel.trim().toLowerCase()) {
      case 'apple':
      case 'mango':
      case 'orange':
      case 'watermelon':
        return Icons.local_florist_rounded;
      case 'grapes':
        return Icons.eco_rounded;
      case 'ball':
        return Icons.sports_soccer_rounded;
      case 'cat':
      case 'dog':
      case 'lion':
      case 'tiger':
      case 'zebra':
        return Icons.pets_rounded;
      case 'elephant':
      case 'rabbit':
        return Icons.cruelty_free_rounded;
      case 'fish':
        return Icons.set_meal_rounded;
      case 'house':
        return Icons.home_rounded;
      case 'ice cream':
        return Icons.icecream_rounded;
      case 'juice':
        return Icons.local_drink_rounded;
      case 'kite':
        return Icons.flight_rounded;
      case 'nest':
        return Icons.nature_rounded;
      case 'penguin':
        return Icons.waves_rounded;
      case 'queen':
        return Icons.workspace_premium_rounded;
      case 'sun':
        return Icons.wb_sunny_rounded;
      case 'umbrella':
        return Icons.umbrella_rounded;
      case 'van':
        return Icons.local_shipping_rounded;
      case 'x-ray':
      case 'xray':
        return Icons.biotech_rounded;
      case 'yogurt':
        return Icons.emoji_food_beverage_rounded;
      default:
        return Icons.image_rounded;
    }
  }
}
