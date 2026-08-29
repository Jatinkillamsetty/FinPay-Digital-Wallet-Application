import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/finpay_colors.dart';
import '../../../core/theme/finpay_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../core/finpay_surface.dart';
import '../dashboard/wallet_view_model.dart';
import '../transfers/transfer_receipt_sheet.dart';

/// Filterable, searchable transaction ledger with instant receipt drill-down.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchCtrl = TextEditingController();
  String _direction = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilters() {
    context.read<WalletViewModel>().refreshTransactions(
          direction: _direction,
          search: _searchCtrl.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WalletViewModel>();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: <Widget>[
        Semantics(
          header: true,
          child: Text('Activity Ledger', style: Theme.of(context).textTheme.headlineMedium),
        ),
        const SizedBox(height: 6),
        Text(
          'Every transfer is backed by immutable double-entry ledger records.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => _applyFilters(),
          decoration: InputDecoration(
            hintText: 'Search by name, note, or reference ID',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchCtrl.clear();
                      _applyFilters();
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: <String, String>{
            'all': 'All',
            'credit': 'Money In',
            'debit': 'Money Out',
          }.entries.map((entry) {
            return ChoiceChip(
              label: Text(entry.value),
              selected: _direction == entry.key,
              onSelected: (_) {
                setState(() => _direction = entry.key);
                _applyFilters();
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        if (vm.transactions.isEmpty)
          FinPaySurface(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: <Widget>[
                Icon(Icons.receipt_long_outlined, size: 42, color: scheme.onSurfaceVariant),
                const SizedBox(height: 10),
                Text('No matching transactions', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('Try adjusting your search or filter.', style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          )
        else
          FinPaySurface(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < vm.transactions.length; i++) ...<Widget>[
                  Builder(
                    builder: (BuildContext ctx) {
                      final tx = vm.transactions[i];
                      final color = FinPayColors.forCategory(tx.category);
                      final formatted = CurrencyFormatter.formatMinor(
                        tx.amountMinor,
                        currency: tx.currency,
                        showSign: true,
                        isCredit: tx.isCredit,
                      );
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        onTap: () => showModalBottomSheet<void>(
                          context: ctx,
                          showDragHandle: true,
                          isScrollControlled: true,
                          builder: (_) => TransferReceiptSheet(transaction: tx),
                        ),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color.withAlpha(32),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            tx.isCredit ? Icons.south_west_rounded : Icons.north_east_rounded,
                            color: color,
                          ),
                        ),
                        title: Text(
                          tx.counterpartyName,
                          style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('${tx.referenceCode} · ${CurrencyFormatter.formatRelativeDate(tx.createdAt)}'),
                        trailing: Text(
                          formatted,
                          style: FinPayTypography.moneyMedium(
                            tx.isCredit ? FinPayColors.positiveFor(scheme) : scheme.onSurface,
                            size: 15,
                          ),
                        ),
                      );
                    },
                  ),
                  if (i < vm.transactions.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
