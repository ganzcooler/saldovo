import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../domain/monthly_report.dart';
import 'report_formatting.dart';

/// Twelve-month net-worth line with optional dashed forecast continuation and
/// an accessible text summary.
class MonthlyWealthChart extends StatelessWidget {
  const MonthlyWealthChart({super.key, required this.report});

  final MonthlyReport report;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final MonthlyForecast forecast = report.forecast;
    final ForecastPoint? endPoint = forecast.endPoint;
    final String summary = l10n.reportChartSemantics(
      AppFormats.semanticCurrencyCents(report.netWorthStartCents),
      AppFormats.semanticCurrencyCents(report.netWorthEndCents),
      reportSemanticSignedCurrency(report.wealthDeltaCents),
      forecast.isAvailable && endPoint != null
          ? l10n.reportChartForecastEnd(
              reportMonthShort(endPoint.month),
              AppFormats.semanticCurrencyCents(endPoint.valueCents),
            )
          : l10n.reportUnavailableValue,
    );
    if (report.trend.length < 2) {
      return Semantics(
        key: const ValueKey<String>('report-chart-single'),
        container: true,
        label: summary,
        excludeSemantics: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: SaldovoSpacing.sm,
            vertical: SaldovoSpacing.md,
          ),
          decoration: BoxDecoration(
            color: colors.surface2,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
          ),
          child: Column(
            children: <Widget>[
              Text(
                AppFormats.currencyCents(report.netWorthEndCents),
                style: SaldovoTypography.amountLarge.copyWith(
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: SaldovoSpacing.xxs),
              Text(
                l10n.reportChartSinglePoint,
                textAlign: TextAlign.center,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.reportChartSinglePointForecastHint,
                textAlign: TextAlign.center,
                style: SaldovoTypography.rowDetail.copyWith(
                  fontSize: 11,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Semantics(
      key: const ValueKey<String>('report-chart-semantics'),
      container: true,
      label: summary,
      excludeSemantics: true,
      child: SizedBox(
        key: const ValueKey<String>('report-chart'),
        width: double.infinity,
        height: 190,
        child: CustomPaint(
          painter: _WealthChartPainter(
            history: report.trend,
            forecast: forecast,
            colors: colors,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          ),
        ),
      ),
    );
  }
}

class _WealthChartPainter extends CustomPainter {
  _WealthChartPainter({
    required this.history,
    required this.forecast,
    required this.colors,
    required this.textDirection,
    required this.textScaler,
  });

  final List<WealthPoint> history;
  final MonthlyForecast forecast;
  final SaldovoColors colors;
  final TextDirection textDirection;
  final TextScaler textScaler;

  static const double _padLeft = 44;
  static const double _padRight = 8;
  static const double _padTop = 12;
  static const double _padBottom = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final bool hasForecast = forecast.isAvailable && forecast.points.isNotEmpty;
    final int forecastCount = hasForecast ? forecast.points.length : 0;
    final int totalPoints = history.length + forecastCount;
    final int maxIndex = totalPoints - 1;
    if (maxIndex <= 0) {
      return;
    }
    final double plotWidth = size.width - _padLeft - _padRight;
    final double plotHeight = size.height - _padTop - _padBottom;
    double x(int index) => _padLeft + (index / maxIndex) * plotWidth;

    final List<int> allValues = <int>[
      for (final WealthPoint point in history) point.endCents,
      if (hasForecast)
        for (final ForecastPoint point in forecast.points) point.valueCents,
    ];
    double minValue = allValues.reduce(math.min).toDouble();
    double maxValue = allValues.reduce(math.max).toDouble();
    final bool hasNegative = minValue < 0;
    if (hasNegative && maxValue < 0) {
      maxValue = 0;
    }
    double span = maxValue - minValue;
    if (span < 100000) {
      final double mid = (minValue + maxValue) / 2;
      minValue = mid - 50000;
      maxValue = mid + 50000;
      span = maxValue - minValue;
    }
    double lo = minValue - span * 0.10;
    final double hi = maxValue + span * 0.10;
    if (hasNegative && hi < 0) {
      // Keep zero inside the axis whenever net worth is negative.
      lo = math.min(lo, minValue);
    }
    double y(double value) =>
        _padTop + (1 - (value - lo) / (hi - lo)) * plotHeight;

    final Paint gridPaint = Paint()
      ..color = colors.line
      ..strokeWidth = 0.8;
    final TextStyle axisStyle = SaldovoTypography.rowDetail.copyWith(
      fontSize: 9,
      color: colors.muted,
      fontFeatures: SaldovoTypography.tabularFigures,
    );
    final List<double> gridValues = <double>[
      maxValue,
      (maxValue + minValue) / 2,
      minValue,
    ];
    for (final double value in gridValues) {
      final double gy = y(value);
      canvas.drawLine(
        Offset(_padLeft, gy),
        Offset(size.width - _padRight, gy),
        gridPaint,
      );
      _paintText(
        canvas,
        _compactEuro(value),
        Offset(_padLeft - 4, gy),
        axisStyle,
        alignRight: true,
        centerVertically: true,
      );
    }
    if (hasNegative) {
      final double zeroY = y(0);
      if (zeroY >= _padTop && zeroY <= size.height - _padBottom) {
        final Paint zeroPaint = Paint()
          ..color = colors.faint
          ..strokeWidth = 0.8;
        canvas.drawLine(
          Offset(_padLeft, zeroY),
          Offset(size.width - _padRight, zeroY),
          zeroPaint,
        );
      }
    }

    final List<Offset> historyOffsets = <Offset>[
      for (int i = 0; i < history.length; i++)
        Offset(x(i), y(history[i].endCents.toDouble())),
    ];
    final Path historyPath = Path()
      ..moveTo(historyOffsets.first.dx, historyOffsets.first.dy);
    for (int i = 1; i < historyOffsets.length; i++) {
      historyPath.lineTo(historyOffsets[i].dx, historyOffsets[i].dy);
    }
    final Path areaPath = Path.from(historyPath)
      ..lineTo(historyOffsets.last.dx, y(lo))
      ..lineTo(historyOffsets.first.dx, y(lo))
      ..close();
    canvas.drawPath(
      areaPath,
      Paint()..color = colors.primary.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      historyPath,
      Paint()
        ..color = colors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    final Offset anchorOffset = historyOffsets.last;
    if (hasForecast) {
      final double anchorX = x(history.length - 1);
      canvas.drawLine(
        Offset(anchorX, _padTop),
        Offset(anchorX, size.height - _padBottom),
        Paint()
          ..color = colors.faint
          ..strokeWidth = 0.8,
      );
      final List<Offset> forecastOffsets = <Offset>[
        anchorOffset,
        for (int i = 0; i < forecast.points.length; i++)
          Offset(
            x(history.length + i),
            y(forecast.points[i].valueCents.toDouble()),
          ),
      ];
      _drawDashedPolyline(
        canvas,
        forecastOffsets,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        forecastOffsets.last,
        3.2,
        Paint()..color = colors.accent,
      );
    }

    canvas.drawCircle(anchorOffset, 4, Paint()..color = colors.surface);
    canvas.drawCircle(anchorOffset, 3, Paint()..color = colors.primary);

    _paintText(
      canvas,
      reportMonthShort(history.first.month),
      Offset(x(0), size.height - 4),
      axisStyle,
      alignLeft: true,
      bottomAligned: true,
    );
    final double anchorLabelX = x(history.length - 1);
    if (anchorLabelX > 36) {
      _paintText(
        canvas,
        reportMonthShort(history.last.month),
        Offset(anchorLabelX, size.height - 4),
        axisStyle,
        centerHorizontally: true,
        bottomAligned: true,
      );
    }
    if (hasForecast) {
      _paintText(
        canvas,
        reportMonthShort(forecast.endPoint!.month),
        Offset(size.width - _padRight, size.height - 4),
        axisStyle,
        alignRight: true,
        bottomAligned: true,
      );
    }
  }

  void _drawDashedPolyline(
    Canvas canvas,
    List<Offset> points,
    Paint paint, {
    double dash = 4,
    double gap = 4,
  }) {
    if (points.length < 2) {
      return;
    }
    final Path path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset anchor,
    TextStyle style, {
    bool alignLeft = false,
    bool alignRight = false,
    bool centerHorizontally = false,
    bool centerVertically = false,
    bool bottomAligned = false,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    double dx = anchor.dx;
    if (alignRight) {
      dx -= painter.width;
    } else if (centerHorizontally) {
      dx -= painter.width / 2;
    }
    double dy = anchor.dy;
    if (centerVertically) {
      dy -= painter.height / 2;
    } else if (bottomAligned) {
      dy -= painter.height;
    }
    painter.paint(canvas, Offset(dx, dy));
  }

  String _compactEuro(double cents) {
    final double euros = cents / 100;
    final double absolute = euros.abs();
    final String sign = cents < 0 ? '\u2212' : '';
    if (absolute >= 10000) {
      final double thousands = absolute / 1000;
      final int digits = absolute < 100000 ? 1 : 0;
      return '$sign${AppFormats.number(thousands, maxFractionDigits: digits)}k\u00A0€';
    }
    return '$sign${AppFormats.number(absolute, maxFractionDigits: 0)}\u00A0€';
  }

  @override
  bool shouldRepaint(covariant _WealthChartPainter oldDelegate) {
    return oldDelegate.history != history ||
        oldDelegate.forecast != forecast ||
        oldDelegate.colors != colors ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.textScaler != textScaler;
  }
}
