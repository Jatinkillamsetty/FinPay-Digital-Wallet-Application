import '../../core/errors/app_exception.dart';
import '../../core/utils/result.dart';
import '../../domain/models/accessibility_preferences.dart';
import '../../domain/models/analytics_summary.dart';
import '../../domain/models/payment_request.dart';
import '../../domain/models/transaction_record.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/models/virtual_card.dart';
import '../../domain/models/wallet.dart';
import '../../domain/repositories/wallet_repository_contract.dart';
import '../services/api_client.dart';
import '../services/demo_data_source.dart';
import 'auth_repository.dart';

/// Repository unifying live Node.js/PostgreSQL API access with offline demo fallback.
class WalletRepository implements WalletRepositoryContract {
  WalletRepository({
    required ApiClient apiClient,
    required AuthRepository authRepository,
    required DemoDataSource demoDataSource,
  })  : _api = apiClient,
        _auth = authRepository,
        _demo = demoDataSource;

  final ApiClient _api;
  final AuthRepository _auth;
  final DemoDataSource _demo;

  bool get _useDemo => _auth.isDemoSession;

  @override
  Future<Result<UserProfile>> fetchProfile() async {
    if (_useDemo) return Success<UserProfile>(_demo.user);
    try {
      final data = await _api.get('/auth/me');
      return Success<UserProfile>(UserProfile.fromJson(data['user'] as Map<String, dynamic>));
    } on AppException catch (e) {
      return Failure<UserProfile>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<Wallet>> fetchWallet() async {
    if (_useDemo) return Success<Wallet>(_demo.wallet);
    try {
      final data = await _api.get('/wallet');
      return Success<Wallet>(Wallet.fromJson(data['wallet'] as Map<String, dynamic>));
    } on AppException catch (e) {
      return Failure<Wallet>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<Wallet>> topup({required int amountMinor, required String source}) async {
    if (_useDemo) {
      _demo.wallet = _demo.wallet.copyWith(
        balanceMinor: _demo.wallet.balanceMinor + amountMinor,
        version: _demo.wallet.version + 1,
      );
      _demo.transactions.insert(
        0,
        TransactionRecord(
          id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
          referenceCode: _demo.nextRefCode('TOP'),
          type: 'topup',
          direction: 'credit',
          status: 'completed',
          amountMinor: amountMinor,
          feeMinor: 0,
          currency: _demo.wallet.currency,
          category: 'topup',
          note: 'Added via $source',
          counterpartyName: source,
          createdAt: DateTime.now(),
        ),
      );
      return Success<Wallet>(_demo.wallet);
    }
    try {
      final data = await _api.post('/wallet/topup', body: <String, dynamic>{
        'amountMinor': amountMinor,
        'source': source,
      });
      return Success<Wallet>(Wallet.fromJson(data['wallet'] as Map<String, dynamic>));
    } on AppException catch (e) {
      return Failure<Wallet>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<Wallet>> toggleFreeze(bool isFrozen) async {
    if (_useDemo) {
      _demo.wallet = _demo.wallet.copyWith(isFrozen: isFrozen);
      return Success<Wallet>(_demo.wallet);
    }
    try {
      final data = await _api.patch('/wallet/freeze', body: <String, dynamic>{'isFrozen': isFrozen});
      return Success<Wallet>(Wallet.fromJson(data['wallet'] as Map<String, dynamic>));
    } on AppException catch (e) {
      return Failure<Wallet>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<TransactionRecord>> sendTransfer({
    required String recipientHandle,
    required String recipientName,
    required int amountMinor,
    required String category,
    required String note,
    required String idempotencyKey,
  }) async {
    if (_useDemo) {
      _demo.wallet = _demo.wallet.copyWith(
        balanceMinor: _demo.wallet.balanceMinor - amountMinor,
        version: _demo.wallet.version + 1,
      );
      final tx = TransactionRecord(
        id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
        referenceCode: _demo.nextRefCode('FP'),
        type: 'transfer',
        direction: 'debit',
        status: 'completed',
        amountMinor: amountMinor,
        feeMinor: 0,
        currency: _demo.wallet.currency,
        category: category,
        note: note,
        counterpartyName: recipientName,
        counterpartyHandle: recipientHandle,
        createdAt: DateTime.now(),
      );
      _demo.transactions.insert(0, tx);
      return Success<TransactionRecord>(tx);
    }
    try {
      final data = await _api.post('/transfers', body: <String, dynamic>{
        'recipientHandle': recipientHandle,
        'amountMinor': amountMinor,
        'category': category,
        'note': note,
        'idempotencyKey': idempotencyKey,
      });
      final txJson = Map<String, dynamic>.from(data['transaction'] as Map<String, dynamic>);
      txJson['direction'] = 'debit';
      return Success<TransactionRecord>(TransactionRecord.fromJson(txJson));
    } on AppException catch (e) {
      return Failure<TransactionRecord>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<List<TransactionRecord>>> fetchTransactions({
    String? direction,
    String? category,
    String? search,
  }) async {
    if (_useDemo) {
      final filtered = _demo.transactions.where((tx) {
        if (direction != null && direction != 'all' && tx.direction != direction) return false;
        if (category != null && category != 'all' && tx.category != category) return false;
        if (search != null && search.trim().isNotEmpty) {
          final q = search.trim().toLowerCase();
          return tx.counterpartyName.toLowerCase().contains(q) ||
              tx.note.toLowerCase().contains(q) ||
              tx.referenceCode.toLowerCase().contains(q);
        }
        return true;
      }).toList();
      return Success<List<TransactionRecord>>(filtered);
    }
    try {
      final data = await _api.get('/transactions', query: <String, String>{
        if (direction != null && direction != 'all') 'direction': direction,
        if (category != null && category != 'all') 'category': category,
        if (search != null && search.isNotEmpty) 'search': search,
      });
      final items = (data['items'] as List<dynamic>)
          .map((e) => TransactionRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      return Success<List<TransactionRecord>>(items);
    } on AppException catch (e) {
      return Failure<List<TransactionRecord>>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<List<VirtualCard>>> fetchCards() async {
    if (_useDemo) return Success<List<VirtualCard>>(List<VirtualCard>.from(_demo.cards));
    try {
      final data = await _api.get('/cards');
      final items = (data['cards'] as List<dynamic>)
          .map((e) => VirtualCard.fromJson(e as Map<String, dynamic>))
          .toList();
      return Success<List<VirtualCard>>(items);
    } on AppException catch (e) {
      return Failure<List<VirtualCard>>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<VirtualCard>> updateCard(VirtualCard updated) async {
    if (_useDemo) {
      final idx = _demo.cards.indexWhere((c) => c.id == updated.id);
      if (idx >= 0) _demo.cards[idx] = updated;
      return Success<VirtualCard>(updated);
    }
    try {
      await _api.patch('/cards/${updated.id}/freeze', body: <String, dynamic>{
        'isFrozen': updated.isFrozen,
      });
      final data = await _api.patch('/cards/${updated.id}/controls', body: <String, dynamic>{
        'onlineEnabled': updated.onlineEnabled,
        'contactlessEnabled': updated.contactlessEnabled,
        'internationalEnabled': updated.internationalEnabled,
        'monthlyLimitMinor': updated.monthlyLimitMinor,
      });
      return Success<VirtualCard>(VirtualCard.fromJson(data['card'] as Map<String, dynamic>));
    } on AppException catch (e) {
      return Failure<VirtualCard>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<VirtualCard>> createCard({
    required String label,
    required String brand,
    required String theme,
    required int monthlyLimitMinor,
  }) async {
    if (_useDemo) {
      final last4 = (1000 + (DateTime.now().microsecondsSinceEpoch % 8999)).toString();
      final card = VirtualCard(
        id: 'card-${DateTime.now().millisecondsSinceEpoch}',
        label: label,
        brand: brand,
        theme: theme,
        last4: last4,
        maskedNumber: '•••• •••• •••• $last4',
        expiryMonth: DateTime.now().month,
        expiryYear: DateTime.now().year + 5,
        isFrozen: false,
        onlineEnabled: true,
        contactlessEnabled: true,
        internationalEnabled: false,
        monthlyLimitMinor: monthlyLimitMinor,
        spentThisMonthMinor: 0,
      );
      _demo.cards.add(card);
      return Success<VirtualCard>(card);
    }
    try {
      final data = await _api.post('/cards', body: <String, dynamic>{
        'label': label,
        'brand': brand,
        'theme': theme,
        'monthlyLimitMinor': monthlyLimitMinor,
      });
      return Success<VirtualCard>(VirtualCard.fromJson(data['card'] as Map<String, dynamic>));
    } on AppException catch (e) {
      return Failure<VirtualCard>(e.message, code: e.code);
    }
  }

  @override
  Future<Result<List<PaymentRequest>>> fetchRequests() async =>
      Success<List<PaymentRequest>>(List<PaymentRequest>.from(_demo.requests));

  @override
  Future<Result<PaymentRequest>> createRequest({
    required ContactPerson payer,
    required int amountMinor,
    required String note,
  }) async {
    final req = PaymentRequest(
      id: 'req-${DateTime.now().millisecondsSinceEpoch}',
      direction: 'outgoing',
      counterpartyName: payer.fullName,
      counterpartyHandle: payer.handle,
      counterpartyColor: payer.avatarColorHex,
      amountMinor: amountMinor,
      currency: _demo.wallet.currency,
      note: note,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    _demo.requests.insert(0, req);
    return Success<PaymentRequest>(req);
  }

  @override
  Future<Result<void>> respondToRequest({
    required String requestId,
    required String action,
  }) async {
    final idx = _demo.requests.indexWhere((r) => r.id == requestId);
    if (idx >= 0) {
      final req = _demo.requests[idx];
      if (action == 'accept' && req.isIncoming) {
        _demo.wallet = _demo.wallet.copyWith(
          balanceMinor: _demo.wallet.balanceMinor - req.amountMinor,
          version: _demo.wallet.version + 1,
        );
        _demo.transactions.insert(
          0,
          TransactionRecord(
            id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
            referenceCode: _demo.nextRefCode('REQ'),
            type: 'request_settlement',
            direction: 'debit',
            status: 'completed',
            amountMinor: req.amountMinor,
            feeMinor: 0,
            currency: req.currency,
            category: 'transfer',
            note: req.note,
            counterpartyName: req.counterpartyName,
            counterpartyHandle: req.counterpartyHandle,
            createdAt: DateTime.now(),
          ),
        );
      }
      _demo.requests[idx] = req.copyWith(
        status: action == 'accept' ? 'accepted' : action == 'decline' ? 'declined' : 'cancelled',
      );
    }
    return const Success<void>(null);
  }

  @override
  Future<Result<List<ContactPerson>>> fetchContacts() async =>
      Success<List<ContactPerson>>(_demo.contacts);

  @override
  Future<Result<AnalyticsSummary>> fetchAnalytics({int days = 30}) async =>
      Success<AnalyticsSummary>(_demo.buildAnalytics(days));

  @override
  Future<Result<void>> syncPreferences(AccessibilityPreferences prefs) async {
    if (_useDemo) return const Success<void>(null);
    try {
      await _api.patch('/preferences', body: prefs.toApiJson());
      return const Success<void>(null);
    } on AppException catch (e) {
      return Failure<void>(e.message, code: e.code);
    }
  }
}
