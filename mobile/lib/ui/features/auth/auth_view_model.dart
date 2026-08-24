import 'package:flutter/foundation.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../domain/models/user_profile.dart';
import '../../../domain/models/wallet.dart';

/// ViewModel managing authentication state and onboarding flows.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required AuthRepository authRepository}) : _auth = authRepository;

  final AuthRepository _auth;

  UserProfile? _user;
  UserProfile? get user => _user;

  Wallet? _initialWallet;
  Wallet? get initialWallet => _initialWallet;

  bool _isAuthenticated = false;
  bool get isAuthenticated => _isAuthenticated;

  bool _isDemoMode = false;
  bool get isDemoMode => _isDemoMode;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _auth.login(email: email, password: password);
    _isLoading = false;

    return result.fold(
      onSuccess: (session) {
        _user = session.user;
        _initialWallet = session.wallet;
        _isDemoMode = session.isDemoMode;
        _isAuthenticated = true;
        notifyListeners();
        return true;
      },
      onFailure: (message, _) {
        _errorMessage = message;
        notifyListeners();
        return false;
      },
    );
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String handle,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _auth.register(
      fullName: fullName,
      email: email,
      handle: handle,
      password: password,
    );
    _isLoading = false;

    return result.fold(
      onSuccess: (session) {
        _user = session.user;
        _initialWallet = session.wallet;
        _isDemoMode = session.isDemoMode;
        _isAuthenticated = true;
        notifyListeners();
        return true;
      },
      onFailure: (message, _) {
        _errorMessage = message;
        notifyListeners();
        return false;
      },
    );
  }

  void enterDemoMode() {
    final session = _auth.startDemoSession();
    _user = session.user;
    _initialWallet = session.wallet;
    _isDemoMode = true;
    _isAuthenticated = true;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> logout() async {
    await _auth.logout();
    _user = null;
    _initialWallet = null;
    _isAuthenticated = false;
    _isDemoMode = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
