/// The app's colour system: three pastel tones, blue, green and yellow.
///
/// Every tone is a triple - a pastel [Tone.container] to fill a surface with,
/// the dark [Tone.onContainer] ink that sits on it, and a stronger
/// [Tone.accent] for marks such as the level ring. The pastel containers are
/// what makes the app look light and cheerful; the ink is what keeps it
/// readable.
///
/// The hues keep their meaning wherever they stand for state:
///
///   blue   water, and the brand (it is called blue-node)
///   green  fine: device online, plenty of water
///   yellow attention: device offline, level running low, frost
///
/// The same pastels also tint sections purely for colour - the "Nádrž" section
/// is yellow without anything being wrong. That is safe only because state is
/// never carried by colour alone: it is always a StatusChip with an icon and a
/// word. Keep it that way.
///
/// Chrome - app bar, buttons, navigation - still comes from
/// ColorScheme.fromSeed() for a tonally consistent scheme, with its container
/// roles replaced by the three tones so the pastels reach every screen:
/// primaryContainer is blue, secondaryContainer green, tertiaryContainer
/// yellow.
///
/// Measured WCAG contrast (2026-11-21):
///
///                         light   dark
///   ink on container      9.3     9.7    blue
///                         8.1    10.3    yellow
///                         6.9     9.4    green
///   blue accent on ring   4.2     7.1    (target >= 3:1 for a graphic)
///   blue accent on blue   3.7     5.5    (the LevelBar)
///   container
///
/// Ink on a container stays above 6.9:1 in both modes, and above 7:1 on the
/// softer section tint ([Tone.soft]). One measured limit still shapes the
/// design: **the light yellow and green accents reach only 1.4-2.3:1 on
/// their own containers**. They are kept for symmetry but must never carry
/// meaning - use the container with its ink, as StatusChip does.
///
/// Where a hue has to carry data - the line of a history chart, a selected
/// chip - [Tone.markOn] and [Tone.selected] derive a colour from the tone that
/// is measured against its surface when it is used: the accent, darkened
/// towards the ink only as far as 3.5:1 needs (light yellow, green, ice and
/// heat lines), and a container deepened towards the accent only as far as the
/// ink keeps 4.5:1 on it.
///
/// Two more tones exist only for the temperature badge's frost and heat looks
/// ([BlueNodeColors.ice], [BlueNodeColors.heat]). Their ink on their container
/// is 7.8-8.2:1 in both modes. Their accents - sparkles, sun rays, glow - are
/// pure decoration; the badge's shapes and its semantics label carry the
/// meaning.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The seed the Material scheme is derived from: the water blue.
const _seed = Color(0xFF3478CC);

/// One pastel hue as a surface, the ink on it, and a mark colour.
@immutable
class Tone {
  const Tone({
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  /// A tone built from the scheme's error roles, for the one place an error
  /// needs a badge rather than a chip.
  Tone.error(ColorScheme scheme)
    : accent = scheme.error,
      container = scheme.errorContainer,
      onContainer = scheme.onErrorContainer;

  /// For marks - the ring, a progress bar. Not for text.
  final Color accent;

  /// The pastel itself: card and chip backgrounds.
  final Color container;

  /// Text and icons on [container].
  final Color onContainer;

  /// A lighter wash of [container] for sections that should sit behind the
  /// main card rather than compete with it. [onContainer] stays readable on it.
  Color soft(Color surface) => Color.lerp(surface, container, 0.6)!;

  /// A mark in this hue that stands out on [surface]: the accent where it
  /// reaches [minContrast] there, else the accent moved towards the ink just
  /// far enough. For lines that carry data, which the light accents alone
  /// are too faint for (see the library comment).
  Color markOn(Color surface, {double minContrast = 3.5}) {
    for (var t = 0.0; t < 1; t += 0.05) {
      final mark = Color.lerp(accent, onContainer, t)!;
      if (contrastRatio(mark, surface) >= minContrast) return mark;
    }
    return onContainer;
  }

  /// The container deepened towards the accent - up to 30 % of the way, and
  /// only as far as [onContainer] keeps 4.5:1 on it: a selected chip, which
  /// has to stand out from the plain ones around it in its own hue.
  Color get selected {
    for (var t = 0.3; t > 0; t -= 0.05) {
      final fill = Color.lerp(container, accent, t)!;
      if (contrastRatio(onContainer, fill) >= 4.5) return fill;
    }
    return container;
  }

  static Tone lerp(Tone a, Tone b, double t) => Tone(
    accent: Color.lerp(a.accent, b.accent, t)!,
    container: Color.lerp(a.container, b.container, t)!,
    onContainer: Color.lerp(a.onContainer, b.onContainer, t)!,
  );
}

/// The three tones, the two temperature looks and the app's surfaces, carried
/// on the theme so widgets never hardcode a colour.
@immutable
class BlueNodeColors extends ThemeExtension<BlueNodeColors> {
  const BlueNodeColors({
    required this.blue,
    required this.green,
    required this.yellow,
    required this.ice,
    required this.heat,
    required this.ringTrack,
    required this.background,
    required this.card,
  });

  final Tone blue;
  final Tone green;
  final Tone yellow;

  /// The temperature badge at or below the frost mark: an icy disc with
  /// twinkling sparkles. Decoration only - see the library comment.
  final Tone ice;

  /// The temperature badge at or above the heat mark: a sun with turning rays
  /// and a glow. Decoration only - see the library comment.
  final Tone heat;

  /// The empty part of the level ring, chosen against [Tone.accent] of [blue]
  /// rather than derived, so the filled arc keeps its 3:1.
  final Color ringTrack;

  /// The page behind everything, and the plain cards on it.
  final Color background;
  final Color card;

  // What the hues mean, so callers say what they show rather than which hue.

  /// The water: level ring, level bar, the app's own badges.
  Tone get water => blue;

  /// Fine: device online, plenty of water.
  Tone get good => green;

  /// Worth a look: device offline, level running low, frost.
  Tone get warning => yellow;

  static const light = BlueNodeColors(
    blue: Tone(
      accent: Color(0xFF3478CC),
      container: Color(0xFFDCEBFF),
      onContainer: Color(0xFF123B6B),
    ),
    green: Tone(
      accent: Color(0xFF4FAE6E),
      container: Color(0xFFD9F2E0),
      onContainer: Color(0xFF1D5A33),
    ),
    yellow: Tone(
      accent: Color(0xFFF2C94C),
      container: Color(0xFFFFF3C4),
      onContainer: Color(0xFF5E4500),
    ),
    ice: Tone(
      accent: Color(0xFF5AA9E6),
      container: Color(0xFFF2FAFF),
      onContainer: Color(0xFF1B4F7A),
    ),
    heat: Tone(
      accent: Color(0xFFFF8A3D),
      container: Color(0xFFFFD8A8),
      onContainer: Color(0xFF6B2E00),
    ),
    ringTrack: Color(0xFFF2F7FF),
    background: Color(0xFFF7F8FC),
    card: Color(0xFFFFFFFF),
  );

  /// The same hues, deepened and muted for the dark surface, with light ink:
  /// recognisably the same app, without pastel glare at night.
  static const dark = BlueNodeColors(
    blue: Tone(
      accent: Color(0xFF78AEEF),
      container: Color(0xFF1F3352),
      onContainer: Color(0xFFCFE3FF),
    ),
    green: Tone(
      accent: Color(0xFF7CCB94),
      container: Color(0xFF1C3A27),
      onContainer: Color(0xFFBFEACB),
    ),
    yellow: Tone(
      accent: Color(0xFFE8C25A),
      container: Color(0xFF3A3217),
      onContainer: Color(0xFFFBE7A1),
    ),
    ice: Tone(
      accent: Color(0xFFA9D8FF),
      container: Color(0xFF2B4A6B),
      onContainer: Color(0xFFDFF1FF),
    ),
    heat: Tone(
      accent: Color(0xFFFF9A55),
      container: Color(0xFF5A3216),
      onContainer: Color(0xFFFFD7B0),
    ),
    ringTrack: Color(0xFF14202F),
    background: Color(0xFF121418),
    card: Color(0xFF1B1E24),
  );

  @override
  BlueNodeColors copyWith({
    Tone? blue,
    Tone? green,
    Tone? yellow,
    Tone? ice,
    Tone? heat,
    Color? ringTrack,
    Color? background,
    Color? card,
  }) {
    return BlueNodeColors(
      blue: blue ?? this.blue,
      green: green ?? this.green,
      yellow: yellow ?? this.yellow,
      ice: ice ?? this.ice,
      heat: heat ?? this.heat,
      ringTrack: ringTrack ?? this.ringTrack,
      background: background ?? this.background,
      card: card ?? this.card,
    );
  }

  @override
  BlueNodeColors lerp(BlueNodeColors? other, double t) {
    if (other == null) return this;
    return BlueNodeColors(
      blue: Tone.lerp(blue, other.blue, t),
      green: Tone.lerp(green, other.green, t),
      yellow: Tone.lerp(yellow, other.yellow, t),
      ice: Tone.lerp(ice, other.ice, t),
      heat: Tone.lerp(heat, other.heat, t),
      ringTrack: Color.lerp(ringTrack, other.ringTrack, t)!,
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
    );
  }
}

ThemeData _theme(Brightness brightness, BlueNodeColors colors) {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness)
      .copyWith(
        primaryContainer: colors.blue.container,
        onPrimaryContainer: colors.blue.onContainer,
        secondaryContainer: colors.green.container,
        onSecondaryContainer: colors.green.onContainer,
        tertiaryContainer: colors.yellow.container,
        onTertiaryContainer: colors.yellow.onContainer,
        surface: colors.background,
        surfaceContainerLow: colors.card,
      );

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Nunito',
    scaffoldBackgroundColor: colors.background,
    extensions: [colors],
    appBarTheme: AppBarTheme(
      backgroundColor: colors.background,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Nunito',
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colors.card,
      surfaceTintColor: Colors.transparent,
      // Soft and round, without an outline: on the tinted background a white
      // card already stands out, and a border would make it look boxed in.
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    // The main action in yellow: the brightest, friendliest thing on the page.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.yellow.container,
      foregroundColor: colors.yellow.onContainer,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      extendedTextStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: colors.blue.container,
      // The selected icon would otherwise take onSecondaryContainer - green
      // ink on the blue pill.
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.blue.onContainer
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      helperMaxLines: 2,
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
  );
}

ThemeData get lightTheme => _theme(Brightness.light, BlueNodeColors.light);
ThemeData get darkTheme => _theme(Brightness.dark, BlueNodeColors.dark);

extension BlueNodeTheme on BuildContext {
  /// The tones and surfaces for the current brightness.
  BlueNodeColors get colors => Theme.of(this).extension<BlueNodeColors>()!;
}

/// The WCAG contrast ratio of two colours, 1 to 21.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
