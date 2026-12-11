import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../state/reports_provider.dart';

/// This month · 3 months · 12 months, as one segmented pill.
class ReportsPeriodSwitch extends ConsumerWidget {
  const ReportsPeriodSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final current = ref.watch(reportsPeriodProvider);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.inputFill(isDark),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider(isDark)),
      ),
      child: Row(
        children: [
          for (final p in ReportsPeriod.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: p == current,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (p == current) return;
                    HapticService.instance.selection();
                    ref.read(reportsPeriodProvider.notifier).state = p;
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p == current ? AppColors.brand : null,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      p.label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: p == current
                            ? Colors.white
                            : AppColors.textPrimary(isDark),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Insights": the plain-language findings from [reportInsights].
class ReportsInsights extends StatelessWidget {
  const ReportsInsights({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: isDark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_outline_rounded,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: 6),
              Semantics(
                header: true,
                child: Text(
                  'Insights',
                  style: text.titleSmall?.copyWith(
                    color: isDark ? AppColors.tealLight : AppColors.brand,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7, right: 8),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.brand,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      line,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textPrimary(isDark),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
