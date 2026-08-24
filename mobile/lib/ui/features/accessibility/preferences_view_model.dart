import 'package:flutter/material.dart';
import '../../../domain/models/accessibility_preferences.dart';
import '../../../domain/repositories/wallet_repository_contract.dart';
import '../../../domain/use_cases/apply_persona_preset_use_case.dart';

/// Holds live WCAG accessibility and theme preferences for the entire app.
class PreferencesViewModel extends ChangeNotifier {
  PreferencesViewModel({
    required WalletRepositoryContract repository,
    ApplyPersonaPresetUseCase? applyPersonaPreset,
  })  : _repository = repository,
        _applyPersonaPreset = applyPersonaPreset ?? const ApplyPersonaPresetUseCase();

  final WalletRepositoryContract _repository;
  final ApplyPersonaPresetUseCase _applyPersonaPreset;

  AccessibilityPreferences _prefs = const AccessibilityPreferences();
  AccessibilityPreferences get prefs => _prefs;

  void applyPersona(AccessibilityPersona persona) {
    _prefs = _applyPersonaPreset(_prefs, persona);
    notifyListeners();
    _repository.syncPreferences(_prefs);
  }

  void setThemeMode(ThemeMode mode) => _update(_prefs.copyWith(themeMode: mode));
  void setHighContrast(bool value) => _update(_prefs.copyWith(highContrast: value));
  void setReducedMotion(bool value) => _update(_prefs.copyWith(reducedMotion: value));
  void setTextScale(double value) => _update(_prefs.copyWith(textScale: value));
  void setLargeTouchTargets(bool value) => _update(_prefs.copyWith(largeTouchTargets: value));
  void setSimplifiedMode(bool value) => _update(_prefs.copyWith(simplifiedMode: value));
  void setVerboseScreenReader(bool value) => _update(_prefs.copyWith(verboseScreenReader: value));
  void setHideBalanceOnLaunch(bool value) => _update(_prefs.copyWith(hideBalanceOnLaunch: value));

  void _update(AccessibilityPreferences next) {
    _prefs = next;
    notifyListeners();
    _repository.syncPreferences(_prefs);
  }
}
