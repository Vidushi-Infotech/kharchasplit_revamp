import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../state/reports_provider.dart';
import 'report_card.dart';

/// "1 Dec" for a day bucket, "Dec 2026" for a month bucket.
String trendKeyLabel(String key, {bool short = false}) {
  final day = DateTime.tryParse(key.length == 7 ? '$key-01' : key);
  if (day == null) return key;
  if (key.length == 7) {
    return DateFormat(short ? 'MMM' : 'MMM yyyy').format(day);
  }
  return DateFormat(short ? 'd' : 'd MMM').format(day);
}

/// Your share per day (this month) or per month (3 / 12 months), with a
/// dashed line at the average. Tap a bar for its amount.
class ReportsTrendChart extends StatelessWidget {
  const ReportsTrendChart({
    super.key,
    required this.report,
    required this.money,
    required this.compact,
  });

  final UserReport report;
  final String Function(double) money;
  final String Function(double) compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final points = report.trend;
    final byDay = report.bucket == 'day';
    final maxY = points.fold<double>(0, (m, p) => math.max(m, p.spent));
    final avg = points.isEmpty
        ? 0.0
        : points.fold<double>(0, (s, p) => s + p.spent) / points.length;
    final labelStyle = TextStyle(
      fontSize: 10,
      color: AppColors.textSecondary(isDark),
    );
    final busiest = report.summary.busiestKey;

    return ReportCard(
      title: 'Spending trend',
      icon: Icons.bar_chart_rounded,
      subtitle: [
        byDay ? 'Your share each day' : 'Your share each month',
        if (busiest != null)
          'peak ${trendKeyLabel(busiest)} (${money(report.summary.busiestAmount)})',
      ].join(' · '),
      child: SizedBox(
        height: 190,
        child: maxY <= 0
            ? Center(
                child: Text(
                  'No spending yet',
                  style: TextStyle(color: AppColors.textSecondary(isDark)),
                ),
              )
            : BarChart(
                BarChartData(
                  maxY: maxY * 1.15,
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 3,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: AppColors.divider(isDark),
                      strokeWidth: 0.8,
                    ),
                  ),
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      HorizontalLine(
                        y: avg,
                        color: AppColors.owe.withValues(alpha: 0.8),
                        strokeWidth: 1.2,
                        dashArray: const [5, 4],
                      ),
                    ],
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44,
                        interval: maxY / 3,
                        getTitlesWidget: (v, meta) => v == meta.max
                            ? const SizedBox.shrink()
                            : SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  v <= 0 ? '0' : compact(v),
                                  style: labelStyle,
                                ),
                              ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (v, meta) {
                          final i = v.toInt();
                          if (i < 0 || i >= points.length) {
                            return const SizedBox.shrink();
                          }
                          final day = i + 1;
                          final show = !byDay || day == 1 || day % 5 == 0;
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              show
                                  ? trendKeyLabel(points[i].key, short: true)
                                  : '',
                              style: labelStyle,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppColors.textPrimary(isDark),
                      tooltipBorderRadius: BorderRadius.circular(8),
                      getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                        '${trendKeyLabel(points[group.x].key)}\n',
                        TextStyle(
                          color: AppColors.background(isDark),
                          fontSize: 11,
                        ),
                        children: [
                          TextSpan(
                            text: money(rod.toY),
                            style: TextStyle(
                              color: AppColors.background(isDark),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < points.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: points[i].spent,
                            width: byDay
                                ? math.max(4, 220 / points.length)
                                : math.min(22, 200 / points.length),
                            color: points[i].key == busiest
                                ? AppColors.tealDark
                                : AppColors.brand.withValues(alpha: 0.75),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
