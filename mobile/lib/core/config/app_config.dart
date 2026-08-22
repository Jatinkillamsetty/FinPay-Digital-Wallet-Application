/// Centralized environment configuration for FinPay Mobile.
///
/// Override at build time using `--dart-define=FINPAY_API_URL=http://...`
class AppConfig {
  const AppConfig._();

  static const String appName = 'FinPay';
  static const String appTagline = 'Precision banking, built for everyone.';

  /// Default Node.js backend REST endpoint (Android emulator uses 10.0.2.2).
  static const String apiBaseUrl = String.fromEnvironment(
    'FINPAY_API_URL',
    defaultValue: 'http://localhost:4000/api/v1',
  );

  /// Default WebSocket endpoint for real-time balance push updates.
  static const String wsBaseUrl = String.fromEnvironment(
    'FINPAY_WS_URL',
    defaultValue: 'ws://localhost:4000/ws',
  );

  /// When true, the app gracefully runs against realistic seeded data if the
  /// backend server is unreachable (ideal for instant design previews).
  static const bool enableOfflineDemoFallback = bool.fromEnvironment(
    'FINPAY_DEMO_FALLBACK',
    defaultValue: true,
  );

  static const Duration httpTimeout = Duration(seconds: 12);
}
