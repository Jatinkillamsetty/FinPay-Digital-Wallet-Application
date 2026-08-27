import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finpay_wallet/domain/models/accessibility_preferences.dart';
import 'package:finpay_wallet/domain/use_cases/apply_persona_preset_use_case.dart';

void main() {
  const useCase = ApplyPersonaPresetUseCase();

  test('Low Vision persona enables WCAG AAA high contrast, 1.25x scale, and 56dp targets', () {
    final result = useCase(const AccessibilityPreferences(), AccessibilityPersona.lowVision);
    expect(result.highContrast, isTrue);
    expect(result.reducedMotion, isTrue);
    expect(result.textScale, greaterThanOrEqualTo(1.2));
    expect(result.minTouchTarget, 56.0);
    expect(result.themeMode, ThemeMode.dark);
  });

  test('Motor Friendly persona enables large touch targets and simplified flow', () {
    final result = useCase(const AccessibilityPreferences(), AccessibilityPersona.motorFriendly);
    expect(result.largeTouchTargets, isTrue);
    expect(result.simplifiedMode, isTrue);
    expect(result.animationDuration(const Duration(milliseconds: 300)), Duration.zero);
  });

  test('Standard persona restores balanced defaults', () {
    final lv = useCase(const AccessibilityPreferences(), AccessibilityPersona.lowVision);
    final standard = useCase(lv, AccessibilityPersona.standard);
    expect(standard.highContrast, isFalse);
    expect(standard.textScale, 1.0);
    expect(standard.minTouchTarget, 48.0);
  });
}
