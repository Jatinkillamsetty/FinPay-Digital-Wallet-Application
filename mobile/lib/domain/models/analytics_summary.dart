/// Spending analytics and cash-flow aggregates.
class CategoryBreakdown {
  const CategoryBreakdown({
    required this.category,
    required this.totalMinor,
    required this.count,
    required this.sharePct,
  });

  final String category;
  final int totalMinor;
  final int count;
  final int sharePct;
}

class DailyFlowPoint {
  const DailyFlowPoint({
    required this.label,
    required this.inflowMinor,
    required this.outflowMinor,
  });

  final String label;
  final int inflowMinor;
  final int outflowMinor;
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.periodDays,
    required this.totalInflowMinor,
    required this.totalOutflowMinor,
    required this.savingsRatePct,
    required this.categories,
    required this.dailySeries,
  });

  final int periodDays;
  final int totalInflowMinor;
  final int totalOutflowMinor;
  final int savingsRatePct;
  final List<CategoryBreakdown> categories;
  final List<DailyFlowPoint> dailySeries;

  int get netFlowMinor => totalInflowMinor - totalOutflowMinor;
}
