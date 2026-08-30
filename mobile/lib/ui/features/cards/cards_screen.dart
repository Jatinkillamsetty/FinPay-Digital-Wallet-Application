import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/finpay_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../core/finpay_surface.dart';
import '../../core/virtual_card_widget.dart';
import '../auth/auth_view_model.dart';
import '../dashboard/wallet_view_model.dart';

/// Interactive virtual metal card carousel with granular security controls.
class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key});

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  final _pageCtrl = PageController(viewportFraction: 0.9);
  int _activeIndex = 0;
  bool _revealLast4Only = true;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _showNewCardDialog(BuildContext context) {
    final labelCtrl = TextEditingController(text: 'Subscriptions');
    String theme = 'emerald';
    String brand = 'VISA';

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext innerCtx, StateSetter setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, MediaQuery.viewInsetsOf(innerCtx).bottom + 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text('Issue Virtual Card', style: Theme.of(innerCtx).textTheme.titleLarge),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Card nickname'),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: <String>['obsidian', 'emerald', 'indigo', 'titanium']
                    .map(
                      (t) => ChoiceChip(
                        label: Text(t[0].toUpperCase() + t.substring(1)),
                        selected: theme == t,
                        onSelected: (_) => setSheetState(() => theme = t),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: <String>['VISA', 'MASTERCARD']
                    .map(
                      (b) => ChoiceChip(
                        label: Text(b),
                        selected: brand == b,
                        onSelected: (_) => setSheetState(() => brand = b),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  await context.read<WalletViewModel>().createCard(
                        label: labelCtrl.text.trim().isEmpty ? 'Virtual Card' : labelCtrl.text.trim(),
                        brand: brand,
                        theme: theme,
                        monthlyLimitMinor: 5000000,
                      );
                  if (innerCtx.mounted) Navigator.of(innerCtx).pop();
                },
                child: const Text('Create Card'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(labelCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WalletViewModel>();
    final user = context.watch<AuthViewModel>().user;
    final cards = vm.cards;
    final activeCard = cards.isNotEmpty ? cards[_activeIndex.clamp(0, cards.length - 1)] : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 110),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Virtual Cards', style: Theme.of(context).textTheme.headlineMedium),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _showNewCardDialog(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New Card'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (cards.isNotEmpty)
          SizedBox(
            height: 215,
            child: PageView.builder(
              controller: _pageCtrl,
              itemCount: cards.length,
              onPageChanged: (idx) => setState(() => _activeIndex = idx),
              itemBuilder: (BuildContext context, int i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: VirtualCardWidget(
                  card: cards[i],
                  holderName: user?.fullName ?? 'Jatin Killamsetty',
                  revealLast4Only: _revealLast4Only,
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (cards.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                tooltip: 'Previous card',
                onPressed: _activeIndex > 0
                    ? () => _pageCtrl.previousPage(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                        )
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Semantics(
                label: 'Card ${_activeIndex + 1} of ${cards.length}',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (int i = 0; i < cards.length; i++)
                      Container(
                        width: i == _activeIndex ? 22 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i == _activeIndex
                              ? FinPayColors.positiveFor(Theme.of(context).colorScheme)
                              : Theme.of(context).colorScheme.outline,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Next card',
                onPressed: _activeIndex < cards.length - 1
                    ? () => _pageCtrl.nextPage(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                        )
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        if (activeCard != null) ...<Widget>[
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _revealLast4Only = !_revealLast4Only),
                    icon: Icon(_revealLast4Only ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    label: Text(_revealLast4Only ? 'Reveal' : 'Mask'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => vm.updateCard(activeCard.copyWith(isFrozen: !activeCard.isFrozen)),
                    icon: Icon(activeCard.isFrozen ? Icons.lock_open_rounded : Icons.ac_unit_rounded),
                    label: Text(activeCard.isFrozen ? 'Unfreeze' : 'Freeze Card'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: FinPaySurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text('Monthly Spend Limit', style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        '${CurrencyFormatter.formatCompactMinor(activeCard.spentThisMonthMinor)} / ${CurrencyFormatter.formatCompactMinor(activeCard.monthlyLimitMinor)}',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: FinPayColors.positiveFor(Theme.of(context).colorScheme),
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 10,
                      value: activeCard.utilization,
                      semanticsLabel: 'Monthly card spend utilization',
                      semanticsValue: '${(activeCard.utilization * 100).round()} percent',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    label: 'Adjust monthly card spending limit',
                    child: Slider(
                      value: (activeCard.monthlyLimitMinor / 100).clamp(10000, 200000),
                      min: 10000,
                      max: 200000,
                      divisions: 19,
                      label: CurrencyFormatter.formatCompactMinor(activeCard.monthlyLimitMinor),
                      semanticFormatterCallback: (double val) =>
                          '${CurrencyFormatter.formatCompactMinor((val * 100).round())} per month',
                      onChanged: (val) => vm.updateCard(
                        activeCard.copyWith(monthlyLimitMinor: (val * 100).round()),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: FinPaySurface(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    title: const Text('Online Payments'),
                    subtitle: const Text('Allow e-commerce & subscription charges'),
                    value: activeCard.onlineEnabled,
                    onChanged: (v) => vm.updateCard(activeCard.copyWith(onlineEnabled: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Contactless / Tap to Pay'),
                    subtitle: const Text('NFC payments at retail terminals'),
                    value: activeCard.contactlessEnabled,
                    onChanged: (v) => vm.updateCard(activeCard.copyWith(contactlessEnabled: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('International Usage'),
                    subtitle: const Text('Zero forex markup on foreign merchants'),
                    value: activeCard.internationalEnabled,
                    onChanged: (v) => vm.updateCard(activeCard.copyWith(internationalEnabled: v)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
