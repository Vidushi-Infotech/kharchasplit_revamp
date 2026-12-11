import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../state/reports_provider.dart';
import 'report_card.dart';

/// Top of Reports: what you spent in the period (your share), how that
/// compares with the period before, and three quick figures — average a
/// day, number of expenses, what you paid.
class ReportsHero extends StatelessWidget {
  const ReportsHero({
    super.key,
    required this.report,
    required this.period,
    required this.money,
  });

  final UserReport report;
  final ReportsPeriod period;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = report.summary;
    final white = Colors.white;
    final soft = Colors.white.withValues(alpha: 0.8);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.tealDark, Color(0xFF25A08F)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You spent · ${period.label.toLowerCase()}',
            style: text.bodyMedium?.copyWith(
              color: soft,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              money(s.spent),
              style: text.headlineMedium?.copyWith(
                color: white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (s.changePercent != null)
                ChangeBadge(percent: s.changePercent!, onDark: true),
              Text(
                s.changePercent == null
                    ? 'Nothing in ${period.previous}'
                    : 'vs ${period.previous} (${money(s.prevSpent)})',
                style: text.bodySmall?.copyWith(color: soft),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Stat(label: 'Avg / day', value: money(s.avgPerDay)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Stat(label: 'Expenses', value: '${s.expenseCount}'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Stat(label: 'You paid', value: money(s.paid)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: text.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
