import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../state/reports_provider.dart';
import 'report_card.dart';

/// Your five biggest shares in the period; a tap opens the expense.
class ReportsTopExpenses extends StatelessWidget {
  const ReportsTopExpenses({
    super.key,
    required this.report,
    required this.money,
  });

  final UserReport report;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    return ReportCard(
      title: 'Biggest expenses',
      icon: Icons.trending_up_rounded,
      subtitle: 'By your share',
      child: Column(
        children: [
          for (final (i, x) in report.topExpenses.indexed) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider(isDark)),
            Semantics(
              button: true,
              label: '${x.description}, your share ${money(x.amount)}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticService.instance.selection();
                  context.push('/expense/${x.id}');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      _CategoryIcon(id: x.category),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              x.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium?.copyWith(
                                color: AppColors.textPrimary(isDark),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              [
                                if (x.date != null)
                                  DateFormat('d MMM').format(x.date!),
                                if (x.groupName.isNotEmpty) x.groupName,
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.textSecondary(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            money(x.amount),
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.textPrimary(isDark),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (x.total > x.amount + 0.004)
                            Text(
                              'of ${money(x.total)}',
                              style: text.bodySmall?.copyWith(
                                color: AppColors.textSecondary(isDark),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final meta = reportCategory(id);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: meta.color.withValues(alpha: isDark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(meta.icon, size: 20, color: meta.color),
    );
  }
}

/// Your share by day of the week, as seven bars; the biggest is darker.
class ReportsWeekdays extends StatelessWidget {
  const ReportsWeekdays({super.key, required this.report, required this.money});

  final UserReport report;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final days = report.weekdays;
    final max = days.max;
    return ReportCard(
      title: 'By day of week',
      icon: Icons.calendar_view_week_rounded,
      subtitle: max > 0
          ? 'Most on ${weekdayNames[days.indexOf(max)]}s'
          : 'No spending yet',
      child: SizedBox(
        height: 120,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Semantics(
                  label: '${weekdayNames[i]}, ${money(days[i])}',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: max <= 0 ? 4 : 4 + 80 * (days[i] / max),
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: days[i] == max && max > 0
                              ? AppColors.tealDark
                              : AppColors.brand.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        weekdayNames[i].substring(0, 1),
                        style: text.labelMedium?.copyWith(
                          color: AppColors.textSecondary(isDark),
                          fontWeight: FontWeight.w600,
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
