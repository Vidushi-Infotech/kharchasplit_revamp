import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../state/reports_provider.dart';
import 'report_card.dart';

/// Where your share went: a donut with the total in the middle, then each
/// category with its amount, number of expenses, share of the total and
/// change against the period before.
class ReportsCategories extends StatelessWidget {
  const ReportsCategories({
    super.key,
    required this.report,
    required this.money,
    this.maxRows = 6,
  });

  final UserReport report;
  final String Function(double) money;
  final int maxRows;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final cats = report.categories;
    final shown = cats.take(maxRows).toList();

    return ReportCard(
      title: 'By category',
      icon: Icons.donut_large_rounded,
      subtitle: cats.isEmpty
          ? null
          : '${cats.length} ${cats.length == 1 ? 'category' : 'categories'}',
      child: cats.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No spending yet',
                  style: TextStyle(color: AppColors.textSecondary(isDark)),
                ),
              ),
            )
          : Column(
              children: [
                SizedBox(
                  height: 170,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 56,
                          startDegreeOffset: -90,
                          sections: [
                            for (final c in cats)
                              PieChartSectionData(
                                value: c.amount,
                                color: reportCategory(c.id).color,
                                radius: 22,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                      ExcludeSemantics(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Total',
                              style: text.labelSmall?.copyWith(
                                color: AppColors.textSecondary(isDark),
                              ),
                            ),
                            SizedBox(
                              width: 100,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  money(report.summary.spent),
                                  style: text.titleMedium?.copyWith(
                                    color: AppColors.textPrimary(isDark),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final c in shown) _CategoryRow(category: c, money: money),
                if (cats.length > shown.length)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '+ ${cats.length - shown.length} more',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.money});

  final ReportCategory category;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final meta = reportCategory(category.id);
    final count = category.count;
    return Semantics(
      label:
          '${meta.name}, ${money(category.amount)}, '
          '${category.percent.round()} percent, $count expenses',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: meta.color.withValues(alpha: isDark ? 0.22 : 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(meta.icon, size: 20, color: meta.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          meta.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.textPrimary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        money(category.amount),
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textPrimary(isDark),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (category.percent / 100).clamp(0, 1),
                      minHeight: 6,
                      color: meta.color,
                      backgroundColor: AppColors.divider(isDark),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${category.percent.round()}% · '
                          '$count ${count == 1 ? 'expense' : 'expenses'}',
                          style: text.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                          ),
                        ),
                      ),
                      if (category.changePercent != null &&
                          category.changePercent!.abs() >= 1)
                        ChangeBadge(percent: category.changePercent!),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
