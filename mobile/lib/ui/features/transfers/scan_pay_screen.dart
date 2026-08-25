import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/finpay_qr_painter.dart';
import '../../core/finpay_surface.dart';
import '../auth/auth_view_model.dart';
import '../dashboard/wallet_view_model.dart';
import 'transfer_screen.dart';

/// Accessible Scan & Pay screen featuring user's high-contrast vector QR code
/// and a screen-reader-friendly handle entry fallback.
class ScanPayScreen extends StatelessWidget {
  const ScanPayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final contacts = context.watch<WalletViewModel>().contacts;
    final handle = '@${user?.handle ?? 'finpay'}';

    return Scaffold(
      appBar: AppBar(title: const Text('Scan & Pay')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          FinPaySurface(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: <Widget>[
                Text(
                  'Your FinPay QR',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Show this code to receive instant zero-fee payments.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                FinPayQrView(payload: 'finpay://pay?handle=${user?.handle ?? 'jatin'}'),
                const SizedBox(height: 20),
                Text(
                  user?.fullName ?? 'FinPay Member',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(handle, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: handle));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Copied $handle to clipboard.')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy @handle'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TransferScreen(
                  initialRecipient: contacts.isNotEmpty ? contacts.first : null,
                ),
              ),
            ),
            icon: const Icon(Icons.keyboard_rounded),
            label: const Text('Enter @handle Manually (Accessible Fallback)'),
          ),
        ],
      ),
    );
  }
}
