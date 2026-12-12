import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import '../storage/vault_storage.dart';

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

  static const Color cloudSodaBg = Color(0xFFF4FAFF);
  static const Color cloudSodaInputFill = Color(0xFFF8FCFF);
  static const Color cloudSodaBorder = Color(0xFFD6EAFF);
  static const Color cloudSodaDivider = Color(0xFFE6F1FC);
  static const Color cloudSodaSky = Color(0xFF5AAFE8);
  static const Color cloudSodaPink = Color(0xFFFF9EBB);
}

class PrismTheme {
  static const List<({int value, String label})> presetSeedColors = [
    (value: 0xFF2563EB, label: '棱镜蓝'),
    (value: 0xFF5AAFE8, label: '云朵蓝'),
    (value: 0xFF0891B2, label: '冰川青'),
    (value: 0xFF7C3AED, label: '极光紫'),
    (value: 0xFF059669, label: '翡翠绿'),
    (value: 0xFFD97706, label: '琥珀金'),
    (value: 0xFFE11D48, label: '曜石红'),
    (value: 0xFF475569, label: '钛空灰'),
  ];

  static pui.ColorStyle toPuiColorStyle(ColorStylePreference style) =>
      switch (style) {
        ColorStylePreference.vivid => pui.ColorStyle.vivid,
        ColorStylePreference.tinted => pui.ColorStyle.tinted,
        ColorStylePreference.soft => pui.ColorStyle.soft,
        ColorStylePreference.monochrome => pui.ColorStyle.monochrome,
      };

  static SystemUiOverlayStyle overlayStyle({required bool isDark}) {
    final iconBrightness = isDark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: iconBrightness,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static pui.ThemeData prismUi({
    required bool isDark,
    int primaryColorValue = 0xFF2563EB,
    ColorStylePreference colorStyle = ColorStylePreference.vivid,
    bool pureBlack = false,
  }) {
    final baseScheme = pui.ColorScheme.fromSeed(
      seedColor: Color(primaryColorValue),
      brightness: isDark ? Brightness.dark : Brightness.light,
      style: toPuiColorStyle(colorStyle),
    );
    return pui.ThemeData(
      colorScheme: baseScheme.toPureBlack(pureBlack),
    );
  }

  static ThemeData light({
    int primaryColorValue = 0xFF2563EB,
    ColorStylePreference colorStyle = ColorStylePreference.vivid,
    ThemePresetPreference themePreset = ThemePresetPreference.minimalDefault,
  }) {
    final isCinnamoroll = themePreset == ThemePresetPreference.cinnamoroll;
    final puiScheme = pui.ColorScheme.fromSeed(
      seedColor: Color(primaryColorValue),
      brightness: Brightness.light,
      style: toPuiColorStyle(colorStyle),
    );
    final useCleanWhite = colorStyle == ColorStylePreference.vivid;
    final scaffoldBg = isCinnamoroll
        ? PrismColors.cloudSodaBg
        : (useCleanWhite ? PrismColors.lightBg : puiScheme.surfaceContainerLow);
    final surfaceColor = isCinnamoroll || useCleanWhite
        ? PrismColors.lightSurface
        : puiScheme.surfaceContainerLowest;
    final cardColor = isCinnamoroll || useCleanWhite
        ? PrismColors.lightCard
        : puiScheme.surfaceContainerLowest;
    final inputFill = isCinnamoroll
        ? PrismColors.cloudSodaInputFill
        : (useCleanWhite
            ? PrismColors.lightInputFill
            : puiScheme.surfaceContainerHigh.withValues(alpha: 0.45));
    final borderColor = isCinnamoroll
        ? PrismColors.cloudSodaBorder
        : (useCleanWhite
            ? PrismColors.lightBorder
            : puiScheme.outlineVariant.withValues(alpha: 0.85));
    final dividerColor = isCinnamoroll
        ? PrismColors.cloudSodaDivider
        : (useCleanWhite
            ? PrismColors.lightDivider
            : puiScheme.outlineVariant.withValues(alpha: 0.6));

    final scheme = ColorScheme.light(
      primary: puiScheme.primary,
      onPrimary: puiScheme.onPrimary,
      primaryContainer: puiScheme.primaryContainer,
      onPrimaryContainer: puiScheme.onPrimaryContainer,
      secondary: isCinnamoroll ? PrismColors.cloudSodaPink : puiScheme.secondary,
      onSecondary: isCinnamoroll ? Colors.white : puiScheme.onSecondary,
      secondaryContainer: puiScheme.secondaryContainer,
      onSecondaryContainer: puiScheme.onSecondaryContainer,
      tertiary: puiScheme.tertiary,
      surface: surfaceColor,
      onSurface: const Color(0xFF0F172A),
      surfaceContainerHighest: puiScheme.surfaceContainerHighest,
      onSurfaceVariant: const Color(0xFF64748B),
      outline: borderColor,
      outlineVariant: dividerColor,
      error: PrismColors.roseAccent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF0F172A),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: overlayStyle(isDark: false),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(isCinnamoroll ? 26 : 22),
          side: BorderSide(color: borderColor, width: 0.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(isCinnamoroll ? 16 : 14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: borderColor),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: scheme.primary,
            width: 1.5,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? scheme.primary : const Color(0xFF64748B),
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceColor,
        selectedColor: scheme.primary.withValues(alpha: 0.14),
        showCheckmark: false,
        checkmarkColor: scheme.primary,
        side: BorderSide(color: borderColor),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: dividerColor,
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
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  static ThemeData dark({
    int primaryColorValue = 0xFF2563EB,
    ColorStylePreference colorStyle = ColorStylePreference.vivid,
    bool pureBlack = false,
    ThemePresetPreference themePreset = ThemePresetPreference.minimalDefault,
  }) {
    final isCinnamoroll = themePreset == ThemePresetPreference.cinnamoroll;
    final puiScheme = pui.ColorScheme.fromSeed(
      seedColor: Color(primaryColorValue),
      brightness: Brightness.dark,
      style: toPuiColorStyle(colorStyle),
    ).toPureBlack(pureBlack);

    final bgColor = pureBlack
        ? Colors.black
        : (colorStyle == ColorStylePreference.vivid
            ? PrismColors.obsidianBg
            : puiScheme.surface);
    final surfaceColor = pureBlack
        ? const Color(0xFF06080C)
        : (colorStyle == ColorStylePreference.vivid
            ? PrismColors.obsidianSurface
            : puiScheme.surfaceContainerLow);
    final cardColor = pureBlack
        ? const Color(0xFF0B0E14)
        : (colorStyle == ColorStylePreference.vivid
            ? PrismColors.obsidianCard
            : puiScheme.surfaceContainer);
    final borderColor = pureBlack
        ? const Color(0xFF1D2432)
        : (colorStyle == ColorStylePreference.vivid
            ? PrismColors.obsidianBorder
            : puiScheme.outlineVariant);

    final scheme = ColorScheme.dark(
      primary: puiScheme.primary,
      onPrimary: puiScheme.onPrimary,
      primaryContainer: puiScheme.primaryContainer,
      onPrimaryContainer: puiScheme.onPrimaryContainer,
      secondary: isCinnamoroll ? PrismColors.cloudSodaPink : puiScheme.secondary,
      onSecondary: puiScheme.onSecondary,
      secondaryContainer: puiScheme.secondaryContainer,
      onSecondaryContainer: puiScheme.onSecondaryContainer,
      tertiary: puiScheme.tertiary,
      surface: surfaceColor,
      onSurface: const Color(0xFFF1F5F9),
      surfaceContainerHighest: cardColor,
      onSurfaceVariant: const Color(0xFF94A3B8),
      outline: borderColor,
      outlineVariant: pureBlack
          ? const Color(0xFF151B26)
          : const Color(0xFF1E2638),
      error: PrismColors.roseAccent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgColor,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFFF1F5F9),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: overlayStyle(isDark: true),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: Color(0xFFF1F5F9),
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor, width: 0.8),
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
          side: BorderSide(color: borderColor),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: scheme.primary,
            width: 1.5,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.24),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.24),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceColor,
        selectedColor: scheme.primary.withValues(alpha: 0.25),
        showCheckmark: false,
        checkmarkColor: scheme.primary,
        side: BorderSide(color: borderColor),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: cardColor,
        contentTextStyle: const TextStyle(color: Color(0xFFF1F5F9)),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
