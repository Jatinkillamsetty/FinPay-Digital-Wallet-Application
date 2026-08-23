import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../core/config/app_config.dart';

/// Live balance event emitted by the FinPay WebSocket hub.
class BalanceUpdateEvent {
  const BalanceUpdateEvent({
    required this.balanceMinor,
    required this.currency,
    required this.version,
    required this.reason,
  });

  final int balanceMinor;
  final String currency;
  final int version;
  final String reason;
}

/// Manages WebSocket subscription for real-time wallet balance pushes.
class RealtimeService {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  final _balanceController = StreamController<BalanceUpdateEvent>.broadcast();
  final _statusController = StreamController<bool>.broadcast();

  Stream<BalanceUpdateEvent> get balanceUpdates => _balanceController.stream;
  Stream<bool> get connectionStatus => _statusController.stream;

  void connect(String accessToken) {
    disconnect();
    try {
      final uri = Uri.parse('${AppConfig.wsBaseUrl}?token=$accessToken');
      _channel = WebSocketChannel.connect(uri);
      _statusController.add(true);
      _subscription = _channel!.stream.listen(
        (dynamic raw) {
          final parsed = jsonDecode(raw as String) as Map<String, dynamic>;
          if (parsed['event'] == 'balance_updated') {
            final data = parsed['data'] as Map<String, dynamic>;
            _balanceController.add(
              BalanceUpdateEvent(
                balanceMinor: (data['balanceMinor'] as num).toInt(),
                currency: (data['currency'] as String?) ?? 'INR',
                version: (data['version'] as num?)?.toInt() ?? 1,
                reason: (data['reason'] as String?) ?? 'transaction',
              ),
            );
          }
        },
        onError: (_) => _statusController.add(false),
        onDone: () => _statusController.add(false),
      );
    } catch (_) {
      _statusController.add(false);
    }
  }

  void disconnect() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
    _statusController.add(false);
  }

  void dispose() {
    disconnect();
    _balanceController.close();
    _statusController.close();
  }
}
