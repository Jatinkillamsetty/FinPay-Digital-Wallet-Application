/// Virtual debit card domain entity with granular spending controls.
class VirtualCard {
  const VirtualCard({
    required this.id,
    required this.label,
    required this.brand,
    required this.theme,
    required this.last4,
    required this.maskedNumber,
    required this.expiryMonth,
    required this.expiryYear,
    required this.isFrozen,
    required this.onlineEnabled,
    required this.contactlessEnabled,
    required this.internationalEnabled,
    required this.monthlyLimitMinor,
    required this.spentThisMonthMinor,
  });

  final String id;
  final String label;
  final String brand;
  final String theme; // 'obsidian' | 'emerald' | 'indigo' | 'titanium'
  final String last4;
  final String maskedNumber;
  final int expiryMonth;
  final int expiryYear;
  final bool isFrozen;
  final bool onlineEnabled;
  final bool contactlessEnabled;
  final bool internationalEnabled;
  final int monthlyLimitMinor;
  final int spentThisMonthMinor;

  String get formattedExpiry =>
      '${expiryMonth.toString().padLeft(2, '0')}/${(expiryYear % 100).toString().padLeft(2, '0')}';

  double get utilization =>
      monthlyLimitMinor > 0 ? (spentThisMonthMinor / monthlyLimitMinor).clamp(0.0, 1.0) : 0.0;

  VirtualCard copyWith({
    bool? isFrozen,
    bool? onlineEnabled,
    bool? contactlessEnabled,
    bool? internationalEnabled,
    int? monthlyLimitMinor,
  }) =>
      VirtualCard(
        id: id,
        label: label,
        brand: brand,
        theme: theme,
        last4: last4,
        maskedNumber: maskedNumber,
        expiryMonth: expiryMonth,
        expiryYear: expiryYear,
        isFrozen: isFrozen ?? this.isFrozen,
        onlineEnabled: onlineEnabled ?? this.onlineEnabled,
        contactlessEnabled: contactlessEnabled ?? this.contactlessEnabled,
        internationalEnabled: internationalEnabled ?? this.internationalEnabled,
        monthlyLimitMinor: monthlyLimitMinor ?? this.monthlyLimitMinor,
        spentThisMonthMinor: spentThisMonthMinor,
      );

  factory VirtualCard.fromJson(Map<String, dynamic> json) => VirtualCard(
        id: json['id'] as String,
        label: json['label'] as String,
        brand: (json['brand'] as String?) ?? 'VISA',
        theme: (json['theme'] as String?) ?? 'obsidian',
        last4: json['last4'] as String,
        maskedNumber: json['maskedNumber'] as String,
        expiryMonth: (json['expiryMonth'] as num).toInt(),
        expiryYear: (json['expiryYear'] as num).toInt(),
        isFrozen: (json['isFrozen'] as bool?) ?? false,
        onlineEnabled: (json['onlineEnabled'] as bool?) ?? true,
        contactlessEnabled: (json['contactlessEnabled'] as bool?) ?? true,
        internationalEnabled: (json['internationalEnabled'] as bool?) ?? false,
        monthlyLimitMinor: (json['monthlyLimitMinor'] as num).toInt(),
        spentThisMonthMinor: (json['spentThisMonthMinor'] as num?)?.toInt() ?? 0,
      );
}
