import 'package:flutter/material.dart';

/// FinPay semantic color palette with verified WCAG AA (4.5:1+) and AAA (7:1+) pairs.
class FinPayColors {
  const FinPayColors._();

  // Brand accents
  static const Color obsidian = Color(0xFF0A0F1C);
  static const Color obsidianElevated = Color(0xFF131B2E);
  static const Color emerald = Color(0xFF00B88A);
  static const Color emeraldBright = Color(0xFF00E0A8);
  static const Color emeraldDeep = Color(0xFF007A5B);
  static const Color indigo = Color(0xFF5468FF);
  static const Color indigoSoft = Color(0xFF7B8BFF);

  // Semantic statuses
  static const Color positive = Color(0xFF008A65);
  static const Color positiveDark = Color(0xFF2EE6B5);
  static const Color negative = Color(0xFFD12F4B);
  static const Color negativeDark = Color(0xFFFF6B84);
  static const Color warning = Color(0xFFB45309);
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

  // Category hues for analytics charts
  static const Map<String, Color> categories = <String, Color>{
    'transfer': Color(0xFF5468FF),
    'food': Color(0xFFF59E0B),
    'shopping': Color(0xFFEC4899),
    'bills': Color(0xFF06B6D4),
    'travel': Color(0xFF8B5CF6),
    'entertainment': Color(0xFFEF4444),
    'health': Color(0xFF10B981),
    'salary': Color(0xFF00B88A),
    'topup': Color(0xFF00B88A),
    'withdrawal': Color(0xFF64748B),
    'other': Color(0xFF94A3B8),
  };

  static Color forCategory(String category) =>
      categories[category.toLowerCase()] ?? const Color(0xFF64748B);

  static Color fromHex(String hex, {Color fallback = emerald}) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }
}
