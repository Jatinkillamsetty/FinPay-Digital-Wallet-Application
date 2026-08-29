import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/finpay_colors.dart';
import '../../../core/theme/finpay_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../core/finpay_charts.dart';
import '../../core/finpay_surface.dart';
import '../dashboard/wallet_view_model.dart';

/// Executive financial insights screen with cash-flow trend and category breakdown.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final summary = context.watch<WalletViewModel>().analytics;

    if (summary == null) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading financial insights'),
      );
    }
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: <Widget>[
        Semantics(
          header: true,
          child: Text('Financial Insights', style: Theme.of(context).textTheme.headlineMedium),
        ),
        const SizedBox(height: 6),
        Text(
          'Real-time summary of your past ${summary.periodDays} days.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: FinPaySurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Total Inflow', style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.formatCompactMinor(summary.totalInflowMinor),
                      style: FinPayTypography.moneyMedium(FinPayColors.positiveFor(scheme), size: 22),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FinPaySurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Total Outflow', style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.formatCompactMinor(summary.totalOutflowMinor),
                      style: FinPayTypography.moneyMedium(FinPayColors.indigoFor(scheme), size: 22),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FinPaySurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('Cash Flow Trend', style: Theme.of(context).textTheme.titleMedium),
                  Chip(label: Text('${summary.savingsRatePct}% saved')),
                ],
              ),
              const SizedBox(height: 12),
              CashFlowChart(points: summary.dailySeries, height: 190),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  _LegendDot(color: FinPayColors.positiveFor(scheme), label: 'Income (solid)'),
                  const SizedBox(width: 18),
                  _LegendDot(color: FinPayColors.indigoFor(scheme), label: 'Spending (dashed)'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FinPaySurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Spending by Category', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              Center(
                child: CategoryDonutChart(
                  categories: summary.categories,
                  centerLabel: 'SPENT',
                  centerValue: CurrencyFormatter.formatCompactMinor(summary.totalOutflowMinor),
                ),
              ),
              const SizedBox(height: 20),
              for (final cat in summary.categories) ...<Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: FinPayColors.forCategory(cat.category),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        cat.category.isNotEmpty
                            ? cat.category[0].toUpperCase() + cat.category.substring(1)
                            : 'Other',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    Text('${cat.sharePct}%', style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(width: 12),
                    Text(
                      CurrencyFormatter.formatMinor(cat.totalMinor),
                      style: FinPayTypography.moneyMedium(Theme.of(context).colorScheme.onSurface, size: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
