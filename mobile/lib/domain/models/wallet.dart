/// Digital wallet aggregate holding balance in integer minor units.
class Wallet {
  const Wallet({
    required this.id,
    required this.currency,
    required this.balanceMinor,
    required this.dailyLimitMinor,
    required this.singleLimitMinor,
    required this.isFrozen,
    required this.version,
  });

  final String id;
  final String currency;
  final int balanceMinor;
  final int dailyLimitMinor;
  final int singleLimitMinor;
  final bool isFrozen;
  final int version;

  Wallet copyWith({
    int? balanceMinor,
    String? currency,
    int? dailyLimitMinor,
    int? singleLimitMinor,
    bool? isFrozen,
    int? version,
  }) =>
      Wallet(
        id: id,
        currency: currency ?? this.currency,
        balanceMinor: balanceMinor ?? this.balanceMinor,
        dailyLimitMinor: dailyLimitMinor ?? this.dailyLimitMinor,
        singleLimitMinor: singleLimitMinor ?? this.singleLimitMinor,
        isFrozen: isFrozen ?? this.isFrozen,
        version: version ?? this.version,
      );

  factory Wallet.fromJson(Map<String, dynamic> json) => Wallet(
        id: json['id'] as String,
        currency: (json['currency'] as String?) ?? 'INR',
        balanceMinor: (json['balanceMinor'] as num).toInt(),
        dailyLimitMinor: (json['dailyLimitMinor'] as num?)?.toInt() ?? 10000000,
        singleLimitMinor: (json['singleLimitMinor'] as num?)?.toInt() ?? 2500000,
        isFrozen: (json['isFrozen'] as bool?) ?? false,
        version: (json['version'] as num?)?.toInt() ?? 1,
      );
}
