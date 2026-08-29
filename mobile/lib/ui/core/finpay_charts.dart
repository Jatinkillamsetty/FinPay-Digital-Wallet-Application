import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/finpay_colors.dart';
import '../../domain/models/analytics_summary.dart';

/// Smooth Bézier dual-series cash-flow area chart (zero external chart dependency).
class CashFlowChart extends StatelessWidget {
  const CashFlowChart({
    super.key,
    required this.points,
    this.height = 190,
  });

  final List<DailyFlowPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Weekly cash flow chart comparing income (solid emerald line) and spending (dashed indigo line) across ${points.length} days.',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _CashFlowPainter(
            points: points,
            gridColor: scheme.outline.withAlpha(110),
            labelColor: scheme.onSurface.withAlpha(210),
            incomeColor: FinPayColors.positiveFor(scheme),
            spendColor: FinPayColors.indigoFor(scheme),
            textScaler: MediaQuery.textScalerOf(context),
          ),
        ),
      ),
    );
  }
}

class _CashFlowPainter extends CustomPainter {
  _CashFlowPainter({
    required this.points,
    required this.gridColor,
    required this.labelColor,
    required this.incomeColor,
    required this.spendColor,
    required this.textScaler,
  });

  final List<DailyFlowPoint> points;
  final Color gridColor;
  final Color labelColor;
  final Color incomeColor;
  final Color spendColor;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    const bottomPad = 26.0;
    const topPad = 12.0;
    final chartH = size.height - bottomPad - topPad;

    int maxVal = 1;
    for (final p in points) {
      maxVal = math.max(maxVal, math.max(p.inflowMinor, p.outflowMinor));
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      final y = topPad + (chartH / 3) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    void drawSeries(List<int> values, Color color, {bool dashed = false}) {
      final stepX = size.width / (values.length - 1);
      final pts = <Offset>[
        for (int i = 0; i < values.length; i++)
          Offset(i * stepX, topPad + chartH - (values[i] / maxVal) * chartH),
      ];

      final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 0; i < pts.length - 1; i++) {
        final midX = (pts[i].dx + pts[i + 1].dx) / 2;
        linePath.cubicTo(midX, pts[i].dy, midX, pts[i + 1].dy, pts[i + 1].dx, pts[i + 1].dy);
      }

      final areaPath = Path.from(linePath)
        ..lineTo(pts.last.dx, topPad + chartH)
        ..lineTo(pts.first.dx, topPad + chartH)
        ..close();

      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[color.withAlpha(62), color.withAlpha(0)],
          ).createShader(Rect.fromLTWH(0, topPad, size.width, chartH)),
      );

      final strokePaint = Paint()
        ..color = color
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      if (!dashed) {
        canvas.drawPath(linePath, strokePaint);
      } else {
        for (final metric in linePath.computeMetrics()) {
          double dist = 0;
          while (dist < metric.length) {
            final next = math.min(dist + 8, metric.length);
            canvas.drawPath(metric.extractPath(dist, next), strokePaint);
            dist += 14;
          }
        }
      }

      for (final pt in pts) {
        if (dashed) {
          canvas.drawRect(Rect.fromCenter(center: pt, width: 6.4, height: 6.4), Paint()..color = color);
        } else {
          canvas.drawCircle(pt, 3.8, Paint()..color = color);
        }
      }
    }

    drawSeries(points.map((p) => p.inflowMinor).toList(), incomeColor);
    drawSeries(points.map((p) => p.outflowMinor).toList(), spendColor, dashed: true);

    final stepX = size.width / (points.length - 1);
    final labelFontSize = textScaler.scale(11).clamp(11.0, 15.0);
    for (int i = 0; i < points.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: points[i].label,
          style: TextStyle(color: labelColor, fontSize: labelFontSize, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((i * stepX - tp.width / 2).clamp(0, size.width - tp.width), size.height - 19));
    }
  }

  @override
  bool shouldRepaint(covariant _CashFlowPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.incomeColor != incomeColor ||
      oldDelegate.spendColor != spendColor ||
      oldDelegate.textScaler != textScaler;
}

/// Crisp vector donut chart breaking down spending by category.
class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.categories,
    required this.centerLabel,
    required this.centerValue,
    this.size = 176,
  });

  final List<CategoryBreakdown> categories;
  final String centerLabel;
  final String centerValue;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Spending breakdown donut chart. Total $centerLabel is $centerValue.',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            CustomPaint(
              size: Size(size, size),
              painter: _DonutPainter(
                categories: categories,
                emptyColor: scheme.outline.withAlpha(110),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 34),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      centerLabel,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      centerValue,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.categories, required this.emptyColor});

  final List<CategoryBreakdown> categories;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(16, 16, size.width - 32, size.height - 32);
    final total = categories.fold<int>(0, (sum, c) => sum + c.totalMinor);
    if (total == 0) {
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = emptyColor
          ..strokeWidth = 22
          ..style = PaintingStyle.stroke,
      );
      return;
    }

    double startAngle = -math.pi / 2;
    const gap = 0.045;
    for (final cat in categories) {
      final sweep = math.max(0.08, (cat.totalMinor / total) * (math.pi * 2) - gap);
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = FinPayColors.forCategory(cat.category)
          ..strokeWidth = 20
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      startAngle += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.categories != categories || oldDelegate.emptyColor != emptyColor;
}
