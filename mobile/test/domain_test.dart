import 'package:flutter_test/flutter_test.dart';
import 'package:finpay_wallet/core/utils/currency_formatter.dart';
import 'package:finpay_wallet/core/utils/validators.dart';
import 'package:finpay_wallet/data/repositories/auth_repository.dart';
import 'package:finpay_wallet/data/repositories/wallet_repository.dart';
import 'package:finpay_wallet/data/services/api_client.dart';
import 'package:finpay_wallet/data/services/demo_data_source.dart';
import 'package:finpay_wallet/data/services/realtime_service.dart';
import 'package:finpay_wallet/data/services/token_storage.dart';
import 'package:finpay_wallet/domain/use_cases/execute_transfer_use_case.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats INR and USD minor units cleanly', () {
      expect(CurrencyFormatter.formatMinor(14852050, currency: 'INR'), contains('1,48,520.50'));
      expect(CurrencyFormatter.formatMinor(2500, currency: 'USD'), contains('25.00'));
    });

    test('masks balance for privacy mode', () {
      expect(CurrencyFormatter.formatMinor(999900, mask: true), contains('••••••'));
    });
  });

  group('ExecuteTransferUseCase', () {
    late DemoDataSource demo;
    late ExecuteTransferUseCase useCase;

    setUp(() {
      demo = DemoDataSource();
      final tokens = TokenStorage();
      final api = ApiClient(tokenStorage: tokens);
      final realtime = RealtimeService();
      final auth = AuthRepository(
        apiClient: api,
        tokenStorage: tokens,
        realtimeService: realtime,
        demoDataSource: demo,
      )..startDemoSession();
      final repo = WalletRepository(
        apiClient: api,
        authRepository: auth,
        demoDataSource: demo,
      );
      useCase = ExecuteTransferUseCase(repository: repo);
    });

    test('rejects transfer when wallet is frozen', () async {
      final frozen = demo.wallet.copyWith(isFrozen: true);
      final res = await useCase(
        wallet: frozen,
        recipientHandle: 'ananya',
        recipientName: 'Ananya Sharma',
        amountMinor: 50000,
        category: 'food',
      );
      expect(res.isFailure, isTrue);
    });

    test('executes valid transfer and updates wallet balance', () async {
      final before = demo.wallet.balanceMinor;
      final res = await useCase(
        wallet: demo.wallet,
        recipientHandle: '@ananya',
        recipientName: 'Ananya Sharma',
        amountMinor: 50000,
        category: 'food',
        note: 'Coffee',
      );
      expect(res.isSuccess, isTrue);
      expect(demo.wallet.balanceMinor, before - 50000);
    });
  });

  group('InputValidators', () {
    test('rejects weak passwords and invalid emails', () {
      expect(InputValidators.email('bad-email'), isNotNull);
      expect(InputValidators.email('jatin@finpay.app'), isNull);
      expect(InputValidators.password('short'), isNotNull);
      expect(InputValidators.password('StrongPass1'), isNull);
    });
  });
}
