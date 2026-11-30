import 'package:material_ui/material_ui.dart';

abstract final class ClubColors {
  static const paper = Color(0xFFFBF5EC);
  static const ink = Color(0xFF28231E);
  static const muted = Color(0xFF655950);
  static const accent = Color(0xFFA43D2A);
  static const accentSoft = Color(0xFFF5DBCA);
  static const surface = Color(0xFFFFFCF7);
  static const line = Color(0xFFEADCCD);
  static const green = Color(0xFF2F5A47);
}

ThemeData clubTheme() {
  final colors =
      ColorScheme.fromSeed(
        seedColor: ClubColors.accent,
        brightness: Brightness.light,
      ).copyWith(
        primary: ClubColors.accent,
        onPrimary: Colors.white,
        surface: ClubColors.surface,
        onSurface: ClubColors.ink,
        onSurfaceVariant: ClubColors.muted,
        outlineVariant: ClubColors.line,
      );
  final theme = ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: ClubColors.paper,
  );
  return theme.copyWith(
    textTheme: theme.textTheme.copyWith(
      displaySmall: const TextStyle(
        fontFamily: 'Lora',
        fontSize: 38,
        height: 1.12,
        letterSpacing: -1.1,
        color: ClubColors.ink,
      ),
      headlineMedium: const TextStyle(
        fontFamily: 'Lora',
        fontSize: 30,
        height: 1.12,
        letterSpacing: -0.7,
        color: ClubColors.ink,
      ),
      headlineSmall: const TextStyle(
        fontFamily: 'Lora',
        fontSize: 24,
        height: 1.2,
        letterSpacing: -0.35,
        color: ClubColors.ink,
      ),
      bodyLarge: const TextStyle(
        color: ClubColors.ink,
        fontSize: 16,
        height: 1.45,
      ),
      bodyMedium: const TextStyle(
        color: ClubColors.muted,
        fontSize: 14,
        height: 1.4,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ClubColors.paper,
      foregroundColor: ClubColors.ink,
      scrolledUnderElevation: 0,
    ),
  );
}
