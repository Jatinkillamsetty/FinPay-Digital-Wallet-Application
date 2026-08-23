import 'package:flutter/material.dart';
import '../models/accessibility_preferences.dart';

/// Maps diverse user personas to cohesive WCAG 2.1 AA/AAA configurations.
class ApplyPersonaPresetUseCase {
  const ApplyPersonaPresetUseCase();

  AccessibilityPreferences call(
    AccessibilityPreferences current,
    AccessibilityPersona persona,
  ) =>
      switch (persona) {
        AccessibilityPersona.standard => current.copyWith(
            persona: persona,
            highContrast: false,
            reducedMotion: false,
            textScale: 1.0,
            largeTouchTargets: false,
            simplifiedMode: false,
            verboseScreenReader: false,
          ),
        AccessibilityPersona.lowVision => current.copyWith(
            persona: persona,
            themeMode: ThemeMode.dark,
            highContrast: true,
            reducedMotion: true,
            textScale: 1.25,
            largeTouchTargets: true,
            simplifiedMode: false,
            verboseScreenReader: true,
          ),
        AccessibilityPersona.screenReader => current.copyWith(
            persona: persona,
            highContrast: false,
            reducedMotion: true,
            textScale: 1.05,
            largeTouchTargets: true,
            simplifiedMode: false,
            verboseScreenReader: true,
          ),
        AccessibilityPersona.motorFriendly => current.copyWith(
            persona: persona,
            highContrast: false,
            reducedMotion: true,
            textScale: 1.1,
            largeTouchTargets: true,
            simplifiedMode: true,
            verboseScreenReader: false,
          ),
        AccessibilityPersona.simpleMode => current.copyWith(
            persona: persona,
            highContrast: false,
            reducedMotion: true,
            textScale: 1.15,
            largeTouchTargets: true,
            simplifiedMode: true,
            verboseScreenReader: false,
          ),
      };
}
