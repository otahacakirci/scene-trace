import 'package:material_ui/material_ui.dart';

abstract final class SceneColors {
  static const background = Color(0xFF111319);
  static const surface = Color(0xFF1D2026);
  static const surfaceHigh = Color(0xFF272A31);
  static const amber = Color(0xFFFFC174);
  static const amberStrong = Color(0xFFF59E0B);
  static const text = Color(0xFFE1E2EB);
  static const muted = Color(0xFFD8C3AD);
}

ThemeData buildSceneTraceTheme() {
  final colors =
      ColorScheme.fromSeed(
        seedColor: SceneColors.amberStrong,
        brightness: Brightness.dark,
        surface: SceneColors.background,
      ).copyWith(
        primary: SceneColors.amber,
        onPrimary: const Color(0xFF472A00),
        surface: SceneColors.background,
        onSurface: SceneColors.text,
        surfaceContainer: SceneColors.surface,
        surfaceContainerHigh: SceneColors.surfaceHigh,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: SceneColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: SceneColors.background,
      foregroundColor: SceneColors.text,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SceneColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
  );
}
