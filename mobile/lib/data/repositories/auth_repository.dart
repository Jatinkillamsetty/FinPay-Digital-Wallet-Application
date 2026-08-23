import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/result.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/models/wallet.dart';
import '../services/api_client.dart';
import '../services/demo_data_source.dart';
import '../services/realtime_service.dart';
import '../services/token_storage.dart';

class AuthSession {
  const AuthSession({
    required this.user,
    required this.wallet,
    required this.isDemoMode,
  });

  final UserProfile user;
  final Wallet wallet;
  final bool isDemoMode;
}

class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
    required RealtimeService realtimeService,
    required DemoDataSource demoDataSource,
  })  : _api = apiClient,
        _tokens = tokenStorage,
        _realtime = realtimeService,
        _demo = demoDataSource;

  final ApiClient _api;
  final TokenStorage _tokens;
  final RealtimeService _realtime;
  final DemoDataSource _demo;

  bool isDemoSession = false;

  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    try {
      final data = await _api.post(
        '/auth/login',
        body: <String, dynamic>{'email': email.trim(), 'password': password},
      );
      final tokens = data['tokens'] as Map<String, dynamic>;
      final access = tokens['accessToken'] as String;
      final refresh = tokens['refreshToken'] as String;
      _tokens.saveTokens(accessToken: access, refreshToken: refresh);
      _realtime.connect(access);
      isDemoSession = false;
      return Success<AuthSession>(
        AuthSession(
          user: UserProfile.fromJson(data['user'] as Map<String, dynamic>),
          wallet: Wallet.fromJson(data['wallet'] as Map<String, dynamic>),
          isDemoMode: false,
        ),
      );
    } on NetworkException {
      if (AppConfig.enableOfflineDemoFallback) {
        isDemoSession = true;
        return Success<AuthSession>(
          AuthSession(user: _demo.user, wallet: _demo.wallet, isDemoMode: true),
        );
      }
      return const Failure<AuthSession>(
        'Cannot reach FinPay API server.',
        code: 'NETWORK_ERROR',
      );
    } on AppException catch (e) {
      return Failure<AuthSession>(e.message, code: e.code);
    }
  }

  Future<Result<AuthSession>> register({
    required String fullName,
    required String email,
    required String handle,
    required String password,
  }) async {
    try {
      final data = await _api.post(
        '/auth/register',
        body: <String, dynamic>{
          'fullName': fullName.trim(),
          'email': email.trim(),
          'handle': handle.trim().replaceFirst('@', '').toLowerCase(),
          'password': password,
        },
      );
      final tokens = data['tokens'] as Map<String, dynamic>;
      final access = tokens['accessToken'] as String;
      _tokens.saveTokens(
        accessToken: access,
        refreshToken: tokens['refreshToken'] as String,
      );
      _realtime.connect(access);
      isDemoSession = false;
      return Success<AuthSession>(
        AuthSession(
          user: UserProfile.fromJson(data['user'] as Map<String, dynamic>),
          wallet: Wallet.fromJson(data['wallet'] as Map<String, dynamic>),
          isDemoMode: false,
        ),
      );
    } on NetworkException {
      if (AppConfig.enableOfflineDemoFallback) {
        isDemoSession = true;
        return Success<AuthSession>(
          AuthSession(user: _demo.user, wallet: _demo.wallet, isDemoMode: true),
        );
      }
      return const Failure<AuthSession>('Cannot reach FinPay API server.');
    } on AppException catch (e) {
      return Failure<AuthSession>(e.message, code: e.code);
    }
  }

  AuthSession startDemoSession() {
    isDemoSession = true;
    return AuthSession(user: _demo.user, wallet: _demo.wallet, isDemoMode: true);
  }

  Future<void> logout() async {
    if (!isDemoSession && _tokens.refreshToken != null) {
      try {
        await _api.post('/auth/logout', body: <String, dynamic>{
          'refreshToken': _tokens.refreshToken,
        });
      } catch (_) {}
    }
    _realtime.disconnect();
    _tokens.clear();
    isDemoSession = false;
  }
}
