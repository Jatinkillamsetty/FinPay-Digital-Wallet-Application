import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/theme/finpay_theme.dart';
import 'ui/features/accessibility/preferences_view_model.dart';
import 'ui/features/auth/auth_screen.dart';
import 'ui/features/auth/auth_view_model.dart';
import 'ui/features/dashboard/adaptive_shell.dart';
import 'ui/features/dashboard/wallet_view_model.dart';

/// Root MaterialApp applying Light, Dark, or WCAG AAA High-Contrast themes
/// and dynamic text scaling across the entire FinPay widget tree.
class FinPayApp extends StatelessWidget {
  const FinPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesViewModel>().prefs;
    final authVm = context.watch<AuthViewModel>();

    final ThemeData lightTheme = prefs.highContrast
        ? FinPayTheme.highContrast(largeTargets: prefs.largeTouchTargets)
        : FinPayTheme.light(largeTargets: prefs.largeTouchTargets);

    final ThemeData darkTheme = prefs.highContrast
        ? FinPayTheme.highContrast(largeTargets: prefs.largeTouchTargets)
        : FinPayTheme.dark(largeTargets: prefs.largeTouchTargets);

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      themeMode: prefs.highContrast ? ThemeMode.dark : prefs.themeMode,
      theme: lightTheme,
      darkTheme: darkTheme,
      builder: (BuildContext context, Widget? child) {
        final media = MediaQuery.of(context);
        final combinedScale = (media.textScaler.scale(1.0) * prefs.textScale).clamp(0.85, 2.2);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(combinedScale),
            disableAnimations: media.disableAnimations || prefs.reducedMotion,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: _AuthGate(isAuthenticated: authVm.isAuthenticated),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate({required this.isAuthenticated});
  final bool isAuthenticated;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  @override
  void didUpdateWidget(_AuthGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isAuthenticated && widget.isAuthenticated) {
      final seedWallet = context.read<AuthViewModel>().initialWallet;
      context.read<WalletViewModel>().loadDashboard(seedWallet: seedWallet);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.isAuthenticated ? const AdaptiveShell() : const AuthScreen();
  }
}
