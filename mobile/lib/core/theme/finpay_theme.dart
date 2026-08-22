import 'package:flutter/material.dart';
import 'finpay_colors.dart';
import 'finpay_typography.dart';

/// Builds Light, Dark, and WCAG AAA High-Contrast themes for FinPay.
class FinPayTheme {
  const FinPayTheme._();

  static ThemeData light({bool largeTargets = false}) {
    const scheme = ColorScheme.light(
      primary: FinPayColors.emeraldDeep,
      onPrimary: Colors.white,
      secondary: FinPayColors.indigo,
      onSecondary: Colors.white,
      surface: FinPayColors.lightSurface,
      onSurface: FinPayColors.lightTextPrimary,
      surfaceContainerHighest: FinPayColors.lightSurfaceMuted,
      error: FinPayColors.negative,
      onError: Colors.white,
      outline: FinPayColors.lightBorder,
    );

    return _build(
      scheme: scheme,
      scaffold: FinPayColors.lightCanvas,
      textPrimary: FinPayColors.lightTextPrimary,
      textSecondary: FinPayColors.lightTextSecondary,
      borderWidth: 1,
      largeTargets: largeTargets,
    );
  }

  static ThemeData dark({bool largeTargets = false}) {
    const scheme = ColorScheme.dark(
      primary: FinPayColors.emeraldBright,
      onPrimary: FinPayColors.obsidian,
      secondary: FinPayColors.indigoSoft,
      onSecondary: FinPayColors.obsidian,
      surface: FinPayColors.darkSurface,
      onSurface: FinPayColors.darkTextPrimary,
      surfaceContainerHighest: FinPayColors.darkSurfaceMuted,
      error: FinPayColors.negativeDark,
      onError: FinPayColors.obsidian,
      outline: FinPayColors.darkBorder,
    );

    return _build(
      scheme: scheme,
      scaffold: FinPayColors.darkCanvas,
      textPrimary: FinPayColors.darkTextPrimary,
      textSecondary: FinPayColors.darkTextSecondary,
      borderWidth: 1,
      largeTargets: largeTargets,
    );
  }

  /// Dedicated WCAG AAA (7:1+ contrast) mode for low-vision personas.
  static ThemeData highContrast({bool largeTargets = true}) {
    const scheme = ColorScheme.dark(
      primary: FinPayColors.hcPrimary,
      onPrimary: Colors.black,
      secondary: FinPayColors.hcWarning,
      onSecondary: Colors.black,
      surface: FinPayColors.hcSurface,
      onSurface: FinPayColors.hcText,
      surfaceContainerHighest: Color(0xFF1A1A1A),
      error: Color(0xFFFF6E6E),
      onError: Colors.black,
      outline: FinPayColors.hcBorder,
    );

    return _build(
      scheme: scheme,
      scaffold: FinPayColors.hcCanvas,
      textPrimary: FinPayColors.hcText,
      textSecondary: FinPayColors.hcSecondaryText,
      borderWidth: 2,
      largeTargets: largeTargets,
    );
  }

  static ThemeData _build({
    required ColorScheme scheme,
    required Color scaffold,
    required Color textPrimary,
    required Color textSecondary,
    required double borderWidth,
    required bool largeTargets,
  }) {
    final minHeight = largeTargets ? 56.0 : 48.0;
    final textTheme = FinPayTypography.buildTextTheme(textPrimary, textSecondary);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: scheme.outline, width: borderWidth),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size(minHeight, minHeight),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: Size(minHeight, minHeight),
          side: BorderSide(color: scheme.outline, width: borderWidth),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline, width: borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline, thickness: borderWidth == 2 ? 1.5 : 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
