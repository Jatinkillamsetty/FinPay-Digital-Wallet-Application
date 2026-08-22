import 'package:intl/intl.dart';

/// Integer minor-unit currency formatter matching the backend ledger format.
class CurrencyFormatter {
  const CurrencyFormatter._();

  static const Map<String, String> _symbols = <String, String>{
    'INR': '₹',
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
  };

  static const Map<String, double> _ratesFromInr = <String, double>{
    'INR': 1.0,
    'USD': 0.012,
    'EUR': 0.011,
    'GBP': 0.0094,
  };

  static String symbolFor(String currency) => _symbols[currency] ?? '$currency ';

  static String formatMinor(
    int amountMinor, {
    String currency = 'INR',
    bool showSign = false,
    bool isCredit = true,
    bool mask = false,
  }) {
    if (mask) {
      return '${symbolFor(currency)}••••••';
    }
    final major = amountMinor / 100.0;
    final locale = currency == 'INR' ? 'en_IN' : 'en_US';
    final formatter = NumberFormat.currency(
      locale: locale,
      symbol: symbolFor(currency),
      decimalDigits: 2,
    );
    final formatted = formatter.format(major.abs());
    if (!showSign) return formatted;
    return isCredit ? '+$formatted' : '-$formatted';
  }

  static String formatCompactMinor(int amountMinor, {String currency = 'INR'}) {
    final major = amountMinor / 100.0;
    if (major >= 100000 && currency == 'INR') {
      return '${symbolFor(currency)}${(major / 100000).toStringAsFixed(1)}L';
    }
    if (major >= 1000) {
      return '${symbolFor(currency)}${(major / 1000).toStringAsFixed(1)}K';
    }
    return '${symbolFor(currency)}${major.toStringAsFixed(0)}';
  }

  static int convertMinor(int amountMinor, String fromCurrency, String toCurrency) {
    if (fromCurrency == toCurrency) return amountMinor;
    final fromRate = _ratesFromInr[fromCurrency] ?? 1.0;
    final toRate = _ratesFromInr[toCurrency] ?? 1.0;
    final inInr = amountMinor / fromRate;
    return (inInr * toRate).round();
  }

  static String formatRelativeDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays == 0) return 'Today, ${DateFormat.jm().format(dt)}';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('d MMM yyyy').format(dt);
  }
}
