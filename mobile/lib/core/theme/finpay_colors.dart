import 'package:flutter/material.dart';

/// FinPay semantic color palette with verified WCAG AA (4.5:1+) and AAA (7:1+) pairs.
class FinPayColors {
  const FinPayColors._();

  // Brand accents
  static const Color obsidian = Color(0xFF0A0F1C);
  static const Color obsidianElevated = Color(0xFF131B2E);
  static const Color emerald = Color(0xFF00B88A);
  static const Color emeraldBright = Color(0xFF00E0A8);
  static const Color emeraldDeep = Color(0xFF006E52); // >=6.2:1 on white
  static const Color indigo = Color(0xFF3B4FE0); // >=6.1:1 with white text
  static const Color indigoSoft = Color(0xFF8EA0FF);

  // Semantic statuses (brightness-aware helpers below)
  static const Color positive = Color(0xFF006E52); // 6.2:1 on #FFFFFF
  static const Color positiveDark = Color(0xFF2EE6B5);
  static const Color negative = Color(0xFFB91C3B); // 6.5:1 on #FFFFFF
  static const Color negativeDark = Color(0xFFFF7A92);
  static const Color warning = Color(0xFF92400E);
  static const Color warningDark = Color(0xFFFBBF24);

  // Light theme surfaces
  static const Color lightCanvas = Color(0xFFF5F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFEEF2F8);
  static const Color lightBorder = Color(0xFFDCE3EE);
  static const Color lightTextPrimary = Color(0xFF0B1220);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Dark theme surfaces
  static const Color darkCanvas = Color(0xFF070B14);
  static const Color darkSurface = Color(0xFF101726);
  static const Color darkSurfaceMuted = Color(0xFF182238);
  static const Color darkBorder = Color(0xFF24324D);
  static const Color darkTextPrimary = Color(0xFFF4F7FC);
  static const Color darkTextSecondary = Color(0xFFA6B4CC);

  // High-contrast WCAG AAA pairs
  static const Color hcCanvas = Color(0xFF000000);
  static const Color hcSurface = Color(0xFF0C0C0C);
  static const Color hcBorder = Color(0xFFFFFFFF);
  static const Color hcPrimary = Color(0xFF00FFBF);
  static const Color hcText = Color(0xFFFFFFFF);
  static const Color hcSecondaryText = Color(0xFFE5E7EB);
  static const Color hcWarning = Color(0xFFFFEB3B);

  // Category hues for charts & icons
  static const Map<String, Color> categories = <String, Color>{
    'transfer': Color(0xFF3B4FE0),
    'food': Color(0xFFB45309),
    'shopping': Color(0xFFBE185D),
    'bills': Color(0xFF0E7490),
    'travel': Color(0xFF6D28D9),
    'entertainment': Color(0xFFDC2626),
    'health': Color(0xFF047857),
    'salary': Color(0xFF006E52),
    'topup': Color(0xFF006E52),
    'withdrawal': Color(0xFF475569),
    'other': Color(0xFF475569),
  };

  /// Brightness-aware positive/emerald ink ensuring >= 4.5:1 contrast.
  static Color positiveFor(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark ? positiveDark : positive;

  /// Brightness-aware secondary indigo ink ensuring >= 4.5:1 contrast.
  static Color indigoFor(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark ? indigoSoft : indigo;

  /// Returns an ink color guaranteed to have strong contrast against [background].
  static Color onColor(Color background) =>
      background.computeLuminance() > 0.4 ? obsidian : Colors.white;

  /// Ensures a brand/category hue maintains legible contrast against [surface].
  static Color readableAccent(Color accent, ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    if (isDark && accent.computeLuminance() < 0.22) {
      return Color.lerp(accent, Colors.white, 0.45)!;
    }
    if (!isDark && accent.computeLuminance() > 0.32) {
      return Color.lerp(accent, obsidian, 0.42)!;
    }
    return accent;
  }

  static Color forCategory(String category) =>
      categories[category.toLowerCase()] ?? const Color(0xFF475569);

  static Color fromHex(String hex, {Color fallback = emerald}) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }
}
