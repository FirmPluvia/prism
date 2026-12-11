import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

class PrismColors {
  static const Color obsidianBg = Color(0xFF0B0E14);
  static const Color obsidianSurface = Color(0xFF131823);
  static const Color obsidianCard = Color(0xFF1A2130);
  static const Color obsidianBorder = Color(0xFF283247);

  static const Color indigoAccent = Color(0xFF2563EB);
  static const Color cyanAccent = Color(0xFF0891B2);
  static const Color emeraldAccent = Color(0xFF10B981);
  static const Color amberAccent = Color(0xFFF59E0B);
  static const Color roseAccent = Color(0xFFF43F5E);
  static const Color pinkAccent = Color(0xFFEC4899);

  static const Color lightBg = Color(0xFFF3F5F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightInputFill = Color(0xFFF8FAFC);
  static const Color lightBorder = Color(0xFFE6ECF4);
  static const Color lightDivider = Color(0xFFEDF2F7);
}

class PrismTheme {
  static pui.ThemeData prismUi({required bool isDark}) {
    return pui.ThemeData(
      colorScheme: pui.ColorScheme.fromSeed(
        seedColor: PrismColors.indigoAccent,
        brightness: isDark ? Brightness.dark : Brightness.light,
        style: pui.ColorStyle.vivid,
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: PrismColors.indigoAccent,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFDBEAFE),
      onPrimaryContainer: Color(0xFF1E3A8A),
      secondary: PrismColors.cyanAccent,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFCFFAFE),
      onSecondaryContainer: Color(0xFF164E63),
      tertiary: PrismColors.emeraldAccent,
      surface: PrismColors.lightSurface,
      onSurface: Color(0xFF0F172A),
      surfaceContainerHighest: Color(0xFFF1F5F9),
      onSurfaceVariant: Color(0xFF64748B),
      outline: PrismColors.lightBorder,
      outlineVariant: PrismColors.lightDivider,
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
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: PrismColors.lightCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: PrismColors.lightBorder, width: 0.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFDDE5EF)),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PrismColors.lightInputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDDE5EF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDDE5EF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: PrismColors.indigoAccent,
            width: 1.5,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: PrismColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: PrismColors.indigoAccent.withValues(alpha: 0.11),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? PrismColors.indigoAccent
                : const Color(0xFF64748B),
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: PrismColors.lightSurface,
        indicatorColor: PrismColors.indigoAccent.withValues(alpha: 0.11),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: PrismColors.lightSurface,
        selectedColor: PrismColors.indigoAccent.withValues(alpha: 0.11),
        side: const BorderSide(color: PrismColors.lightBorder),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: PrismColors.indigoAccent,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: PrismColors.lightDivider,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: PrismColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: PrismColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: Color(0xFF6366F1),
      onPrimary: Colors.white,
      secondary: Color(0xFF22D3EE),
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
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFFF1F5F9),
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: PrismColors.obsidianCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: PrismColors.obsidianBorder, width: 0.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PrismColors.obsidianSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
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
            color: Color(0xFF22D3EE),
            width: 1.5,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        indicatorColor: const Color(0xFF6366F1).withValues(alpha: 0.24),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        indicatorColor: const Color(0xFF6366F1).withValues(alpha: 0.24),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        selectedColor: const Color(0xFF6366F1).withValues(alpha: 0.25),
        side: const BorderSide(color: PrismColors.obsidianBorder),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: PrismColors.obsidianBorder,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PrismColors.obsidianCard,
        contentTextStyle: const TextStyle(color: Color(0xFFF1F5F9)),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: PrismColors.obsidianBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: PrismColors.obsidianSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
