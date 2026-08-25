import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../data/services/realtime_service.dart';
import '../../../domain/models/analytics_summary.dart';
import '../../../domain/models/payment_request.dart';
import '../../../domain/models/transaction_record.dart';
import '../../../domain/models/virtual_card.dart';
import '../../../domain/models/wallet.dart';
import '../../../domain/repositories/wallet_repository_contract.dart';
import '../../../domain/use_cases/execute_transfer_use_case.dart';

/// Central MVVM ViewModel coordinating wallet state, real-time WebSocket updates,
/// transfers, virtual cards, payment requests, and analytics.
class WalletViewModel extends ChangeNotifier {
  WalletViewModel({
    required WalletRepositoryContract repository,
    required RealtimeService realtimeService,
    ExecuteTransferUseCase? executeTransferUseCase,
  })  : _repo = repository,
        _realtime = realtimeService,
        _executeTransfer = executeTransferUseCase ?? ExecuteTransferUseCase(repository: repository) {
    _balanceSub = _realtime.balanceUpdates.listen(_onLiveBalance);
    _statusSub = _realtime.connectionStatus.listen((connected) {
      _isRealtimeConnected = connected;
      notifyListeners();
    });
  }

  final WalletRepositoryContract _repo;
  final RealtimeService _realtime;
  final ExecuteTransferUseCase _executeTransfer;

  StreamSubscription<BalanceUpdateEvent>? _balanceSub;
  StreamSubscription<bool>? _statusSub;

  Wallet? _wallet;
  Wallet? get wallet => _wallet;

  List<TransactionRecord> _transactions = <TransactionRecord>[];
  List<TransactionRecord> get transactions => _transactions;

  List<VirtualCard> _cards = <VirtualCard>[];
  List<VirtualCard> get cards => _cards;

  List<PaymentRequest> _requests = <PaymentRequest>[];
  List<PaymentRequest> get requests => _requests;

  List<ContactPerson> _contacts = <ContactPerson>[];
  List<ContactPerson> get contacts => _contacts;

  AnalyticsSummary? _analytics;
  AnalyticsSummary? get analytics => _analytics;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isRealtimeConnected = false;
  bool get isRealtimeConnected => _isRealtimeConnected;

  bool _hideBalance = false;
  bool get hideBalance => _hideBalance;

  String _displayCurrency = 'INR';
  String get displayCurrency => _displayCurrency;

  String? _lastError;
  String? get lastError => _lastError;

  int get pendingIncomingRequestsCount =>
      _requests.where((r) => r.isIncoming && r.isPending).length;

  void _onLiveBalance(BalanceUpdateEvent event) {
    final current = _wallet;
    if (current != null && event.version >= current.version) {
      _wallet = current.copyWith(
        balanceMinor: event.balanceMinor,
        currency: event.currency,
        version: event.version,
      );
      notifyListeners();
      refreshTransactions();
    }
  }

  void toggleHideBalance() {
    _hideBalance = !_hideBalance;
    notifyListeners();
  }

  void setDisplayCurrency(String currency) {
    _displayCurrency = currency;
    notifyListeners();
  }

  Future<void> loadDashboard({Wallet? seedWallet}) async {
    if (seedWallet != null) _wallet = seedWallet;
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    final walletFuture = _repo.fetchWallet();
    final txFuture = _repo.fetchTransactions();
    final cardsFuture = _repo.fetchCards();
    final reqFuture = _repo.fetchRequests();
    final contactsFuture = _repo.fetchContacts();
    final analyticsFuture = _repo.fetchAnalytics();

    final walletRes = await walletFuture;
    final txRes = await txFuture;
    final cardsRes = await cardsFuture;
    final reqRes = await reqFuture;
    final contactsRes = await contactsFuture;
    final analyticsRes = await analyticsFuture;

    walletRes.fold(onSuccess: (w) => _wallet = w, onFailure: (m, _) => _lastError = m);
    txRes.fold(onSuccess: (list) => _transactions = list, onFailure: (m, _) => _lastError = m);
    cardsRes.fold(onSuccess: (list) => _cards = list, onFailure: (_, __) {});
    reqRes.fold(onSuccess: (list) => _requests = list, onFailure: (_, __) {});
    contactsRes.fold(onSuccess: (list) => _contacts = list, onFailure: (_, __) {});
    analyticsRes.fold(onSuccess: (s) => _analytics = s, onFailure: (_, __) {});

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshTransactions({String? direction, String? category, String? search}) async {
    final res = await _repo.fetchTransactions(direction: direction, category: category, search: search);
    res.fold(
      onSuccess: (list) {
        _transactions = list;
        notifyListeners();
      },
      onFailure: (_, __) {},
    );
  }

  Future<TransactionRecord?> sendMoney({
    required ContactPerson recipient,
    required int amountMinor,
    required String category,
    String note = '',
  }) async {
    final currentWallet = _wallet;
    if (currentWallet == null) return null;

    _lastError = null;
    final res = await _executeTransfer(
      wallet: currentWallet,
      recipientHandle: recipient.handle,
      recipientName: recipient.fullName,
      amountMinor: amountMinor,
      category: category,
      note: note,
    );

    return res.fold(
      onSuccess: (tx) {
        unawaited(loadDashboard());
        return tx;
      },
      onFailure: (message, _) {
        _lastError = message;
        notifyListeners();
        return null;
      },
    );
  }

  Future<bool> topup({required int amountMinor, required String source}) async {
    final res = await _repo.topup(amountMinor: amountMinor, source: source);
    return res.fold(
      onSuccess: (updated) {
        _wallet = updated;
        unawaited(refreshTransactions());
        unawaited(_repo.fetchAnalytics().then((r) => r.fold(onSuccess: (a) {
              _analytics = a;
              notifyListeners();
            }, onFailure: (_, __) {})));
        notifyListeners();
        return true;
      },
      onFailure: (msg, _) {
        _lastError = msg;
        notifyListeners();
        return false;
      },
    );
  }

  Future<void> toggleWalletFreeze() async {
    final current = _wallet;
    if (current == null) return;
    final res = await _repo.toggleFreeze(!current.isFrozen);
    res.fold(
      onSuccess: (updated) {
        _wallet = updated;
        notifyListeners();
      },
      onFailure: (msg, _) {
        _lastError = msg;
        notifyListeners();
      },
    );
  }

  Future<void> updateCard(VirtualCard updated) async {
    final res = await _repo.updateCard(updated);
    res.fold(
      onSuccess: (saved) {
        final idx = _cards.indexWhere((c) => c.id == saved.id);
        if (idx >= 0) _cards[idx] = saved;
        notifyListeners();
      },
      onFailure: (_, __) {},
    );
  }

  Future<void> createCard({
    required String label,
    required String brand,
    required String theme,
    required int monthlyLimitMinor,
  }) async {
    final res = await _repo.createCard(
      label: label,
      brand: brand,
      theme: theme,
      monthlyLimitMinor: monthlyLimitMinor,
    );
    res.fold(
      onSuccess: (card) {
        _cards = <VirtualCard>[..._cards, card];
        notifyListeners();
      },
      onFailure: (_, __) {},
    );
  }

  Future<bool> createPaymentRequest({
    required ContactPerson payer,
    required int amountMinor,
    required String note,
  }) async {
    final res = await _repo.createRequest(payer: payer, amountMinor: amountMinor, note: note);
    return res.fold(
      onSuccess: (req) {
        _requests = <PaymentRequest>[req, ..._requests];
        notifyListeners();
        return true;
      },
      onFailure: (_, __) => false,
    );
  }

  Future<void> respondToRequest({required String requestId, required String action}) async {
    await _repo.respondToRequest(requestId: requestId, action: action);
    await loadDashboard();
  }

  @override
  void dispose() {
    _balanceSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }
}
