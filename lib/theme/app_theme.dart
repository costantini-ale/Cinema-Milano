import 'package:flutter/material.dart';

/// Neon palette. Pink leads (text, action), cyan frames (borders, dividers,
/// glow), yellow marks (icons).
abstract final class NeonColors {
  static const pink = Color(0xFFFF6EC7);
  static const cyan = Color(0xFF00FFFF);
  static const yellow = Color(0xFFFFFF33);
  static const void_ = Color(0xFF050505);
  static const card = Color(0xFF121212);
  static const text = Color(0xFFE0E0E0);
}

/// Status colors that stay the same in every theme: special-event badge,
/// saved-favorite heart, showtime version tag, poster placeholder.
@immutable
class CinemaColors extends ThemeExtension<CinemaColors> {
  const CinemaColors({
    required this.eventBadge,
    required this.onBadge,
    required this.favorite,
    required this.versionTag,
    required this.posterPlaceholder,
  });

  static const standard = CinemaColors(
    eventBadge: Colors.orange,
    onBadge: Colors.white,
    favorite: Colors.red,
    versionTag: Colors.blueGrey,
    posterPlaceholder: Color(0xFFE0E0E0), // grey[300]
  );

  final Color eventBadge;
  final Color onBadge;
  final Color favorite;
  final Color versionTag;
  final Color posterPlaceholder;

  @override
  CinemaColors copyWith({
    Color? eventBadge,
    Color? onBadge,
    Color? favorite,
    Color? versionTag,
    Color? posterPlaceholder,
  }) => CinemaColors(
    eventBadge: eventBadge ?? this.eventBadge,
    onBadge: onBadge ?? this.onBadge,
    favorite: favorite ?? this.favorite,
    versionTag: versionTag ?? this.versionTag,
    posterPlaceholder: posterPlaceholder ?? this.posterPlaceholder,
  );

  @override
  CinemaColors lerp(ThemeExtension<CinemaColors>? other, double t) {
    if (other is! CinemaColors) return this;
    return CinemaColors(
      eventBadge: Color.lerp(eventBadge, other.eventBadge, t)!,
      onBadge: Color.lerp(onBadge, other.onBadge, t)!,
      favorite: Color.lerp(favorite, other.favorite, t)!,
      versionTag: Color.lerp(versionTag, other.versionTag, t)!,
      posterPlaceholder: Color.lerp(
        posterPlaceholder,
        other.posterPlaceholder,
        t,
      )!,
    );
  }
}

extension CinemaColorsContext on BuildContext {
  CinemaColors get cinemaColors =>
      Theme.of(this).extension<CinemaColors>() ?? CinemaColors.standard;
}

/// The three ThemeData builders. Light and Dark are stock Material 3 from a
/// blue swatch; Neon is the expressive theme (dark only).
abstract final class AppThemes {
  static ThemeData light() => ThemeData(
    primarySwatch: Colors.blue,
    useMaterial3: true,
    brightness: Brightness.light,
    extensions: const [CinemaColors.standard],
  );

  static ThemeData dark() => ThemeData(
    primarySwatch: Colors.blue,
    useMaterial3: true,
    brightness: Brightness.dark,
    extensions: const [CinemaColors.standard],
  );

  static ThemeData neon() => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: NeonColors.void_,
    primaryColor: NeonColors.pink,
    colorScheme: const ColorScheme.dark(
      primary: NeonColors.pink,
      secondary: NeonColors.yellow,
      tertiary: NeonColors.cyan,
      surface: NeonColors.void_,
      onPrimary: Colors.black,
      onSecondary: Colors.black,
      onSurface: NeonColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: NeonColors.void_,
      foregroundColor: NeonColors.pink,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: NeonColors.pink,
        fontSize: 24,
        fontWeight: FontWeight.bold,
        fontFamily: 'Courier',
        letterSpacing: 1.5,
      ),
      iconTheme: IconThemeData(color: NeonColors.yellow),
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        color: NeonColors.pink,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
      headlineMedium: TextStyle(
        color: NeonColors.yellow,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: TextStyle(color: NeonColors.text),
      bodyMedium: TextStyle(color: NeonColors.text),
    ),
    dividerTheme: const DividerThemeData(
      color: NeonColors.cyan,
      thickness: 1.5,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: NeonColors.pink,
        shadowColor: NeonColors.pink,
        elevation: 5,
        side: const BorderSide(color: NeonColors.pink, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: NeonColors.cyan,
        side: const BorderSide(color: NeonColors.cyan, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    iconTheme: const IconThemeData(color: NeonColors.yellow, size: 26),
    // Cyan is glow: press feedback on icon buttons (e.g. the Letterboxd decal,
    // which must stay unrecolored) glows cyan.
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.pressed)
              ? NeonColors.cyan.withValues(alpha: 0.2)
              : states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.focused)
              ? NeonColors.cyan.withValues(alpha: 0.1)
              : null,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: NeonColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: NeonColors.cyan, width: 1),
      ),
      elevation: 4,
      shadowColor: NeonColors.cyan.withOpacity(0.4),
    ),
    chipTheme: ChipThemeData(
      side: const BorderSide(color: NeonColors.cyan, width: 1),
      elevation: 3,
      shadowColor: NeonColors.cyan.withOpacity(0.4),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(
          BorderSide(color: NeonColors.cyan, width: 1),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? NeonColors.pink
              : NeonColors.cyan,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? NeonColors.pink.withOpacity(0.15)
              : Colors.transparent,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      actionTextColor: NeonColors.pink,
      backgroundColor: NeonColors.card,
      contentTextStyle: const TextStyle(color: NeonColors.text),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: NeonColors.cyan, width: 1),
      ),
    ),
    useMaterial3: true,
    extensions: const [CinemaColors.standard],
  );
}
