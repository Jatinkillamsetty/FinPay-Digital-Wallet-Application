/// Accessible form validators with clear, actionable recovery messages.
class InputValidators {
  const InputValidators._();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _handleRegex = RegExp(r'^[a-z0-9._-]{3,24}$');

  static String? email(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Enter your email address.';
    if (!_emailRegex.hasMatch(trimmed)) return 'Enter a valid email like name@domain.com.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Include at least one uppercase letter.';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Include at least one number.';
    return null;
  }

  static String? fullName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length < 2) return 'Enter your full name (at least 2 letters).';
    return null;
  }

  static String? handle(String? value) {
    final cleaned = (value ?? '').trim().toLowerCase().replaceFirst('@', '');
    if (!_handleRegex.hasMatch(cleaned)) {
      return 'Handle must be 3–24 letters, numbers, dots, or underscores.';
    }
    return null;
  }

  static String? transferAmount(int amountMinor, int availableMinor, int singleLimitMinor) {
    if (amountMinor <= 0) return 'Enter an amount greater than zero.';
    if (amountMinor > singleLimitMinor) return 'Amount exceeds your single transfer limit.';
    if (amountMinor > availableMinor) return 'Insufficient balance for this transfer.';
    return null;
  }
}
