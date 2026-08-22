/// Authenticated FinPay user domain entity.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.handle,
    required this.avatarColorHex,
    this.phone,
    this.kycTier = 'verified',
  });

  final String id;
  final String fullName;
  final String email;
  final String handle;
  final String avatarColorHex;
  final String? phone;
  final String kycTier;

  String get firstName => fullName.split(' ').first;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        email: (json['email'] as String?) ?? '',
        handle: json['handle'] as String,
        avatarColorHex: (json['avatarColor'] as String?) ?? '#00B88A',
        phone: json['phone'] as String?,
        kycTier: (json['kycTier'] as String?) ?? 'verified',
      );
}
