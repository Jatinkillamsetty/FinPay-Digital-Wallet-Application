import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../accessibility/accessibility_center_screen.dart';
import '../analytics/analytics_screen.dart';
import '../cards/cards_screen.dart';
import '../transactions/transactions_screen.dart';
import 'home_screen.dart';
import 'wallet_view_model.dart';

/// Responsive adaptive shell: bottom NavigationBar on phones,
/// NavigationRail + centered spacious layout on tablets & desktop.
class AdaptiveShell extends StatefulWidget {
  const AdaptiveShell({super.key});

  @override
  State<AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends State<AdaptiveShell> {
  int _selectedIndex = 0;

  static const List<NavigationDestination> _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: 'Activity',
    ),
    NavigationDestination(
      icon: Icon(Icons.credit_card_outlined),
      selectedIcon: Icon(Icons.credit_card_rounded),
      label: 'Cards',
    ),
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights_rounded),
      label: 'Insights',
    ),
    NavigationDestination(
      icon: Icon(Icons.accessibility_new_outlined),
      selectedIcon: Icon(Icons.accessibility_new_rounded),
      label: 'Access',
    ),
  ];

  void _selectTab(int idx) => setState(() => _selectedIndex = idx);

  Widget _buildBody() => switch (_selectedIndex) {
        0 => HomeScreen(onNavigateTab: _selectTab),
        1 => const TransactionsScreen(),
        2 => const CardsScreen(),
        3 => const AnalyticsScreen(),
        _ => const AccessibilityCenterScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 820;
    final walletVm = context.watch<WalletViewModel>();

    if (useRail) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 20),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
              ),
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: d.icon,
                      selectedIcon: d.selectedIcon,
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: walletVm.isLoading && walletVm.wallet == null
                  ? const Center(
                      child: CircularProgressIndicator(semanticsLabel: 'Loading FinPay wallet'),
                    )
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: _buildBody(),
                      ),
                    ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: walletVm.isLoading && walletVm.wallet == null
            ? const Center(child: CircularProgressIndicator())
            : _buildBody(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: _destinations,
      ),
    );
  }
}
