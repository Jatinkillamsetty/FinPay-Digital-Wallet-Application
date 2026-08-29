import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/finpay_colors.dart';
import '../../../core/theme/finpay_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/transaction_record.dart';
import '../../core/finpay_charts.dart';
import '../../core/finpay_surface.dart';
import '../../core/live_status_pill.dart';
import '../accessibility/preferences_view_model.dart';
import '../auth/auth_view_model.dart';
import '../transfers/request_money_screen.dart';
import '../transfers/scan_pay_screen.dart';
import '../transfers/transfer_receipt_sheet.dart';
import '../transfers/transfer_screen.dart';
import 'wallet_view_model.dart';

/// Executive-grade FinPay Home Dashboard with Hero Balance Card, Quick Actions,
/// Recent Contacts, Cash-Flow Sparkline, and Live Activity Feed.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigateTab});

  final ValueChanged<int> onNavigateTab;

  void _showTopupSheet(BuildContext context) {
    final vm = context.read<WalletViewModel>();
    final amounts = <int>[100000, 250000, 500000, 1000000];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text('Add Funds', style: Theme.of(sheetContext).textTheme.titleLarge),
            ),
            const SizedBox(height: 6),
            Text(
              'Instant zero-fee deposit from your linked HDFC Bank account.',
              style: Theme.of(sheetContext).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: amounts
                  .map(
                    (amt) => FilledButton.tonal(
                      onPressed: () async {
                        Navigator.of(sheetContext).pop();
                        final ok = await vm.topup(
                          amountMinor: amt,
                          source: 'HDFC Bank •••• 3018',
                        );
                        if (context.mounted && ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${CurrencyFormatter.formatMinor(amt)} added to your FinPay wallet.',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(CurrencyFormatter.formatCompactMinor(amt)),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletVm = context.watch<WalletViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final prefs = context.watch<PreferencesViewModel>().prefs;
    final scheme = Theme.of(context).colorScheme;
    final wallet = walletVm.wallet;
    final user = authVm.user;

    final displayBalance = wallet == null
        ? 0
        : CurrencyFormatter.convertMinor(
            wallet.balanceMinor,
            wallet.currency,
            walletVm.displayCurrency,
          );

    return RefreshIndicator(
      onRefresh: () => walletVm.loadDashboard(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: <Widget>[
          // Greeting Header
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 22,
                backgroundColor: FinPayColors.fromHex(user?.avatarColorHex ?? '#00B88A'),
                child: Text(
                  user?.initials ?? 'FP',
                  style: const TextStyle(color: FinPayColors.obsidian, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Good day, ${user?.firstName ?? 'there'}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '@${user?.handle ?? 'wallet'} · Verified Account',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              IconButton.outlined(
                tooltip: 'Refresh wallet balance',
                onPressed: () => walletVm.loadDashboard(),
                icon: const Icon(Icons.refresh_rounded),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Accessibility Center',
                onPressed: () => onNavigateTab(4),
                icon: const Icon(Icons.accessibility_new_rounded),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Hero Balance Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: prefs.highContrast
                  ? const LinearGradient(colors: <Color>[Colors.black, Color(0xFF0A1F1A)])
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[Color(0xFF0E172A), Color(0xFF0F2929), Color(0xFF151C38)],
                    ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: prefs.highContrast
                    ? FinPayColors.hcPrimary
                    : FinPayColors.emeraldBright.withAlpha(80),
                width: prefs.highContrast ? 2 : 1.2,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FinPayColors.emerald.withAlpha(35),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    LiveStatusPill(
                      isLive: walletVm.isRealtimeConnected,
                      isDemo: authVm.isDemoMode,
                      reducedMotion: prefs.reducedMotion,
                    ),
                    // Currency Switcher Pills
                    Wrap(
                      spacing: 6,
                      children: <Widget>[
                        for (final entry in const <String, String>{
                          'INR': 'Indian Rupee (INR)',
                          'USD': 'US Dollar (USD)',
                          'EUR': 'Euro (EUR)',
                        }.entries)
                          Semantics(
                            label: 'Display currency ${entry.value}',
                            child: ChoiceChip(
                              label: Text(entry.key),
                              selected: walletVm.displayCurrency == entry.key,
                              onSelected: (_) => walletVm.setDisplayCurrency(entry.key),
                              materialTapTargetSize: MaterialTapTargetSize.padded,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    const Text(
                      'TOTAL BALANCE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: walletVm.hideBalance ? 'Show balance' : 'Hide balance',
                      icon: Icon(
                        walletVm.hideBalance
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white70,
                        size: 20,
                      ),
                      onPressed: walletVm.toggleHideBalance,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Semantics(
                  liveRegion: true,
                  container: true,
                  excludeSemantics: true,
                  label: walletVm.hideBalance
                      ? 'Balance hidden'
                      : 'Available balance ${CurrencyFormatter.formatMinor(displayBalance, currency: walletVm.displayCurrency)}',
                  child: AnimatedSwitcher(
                    duration: prefs.animationDuration(const Duration(milliseconds: 220)),
                    child: Text(
                      CurrencyFormatter.formatMinor(
                        displayBalance,
                        currency: walletVm.displayCurrency,
                        mask: walletVm.hideBalance,
                      ),
                      key: ValueKey<String>('${walletVm.displayCurrency}-${walletVm.hideBalance}-$displayBalance'),
                      style: FinPayTypography.heroBalance(Colors.white, size: 36),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    if (wallet?.isFrozen ?? false)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: FinPayColors.warningDark,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'WALLET FROZEN',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    else
                      Row(
                        children: <Widget>[
                          const Icon(Icons.trending_up_rounded, color: FinPayColors.emeraldBright, size: 16),
                          const SizedBox(width: 5),
                          Text(
                            'Savings rate ${walletVm.analytics?.savingsRatePct ?? 0}% this month',
                            style: const TextStyle(color: FinPayColors.emeraldBright, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        final isFrozen = wallet?.isFrozen ?? false;
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext dCtx) => AlertDialog(
                            title: Text(isFrozen ? 'Unfreeze Wallet?' : 'Freeze Wallet?'),
                            content: Text(
                              isFrozen
                                  ? 'Transfers and card payments will resume immediately.'
                                  : 'Outgoing transfers and withdrawals will be paused until you unfreeze.',
                            ),
                            actions: <Widget>[
                              TextButton(
                                onPressed: () => Navigator.of(dCtx).pop(false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(dCtx).pop(true),
                                child: Text(isFrozen ? 'Unfreeze' : 'Freeze'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await walletVm.toggleWalletFreeze();
                        }
                      },
                      style: TextButton.styleFrom(foregroundColor: Colors.white),
                      icon: Icon(
                        (wallet?.isFrozen ?? false) ? Icons.lock_open_rounded : Icons.ac_unit_rounded,
                        size: 16,
                      ),
                      label: Text((wallet?.isFrozen ?? false) ? 'Unfreeze' : 'Freeze'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Quick Actions Grid
          FinPaySurface(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                Expanded(
                  child: FinPayQuickAction(
                    icon: Icons.north_east_rounded,
                    label: 'Send',
                    large: prefs.largeTouchTargets,
                    accentColor: FinPayColors.positiveFor(scheme),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const TransferScreen()),
                    ),
                  ),
                ),
                Expanded(
                  child: FinPayQuickAction(
                    icon: Icons.south_west_rounded,
                    label: 'Request',
                    large: prefs.largeTouchTargets,
                    accentColor: FinPayColors.indigoFor(scheme),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const RequestMoneyScreen()),
                    ),
                  ),
                ),
                Expanded(
                  child: FinPayQuickAction(
                    icon: Icons.add_rounded,
                    label: 'Add Funds',
                    large: prefs.largeTouchTargets,
                    accentColor: FinPayColors.readableAccent(const Color(0xFF06B6D4), scheme),
                    onPressed: () => _showTopupSheet(context),
                  ),
                ),
                Expanded(
                  child: FinPayQuickAction(
                    icon: Icons.qr_code_scanner_rounded,
                    label: 'Scan QR',
                    large: prefs.largeTouchTargets,
                    accentColor: FinPayColors.readableAccent(const Color(0xFFD97706), scheme),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const ScanPayScreen()),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Pending Money Request Banner
          if (walletVm.pendingIncomingRequestsCount > 0) ...<Widget>[
            FinPaySurface(
              borderColor: FinPayColors.indigoSoft.withAlpha(140),
              color: FinPayColors.indigo.withAlpha(24),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RequestMoneyScreen()),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.notifications_active_rounded, color: FinPayColors.indigoFor(scheme)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${walletVm.pendingIncomingRequestsCount} pending payment request waiting for your review.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            const SizedBox(height: 22),
          ],

          // Quick Send Contacts Carousel
          if (!prefs.simplifiedMode) ...<Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text('Quick Send', style: Theme.of(context).textTheme.titleMedium),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TransferScreen()),
                  ),
                  child: const Text('All contacts'),
                ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 96),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (int idx = 0; idx < walletVm.contacts.length; idx++) ...<Widget>[
                      Builder(
                        builder: (BuildContext context) {
                          final contact = walletVm.contacts[idx];
                          final color = FinPayColors.fromHex(contact.avatarColorHex);
                          final badgeInk = FinPayColors.onColor(color);
                          return Semantics(
                            button: true,
                            excludeSemantics: true,
                            label: 'Send money to ${contact.fullName}',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => TransferScreen(initialRecipient: contact),
                                ),
                              ),
                              child: SizedBox(
                                width: 72,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      CircleAvatar(
                                        radius: 26,
                                        backgroundColor: color,
                                        child: Text(
                                          contact.initials,
                                          style: TextStyle(color: badgeInk, fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        contact.fullName.split(' ').first,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurface),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (idx < walletVm.contacts.length - 1) const SizedBox(width: 12),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Cash Flow Snapshot
          if (walletVm.analytics != null && !prefs.simplifiedMode) ...<Widget>[
            FinPaySurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text('Weekly Cash Flow', style: Theme.of(context).textTheme.titleMedium),
                      TextButton(
                        onPressed: () => onNavigateTab(3),
                        child: const Text('Full report'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CashFlowChart(points: walletVm.analytics!.dailySeries, height: 155),
                ],
              ),
            ),
            const SizedBox(height: 22),
          ],

          // Recent Activity
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text('Recent Activity', style: Theme.of(context).textTheme.titleMedium),
              ),
              TextButton(
                onPressed: () => onNavigateTab(1),
                child: const Text('See ledger'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FinPaySurface(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: walletVm.transactions
                  .take(5)
                  .map((tx) => _TransactionTile(tx: tx))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx});
  final TransactionRecord tx;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final catColor = FinPayColors.forCategory(tx.category);
    final amountText = CurrencyFormatter.formatMinor(
      tx.amountMinor,
      currency: tx.currency,
      showSign: true,
      isCredit: tx.isCredit,
    );

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '${tx.counterpartyName}, $amountText, ${tx.note}, ${CurrencyFormatter.formatRelativeDate(tx.createdAt)}',
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => TransferReceiptSheet(transaction: tx),
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: catColor.withAlpha(32),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            tx.isCredit ? Icons.south_west_rounded : Icons.north_east_rounded,
            color: catColor,
            size: 20,
          ),
        ),
        title: Text(
          tx.counterpartyName,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${tx.note.isNotEmpty ? tx.note : tx.category} · ${CurrencyFormatter.formatRelativeDate(tx.createdAt)}',
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          amountText,
          style: FinPayTypography.moneyMedium(
            tx.isCredit ? FinPayColors.positiveFor(scheme) : scheme.onSurface,
            size: 15,
          ),
        ),
      ),
    );
  }
}
