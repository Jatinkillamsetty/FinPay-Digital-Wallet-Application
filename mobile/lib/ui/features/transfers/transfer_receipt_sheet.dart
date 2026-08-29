import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/finpay_colors.dart';
import '../../../core/theme/finpay_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/transaction_record.dart';

/// Polished digital receipt sheet for completed transfers and ledger entries.
class TransferReceiptSheet extends StatelessWidget {
  const TransferReceiptSheet({super.key, required this.transaction});

  final TransactionRecord transaction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final amountText = CurrencyFormatter.formatMinor(
      transaction.amountMinor,
      currency: transaction.currency,
      showSign: true,
      isCredit: transaction.isCredit,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: FinPayColors.emerald.withAlpha(32),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: FinPayColors.positiveFor(scheme),
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              liveRegion: true,
              container: true,
              child: Text(
                transaction.isCredit ? 'Payment Received' : 'Transfer Completed',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              amountText,
              textAlign: TextAlign.center,
              style: FinPayTypography.heroBalance(
                transaction.isCredit ? FinPayColors.positiveFor(scheme) : scheme.onSurface,
                size: 34,
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: scheme.outline),
              ),
              child: Column(
                children: <Widget>[
                  _ReceiptRow(label: 'Counterparty', value: transaction.counterpartyName),
                  const Divider(height: 20),
                  _ReceiptRow(label: 'Reference ID', value: transaction.referenceCode),
                  const Divider(height: 20),
                  _ReceiptRow(label: 'Category', value: transaction.category.toUpperCase()),
                  const Divider(height: 20),
                  _ReceiptRow(label: 'Fee', value: CurrencyFormatter.formatMinor(transaction.feeMinor, currency: transaction.currency)),
                  const Divider(height: 20),
                  _ReceiptRow(label: 'Status', value: transaction.status.toUpperCase()),
                  if (transaction.note.isNotEmpty) ...<Widget>[
                    const Divider(height: 20),
                    _ReceiptRow(label: 'Note', value: transaction.note),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: transaction.referenceCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Reference ID copied to clipboard.')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy Ref'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
