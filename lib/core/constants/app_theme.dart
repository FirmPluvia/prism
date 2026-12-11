import 'package:material_ui/material_ui.dart';

class PrismColors {
  static const Color obsidianBg = Color(0xFF0B0E14);
  static const Color obsidianSurface = Color(0xFF131823);
  static const Color obsidianCard = Color(0xFF1A2130);
  static const Color obsidianBorder = Color(0xFF283247);

  static const Color indigoAccent = Color(0xFF6366F1);
  static const Color cyanAccent = Color(0xFF22D3EE);
  static const Color emeraldAccent = Color(0xFF10B981);
  static const Color amberAccent = Color(0xFFF59E0B);
  static const Color roseAccent = Color(0xFFF43F5E);
  static const Color pinkAccent = Color(0xFFF472B6);

  static const Color lightBg = Color(0xFFF5F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
}

class PrismTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: PrismColors.indigoAccent,
      onPrimary: Colors.white,
      secondary: PrismColors.cyanAccent,
      onSecondary: Color(0xFF06212A),
      tertiary: PrismColors.emeraldAccent,
      surface: PrismColors.obsidianSurface,
      onSurface: Color(0xFFF1F5F9),
      surfaceContainerHighest: PrismColors.obsidianCard,
      onSurfaceVariant: Color(0xFF94A3B8),
      outline: PrismColors.obsidianBorder,
      outlineVariant: Color(0xFF1E2638),
      error: PrismColors.roseAccent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: PrismColors.obsidianBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: PrismColors.obsidianBg,
        foregroundColor: Color(0xFFF1F5F9),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: PrismColors.obsidianCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: PrismColors.obsidianBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PrismColors.obsidianSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: PrismColors.obsidianBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: PrismColors.obsidianBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: PrismColors.cyanAccent,
            width: 1.6,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        indicatorColor: PrismColors.indigoAccent.withValues(alpha: 0.24),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        indicatorColor: PrismColors.indigoAccent.withValues(alpha: 0.24),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        selectedColor: PrismColors.indigoAccent.withValues(alpha: 0.25),
        side: const BorderSide(color: PrismColors.obsidianBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: PrismColors.obsidianBorder,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: PrismColors.obsidianCard,
        contentTextStyle: const TextStyle(color: Color(0xFFF1F5F9)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: PrismColors.obsidianBorder),
        ),
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: PrismColors.indigoAccent,
      onPrimary: Colors.white,
      secondary: Color(0xFF0891B2),
      onSecondary: Colors.white,
      tertiary: PrismColors.emeraldAccent,
      surface: PrismColors.lightSurface,
      onSurface: Color(0xFF0F172A),
      surfaceContainerHighest: Color(0xFFF1F5F9),
      onSurfaceVariant: Color(0xFF475569),
      outline: PrismColors.lightBorder,
      outlineVariant: Color(0xFFE2E8F0),
      error: PrismColors.roseAccent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: PrismColors.lightBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: PrismColors.lightBg,
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: PrismColors.lightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: PrismColors.lightBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PrismColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: PrismColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: PrismColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: PrismColors.indigoAccent,
            width: 1.6,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: PrismColors.lightSurface,
        indicatorColor: PrismColors.indigoAccent.withValues(alpha: 0.14),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: PrismColors.lightSurface,
        indicatorColor: PrismColors.indigoAccent.withValues(alpha: 0.14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: PrismColors.lightSurface,
        selectedColor: PrismColors.indigoAccent.withValues(alpha: 0.14),
        side: const BorderSide(color: PrismColors.lightBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: PrismColors.lightBorder,
        thickness: 1,
      ),
    );
  }
}
