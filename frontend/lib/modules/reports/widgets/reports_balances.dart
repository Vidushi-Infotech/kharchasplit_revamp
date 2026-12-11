import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../state/reports_provider.dart';
import 'report_card.dart';

/// Money moved in the period (payments made / received) and what is open
/// right now.
class ReportsBalances extends StatelessWidget {
  const ReportsBalances({super.key, required this.report, required this.money});

  final UserReport report;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    return ReportCard(
      title: 'Payments & balances',
      icon: Icons.swap_horiz_rounded,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Tile(
                  label: 'Paid back',
                  value: money(report.settledPaid),
                  color: AppColors.textSecondary(
                    Theme.of(context).brightness == Brightness.dark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Tile(
                  label: 'Received',
                  value: money(report.settledReceived),
                  color: AppColors.textSecondary(
                    Theme.of(context).brightness == Brightness.dark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Tile(
                  label: 'You owe now',
                  value: money(report.youOwe),
                  color: AppColors.owe,
                  onTap: report.youOwe > 0.004
                      ? () => context.push('/home/i-owe')
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Tile(
                  label: 'Owed to you now',
                  value: money(report.owedToYou),
                  color: AppColors.owed,
                  onTap: report.owedToYou > 0.004
                      ? () => context.push('/home/owed-to-me')
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: onTap != null,
      label: '$label $value',
      excludeSemantics: true,
      child: Material(
        color: color.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.labelSmall?.copyWith(
                    color: AppColors.textSecondary(isDark),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: text.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
