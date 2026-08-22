import 'package:flutter/material.dart';

/// User personas representing diverse WCAG 2.1 AA/AAA usability profiles.
enum AccessibilityPersona {
  standard(
    id: 'standard',
    label: 'Standard',
    summary: 'Balanced density with WCAG AA contrast and smooth transitions.',
  ),
  lowVision(
    id: 'low_vision',
    label: 'Low Vision',
    summary: 'AAA 7:1+ high-contrast theme, 1.25× typography, and 2px focus borders.',
  ),
  screenReader(
    id: 'screen_reader',
    label: 'Screen Reader',
    summary: 'Verbose semantic announcements and clear live-region balance updates.',
  ),
  motorFriendly(
    id: 'motor_friendly',
    label: 'Motor Friendly',
    summary: '56dp touch targets, generous spacing, and reduced-motion stability.',
  ),
  simpleMode(
    id: 'simple_mode',
    label: 'Simple Mode',
    summary: 'Decluttered flows with guided 3-step confirmation and plain language.',
  );

  const AccessibilityPersona({
    required this.id,
    required this.label,
    required this.summary,
  });

  final String id;
  final String label;
  final String summary;
}

/// Persisted WCAG accessibility and appearance settings.
class AccessibilityPreferences {
  const AccessibilityPreferences({
    this.themeMode = ThemeMode.dark,
    this.highContrast = false,
    this.reducedMotion = false,
    this.textScale = 1.0,
    this.largeTouchTargets = false,
    this.simplifiedMode = false,
    this.verboseScreenReader = false,
    this.hideBalanceOnLaunch = false,
    this.persona = AccessibilityPersona.standard,
  });

  final ThemeMode themeMode;
  final bool highContrast;
  final bool reducedMotion;
  final double textScale;
  final bool largeTouchTargets;
  final bool simplifiedMode;
  final bool verboseScreenReader;
  final bool hideBalanceOnLaunch;
  final AccessibilityPersona persona;

  double get minTouchTarget => largeTouchTargets ? 56.0 : 48.0;

  Duration animationDuration(Duration normal) =>
      reducedMotion ? Duration.zero : normal;

  AccessibilityPreferences copyWith({
    ThemeMode? themeMode,
    bool? highContrast,
    bool? reducedMotion,
    double? textScale,
    bool? largeTouchTargets,
    bool? simplifiedMode,
    bool? verboseScreenReader,
    bool? hideBalanceOnLaunch,
    AccessibilityPersona? persona,
  }) =>
      AccessibilityPreferences(
        themeMode: themeMode ?? this.themeMode,
        highContrast: highContrast ?? this.highContrast,
        reducedMotion: reducedMotion ?? this.reducedMotion,
        textScale: (textScale ?? this.textScale).clamp(0.85, 1.60),
        largeTouchTargets: largeTouchTargets ?? this.largeTouchTargets,
        simplifiedMode: simplifiedMode ?? this.simplifiedMode,
        verboseScreenReader: verboseScreenReader ?? this.verboseScreenReader,
        hideBalanceOnLaunch: hideBalanceOnLaunch ?? this.hideBalanceOnLaunch,
        persona: persona ?? this.persona,
      );

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'themeMode': themeMode.name,
        'highContrast': highContrast,
        'reducedMotion': reducedMotion,
        'textScale': double.parse(textScale.toStringAsFixed(2)),
        'largeTouchTargets': largeTouchTargets,
        'simplifiedMode': simplifiedMode,
        'verboseScreenReader': verboseScreenReader,
        'hideBalanceOnLaunch': hideBalanceOnLaunch,
        'personaPreset': persona.id,
      };
}
