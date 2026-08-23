import '../../core/utils/result.dart';
import '../models/accessibility_preferences.dart';
import '../models/analytics_summary.dart';
import '../models/payment_request.dart';
import '../models/transaction_record.dart';
import '../models/user_profile.dart';
import '../models/virtual_card.dart';
import '../models/wallet.dart';

/// Clean Architecture repository contract decoupling ViewModels from I/O.
abstract interface class WalletRepositoryContract {
  Future<Result<Wallet>> fetchWallet();
  Future<Result<Wallet>> topup({required int amountMinor, required String source});
  Future<Result<Wallet>> toggleFreeze(bool isFrozen);
  Future<Result<TransactionRecord>> sendTransfer({
    required String recipientHandle,
    required String recipientName,
    required int amountMinor,
    required String category,
    required String note,
    required String idempotencyKey,
  });
  Future<Result<List<TransactionRecord>>> fetchTransactions({
    String? direction,
    String? category,
    String? search,
  });
  Future<Result<List<VirtualCard>>> fetchCards();
  Future<Result<VirtualCard>> updateCard(VirtualCard updated);
  Future<Result<VirtualCard>> createCard({
    required String label,
    required String brand,
    required String theme,
    required int monthlyLimitMinor,
  });
  Future<Result<List<PaymentRequest>>> fetchRequests();
  Future<Result<PaymentRequest>> createRequest({
    required ContactPerson payer,
    required int amountMinor,
    required String note,
  });
  Future<Result<void>> respondToRequest({
    required String requestId,
    required String action,
  });
  Future<Result<List<ContactPerson>>> fetchContacts();
  Future<Result<AnalyticsSummary>> fetchAnalytics({int days = 30});
  Future<Result<void>> syncPreferences(AccessibilityPreferences prefs);
  Future<Result<UserProfile>> fetchProfile();
}
