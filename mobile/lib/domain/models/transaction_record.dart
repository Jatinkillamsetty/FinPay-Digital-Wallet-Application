/// Immutable double-entry ledger transaction record.
class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.referenceCode,
    required this.type,
    required this.direction,
    required this.status,
    required this.amountMinor,
    required this.feeMinor,
    required this.currency,
    required this.category,
    required this.note,
    required this.counterpartyName,
    required this.createdAt,
    this.counterpartyHandle,
  });

  final String id;
  final String referenceCode;
  final String type;
  final String direction; // 'credit' | 'debit'
  final String status;
  final int amountMinor;
  final int feeMinor;
  final String currency;
  final String category;
  final String note;
  final String counterpartyName;
  final String? counterpartyHandle;
  final DateTime createdAt;

  bool get isCredit => direction == 'credit';

  factory TransactionRecord.fromJson(Map<String, dynamic> json) => TransactionRecord(
        id: json['id'] as String,
        referenceCode: json['referenceCode'] as String,
        type: (json['type'] as String?) ?? 'transfer',
        direction: (json['direction'] as String?) ?? 'debit',
        status: (json['status'] as String?) ?? 'completed',
        amountMinor: (json['amountMinor'] as num).toInt(),
        feeMinor: (json['feeMinor'] as num?)?.toInt() ?? 0,
        currency: (json['currency'] as String?) ?? 'INR',
        category: (json['category'] as String?) ?? 'transfer',
        note: (json['note'] as String?) ?? '',
        counterpartyName: (json['counterpartyName'] as String?) ?? 'FinPay User',
        counterpartyHandle: json['counterpartyHandle'] as String?,
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
      );
}
