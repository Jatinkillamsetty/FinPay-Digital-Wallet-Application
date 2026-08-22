/// Peer-to-peer payment request entity.
class PaymentRequest {
  const PaymentRequest({
    required this.id,
    required this.direction,
    required this.counterpartyName,
    required this.counterpartyHandle,
    required this.counterpartyColor,
    required this.amountMinor,
    required this.currency,
    required this.note,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String direction; // 'incoming' | 'outgoing'
  final String counterpartyName;
  final String counterpartyHandle;
  final String counterpartyColor;
  final int amountMinor;
  final String currency;
  final String note;
  final String status; // 'pending' | 'accepted' | 'declined' | 'cancelled'
  final DateTime createdAt;

  bool get isIncoming => direction == 'incoming';
  bool get isPending => status == 'pending';

  PaymentRequest copyWith({String? status}) => PaymentRequest(
        id: id,
        direction: direction,
        counterpartyName: counterpartyName,
        counterpartyHandle: counterpartyHandle,
        counterpartyColor: counterpartyColor,
        amountMinor: amountMinor,
        currency: currency,
        note: note,
        status: status ?? this.status,
        createdAt: createdAt,
      );
}

class ContactPerson {
  const ContactPerson({
    required this.id,
    required this.fullName,
    required this.handle,
    required this.avatarColorHex,
    this.isFavorite = false,
  });

  final String id;
  final String fullName;
  final String handle;
  final String avatarColorHex;
  final bool isFavorite;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
