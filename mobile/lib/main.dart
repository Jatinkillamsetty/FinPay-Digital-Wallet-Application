import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/wallet_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/demo_data_source.dart';
import 'data/services/realtime_service.dart';
import 'data/services/token_storage.dart';
import 'ui/features/accessibility/preferences_view_model.dart';
import 'ui/features/auth/auth_view_model.dart';
import 'ui/features/dashboard/wallet_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Composition Root — Clean Architecture dependency wiring
  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final realtimeService = RealtimeService();
  final demoDataSource = DemoDataSource();

  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
    realtimeService: realtimeService,
    demoDataSource: demoDataSource,
  );
  final walletRepository = WalletRepository(
    apiClient: apiClient,
    authRepository: authRepository,
    demoDataSource: demoDataSource,
  );

  runApp(
    MultiProvider(
      providers: <ChangeNotifierProvider<ChangeNotifier>>[
        ChangeNotifierProvider<PreferencesViewModel>(
          create: (_) => PreferencesViewModel(repository: walletRepository),
        ),
        ChangeNotifierProvider<AuthViewModel>(
          create: (_) => AuthViewModel(authRepository: authRepository),
        ),
        ChangeNotifierProvider<WalletViewModel>(
          create: (_) => WalletViewModel(
            repository: walletRepository,
            realtimeService: realtimeService,
          ),
        ),
      ],
      child: const FinPayApp(),
    ),
  );
}
