import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../domain/models/accessibility_preferences.dart';
import '../../core/finpay_surface.dart';
import '../auth/auth_view_model.dart';
import 'preferences_view_model.dart';

/// First-class WCAG 2.1 AA/AAA Accessibility Center designed around diverse
/// user personas (Low Vision, Screen Reader, Motor Friendly, Simple Mode).
class AccessibilityCenterScreen extends StatelessWidget {
  const AccessibilityCenterScreen({super.key});

  IconData _iconForPersona(AccessibilityPersona p) => switch (p) {
        AccessibilityPersona.standard => Icons.tune_rounded,
        AccessibilityPersona.lowVision => Icons.contrast_rounded,
        AccessibilityPersona.screenReader => Icons.record_voice_over_rounded,
        AccessibilityPersona.motorFriendly => Icons.touch_app_rounded,
        AccessibilityPersona.simpleMode => Icons.auto_awesome_mosaic_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PreferencesViewModel>();
    final prefs = vm.prefs;
    final authVm = context.watch<AuthViewModel>();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: <Widget>[
        Semantics(
          header: true,
          child: Text('Accessibility Center', style: Theme.of(context).textTheme.headlineMedium),
        ),
        const SizedBox(height: 6),
        Text(
          'Personalize FinPay with WCAG AA/AAA presets built across real user personas.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),

        // Persona Presets
        Semantics(
          header: true,
          child: Text('Persona Presets', style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 10),
        for (final persona in AccessibilityPersona.values) ...<Widget>[
          FinPaySurface(
            padding: const EdgeInsets.all(16),
            selected: prefs.persona == persona,
            borderColor: prefs.persona == persona ? scheme.primary : scheme.outline,
            color: prefs.persona == persona ? scheme.primary.withAlpha(22) : scheme.surface,
            semanticLabel: '${persona.label} preset. ${persona.summary}',
            onTap: () => vm.applyPersona(persona),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: scheme.primary.withAlpha(30),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_iconForPersona(persona), color: scheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(persona.label, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(persona.summary, style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
                if (prefs.persona == persona)
                  Icon(Icons.check_circle_rounded, color: scheme.primary),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        const SizedBox(height: 16),
        Text('Display & Contrast', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        FinPaySurface(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Appearance', style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 8),
                    SegmentedButton<ThemeMode>(
                      segments: const <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(value: ThemeMode.light, label: Text('Light')),
                        ButtonSegment<ThemeMode>(value: ThemeMode.dark, label: Text('Dark')),
                        ButtonSegment<ThemeMode>(value: ThemeMode.system, label: Text('System')),
                      ],
                      selected: <ThemeMode>{prefs.themeMode},
                      onSelectionChanged:
                          prefs.highContrast ? null : (set) => vm.setThemeMode(set.first),
                    ),
                    if (prefs.highContrast) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        'Overridden while High-Contrast AAA mode is enabled.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('High-Contrast Mode (WCAG AAA)'),
                subtitle: const Text('Enforces 7:1+ contrast with crisp 2px focus borders'),
                value: prefs.highContrast,
                onChanged: vm.setHighContrast,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Reduce Motion'),
                subtitle: const Text('Disables pulsing and transition animations'),
                value: prefs.reducedMotion,
                onChanged: vm.setReducedMotion,
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text('Text Size Scale'),
                        Text('${(prefs.textScale * 100).round()}%'),
                      ],
                    ),
                    Semantics(
                      label: 'Text size scale multiplier',
                      child: Slider(
                        value: prefs.textScale.clamp(0.9, 2.0),
                        min: 0.9,
                        max: 2.0,
                        divisions: 11,
                        label: '${(prefs.textScale * 100).round()}%',
                        semanticFormatterCallback: (double v) => '${(v * 100).round()} percent',
                        onChanged: vm.setTextScale,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        Text('Interaction & Semantics', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        FinPaySurface(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Column(
            children: <Widget>[
              SwitchListTile(
                title: const Text('Large Touch Targets (56dp)'),
                subtitle: const Text('Ideal for one-handed or motor-impaired use'),
                value: prefs.largeTouchTargets,
                onChanged: vm.setLargeTouchTargets,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Simplified Mode'),
                subtitle: const Text('Hides secondary widgets for calmer focus'),
                value: prefs.simplifiedMode,
                onChanged: vm.setSimplifiedMode,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Verbose Screen Reader Labels'),
                subtitle: const Text('Enriches TalkBack and VoiceOver cues'),
                value: prefs.verboseScreenReader,
                onChanged: vm.setVerboseScreenReader,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          onPressed: () => authVm.logout(),
          icon: const Icon(Icons.logout_rounded),
          label: Text('Sign out (${authVm.user?.email ?? 'account'})'),
        ),
      ],
    );
  }
}
