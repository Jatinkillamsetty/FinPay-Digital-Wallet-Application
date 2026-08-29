import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/finpay_colors.dart';
import '../../../core/theme/finpay_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/payment_request.dart';
import '../../core/finpay_surface.dart';
import '../../core/numeric_keypad.dart';
import '../accessibility/preferences_view_model.dart';
import '../dashboard/wallet_view_model.dart';
import 'transfer_receipt_sheet.dart';

/// WCAG-centered 3-step Send Money flow: Recipient -> Amount -> Review & Confirm.
class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key, this.initialRecipient});

  final ContactPerson? initialRecipient;

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  int _step = 0;
  ContactPerson? _recipient;
  String _amountInput = '500';
  String _category = 'transfer';
  final _noteCtrl = TextEditingController();
  bool _isSubmitting = false;

  static const List<String> _categories = <String>[
    'transfer', 'food', 'shopping', 'bills', 'travel', 'health',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialRecipient != null) {
      _recipient = widget.initialRecipient;
      _step = 1;
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _amountMinor {
    final parsed = double.tryParse(_amountInput);
    if (parsed == null || parsed <= 0) return 0;
    return (parsed * 100).round();
  }

  void _onDigit(String digit) {
    setState(() {
      if (digit == '.') {
        if (_amountInput.contains('.')) return;
        _amountInput = _amountInput.isEmpty ? '0.' : '$_amountInput.';
        return;
      }
      if (_amountInput == '0') {
        _amountInput = digit;
        return;
      }
      final parts = _amountInput.split('.');
      if (parts.length == 2 && parts[1].length >= 2) return;
      if (_amountInput.length >= 9) return;
      _amountInput = '$_amountInput$digit';
    });
  }

  void _onBackspace() {
    setState(() {
      if (_amountInput.isNotEmpty) {
        _amountInput = _amountInput.substring(0, _amountInput.length - 1);
      }
    });
  }

  Future<void> _confirmAndSend() async {
    final recipient = _recipient;
    if (recipient == null || _amountMinor <= 0) return;
    setState(() => _isSubmitting = true);

    final vm = context.read<WalletViewModel>();
    final tx = await vm.sendMoney(
      recipient: recipient,
      amountMinor: _amountMinor,
      category: _category,
      note: _noteCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (tx == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.lastError ?? 'Transfer could not be completed.')),
      );
      return;
    }

    Navigator.of(context).pop();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => TransferReceiptSheet(transaction: tx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WalletViewModel>();
    final prefs = context.watch<PreferencesViewModel>().prefs;
    final scheme = Theme.of(context).colorScheme;
    final availableMinor = vm.wallet?.balanceMinor ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          switch (_step) {
            0 => 'Select Recipient',
            1 => 'Enter Amount',
            _ => 'Review & Confirm',
          },
        ),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_step > 0 && widget.initialRecipient == null) {
              setState(() => _step -= 1);
            } else if (_step == 2 && widget.initialRecipient != null) {
              setState(() => _step = 1);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Clear accessible step progress indicator
              Semantics(
                label: 'Step ${_step + 1} of 3',
                excludeSemantics: true,
                child: Row(
                  children: <Widget>[
                    for (int i = 0; i < 3; i++)
                      Expanded(
                        child: Container(
                          height: 5,
                          margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                          decoration: BoxDecoration(
                            color: i <= _step ? scheme.primary : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: switch (_step) {
                  0 => _buildRecipientStep(vm),
                  1 => _buildAmountStep(availableMinor, prefs.largeTouchTargets),
                  _ => _buildConfirmStep(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecipientStep(WalletViewModel vm) {
    return ListView.separated(
      itemCount: vm.contacts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int i) {
        final c = vm.contacts[i];
        final color = FinPayColors.fromHex(c.avatarColorHex);
        return FinPaySurface(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          onTap: () => setState(() {
            _recipient = c;
            _step = 1;
          }),
          semanticLabel: 'Send to ${c.fullName}, handle @${c.handle}',
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 23,
                backgroundColor: color,
                child: Text(
                  c.initials,
                  style: TextStyle(color: FinPayColors.onColor(color), fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(c.fullName, style: Theme.of(context).textTheme.titleMedium),
                    Text('@${c.handle}', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAmountStep(int availableMinor, bool largeTargets) {
    final recipient = _recipient!;
    final scheme = Theme.of(context).colorScheme;
    final overBalance = _amountMinor > availableMinor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FinPaySurface(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                backgroundColor: FinPayColors.fromHex(recipient.avatarColorHex).withAlpha(38),
                child: Text(recipient.initials),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(recipient.fullName, style: Theme.of(context).textTheme.titleMedium),
                    Text('@${recipient.handle}', style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _step = 0),
                child: const Text('Change'),
              ),
            ],
          ),
        ),
        const Spacer(),
        Semantics(
          liveRegion: true,
          container: true,
          excludeSemantics: true,
          label: 'Transfer amount ${CurrencyFormatter.formatMinor(_amountMinor)}',
          child: Text(
            CurrencyFormatter.formatMinor(_amountMinor),
            textAlign: TextAlign.center,
            style: FinPayTypography.heroBalance(
              overBalance ? scheme.error : scheme.onSurface,
              size: 44,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          overBalance
              ? 'Amount exceeds available balance (${CurrencyFormatter.formatMinor(availableMinor)})'
              : 'Available: ${CurrencyFormatter.formatMinor(availableMinor)} · Zero fee',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: overBalance ? scheme.error : scheme.onSurface.withAlpha(170),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: <String>['250', '500', '1000', '2500']
              .map(
                (amt) => ActionChip(
                  label: Text('₹$amt'),
                  onPressed: () => setState(() => _amountInput = amt),
                ),
              )
              .toList(),
        ),
        const Spacer(),
        FinPayNumericKeypad(
          onDigit: _onDigit,
          onBackspace: _onBackspace,
          largeTargets: largeTargets,
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: (_amountMinor > 0 && !overBalance) ? () => setState(() => _step = 2) : null,
          child: const Text('Review Transfer'),
        ),
      ],
    );
  }

  Widget _buildConfirmStep() {
    final recipient = _recipient!;
    return ListView(
      children: <Widget>[
        FinPaySurface(
          child: Column(
            children: <Widget>[
              Text('You are sending', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 6),
              Text(
                CurrencyFormatter.formatMinor(_amountMinor),
                style: FinPayTypography.heroBalance(Theme.of(context).colorScheme.primary, size: 38),
              ),
              const SizedBox(height: 6),
              Text(
                'to ${recipient.fullName} (@${recipient.handle})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Divider(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text('Network Fee'),
                  Text(
                    '₹0.00 (Free)',
                    style: TextStyle(
                      color: FinPayColors.positiveFor(Theme.of(context).colorScheme),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('Estimated Arrival'),
                  Text('Instant', style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Category', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _categories
              .map(
                (cat) => ChoiceChip(
                  label: Text(cat[0].toUpperCase() + cat.substring(1)),
                  selected: _category == cat,
                  onSelected: (_) => setState(() => _category = cat),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _noteCtrl,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'Add a note (optional)',
            hintText: 'e.g. Lunch split, rent, gift',
            prefixIcon: Icon(Icons.edit_note_rounded),
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: _isSubmitting ? null : _confirmAndSend,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.verified_user_rounded),
          label: Text(_isSubmitting ? 'Processing Securely...' : 'Confirm & Send Money'),
        ),
      ],
    );
  }
}
