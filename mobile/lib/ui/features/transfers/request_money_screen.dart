import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/finpay_colors.dart';
import '../../../core/theme/finpay_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../core/finpay_surface.dart';
import '../dashboard/wallet_view_model.dart';

/// Create and settle peer-to-peer payment requests / bill splits.
class RequestMoneyScreen extends StatefulWidget {
  const RequestMoneyScreen({super.key});

  @override
  State<RequestMoneyScreen> createState() => _RequestMoneyScreenState();
}

class _RequestMoneyScreenState extends State<RequestMoneyScreen> {
  final _amountCtrl = TextEditingController(text: '750');
  final _noteCtrl = TextEditingController();
  int _selectedContactIndex = 0;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WalletViewModel>();
    final contacts = vm.contacts;

    return Scaffold(
      appBar: AppBar(title: const Text('Money Requests')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          FinPaySurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text('Request from a contact', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                if (contacts.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (int i = 0; i < contacts.length; i++)
                        ChoiceChip(
                          label: Text(contacts[i].fullName.split(' ').first),
                          selected: _selectedContactIndex == i,
                          onSelected: (_) => setState(() => _selectedContactIndex = i),
                        ),
                    ],
                  ),
                const SizedBox(height: 14),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount (INR)',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    hintText: 'e.g. Dinner split',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: contacts.isEmpty
                      ? null
                      : () async {
                          final major = double.tryParse(_amountCtrl.text.trim()) ?? 0;
                          if (major <= 0) return;
                          await vm.createPaymentRequest(
                            payer: contacts[_selectedContactIndex],
                            amountMinor: (major * 100).round(),
                            note: _noteCtrl.text.trim().isEmpty
                                ? 'Payment request'
                                : _noteCtrl.text.trim(),
                          );
                          _noteCtrl.clear();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Payment request sent.')),
                            );
                          }
                        },
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Send Request'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('Active Requests', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          for (final req in vm.requests) ...<Widget>[
            FinPaySurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      CircleAvatar(
                        backgroundColor: FinPayColors.fromHex(req.counterpartyColor),
                        child: Text(
                          req.counterpartyName.isNotEmpty ? req.counterpartyName[0].toUpperCase() : '?',
                          style: TextStyle(
                            color: FinPayColors.onColor(FinPayColors.fromHex(req.counterpartyColor)),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              req.isIncoming
                                  ? '${req.counterpartyName} requested'
                                  : 'Requested from ${req.counterpartyName}',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(req.note, style: Theme.of(context).textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatMinor(req.amountMinor, currency: req.currency),
                        style: FinPayTypography.moneyMedium(Theme.of(context).colorScheme.onSurface),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (req.isPending && req.isIncoming)
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => vm.respondToRequest(requestId: req.id, action: 'decline'),
                            child: const Text('Decline'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => vm.respondToRequest(requestId: req.id, action: 'accept'),
                            child: const Text('Pay Now'),
                          ),
                        ),
                      ],
                    )
                  else
                    Align(
                      alignment: Alignment.centerRight,
                      child: Chip(
                        label: Text(req.status.toUpperCase()),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
