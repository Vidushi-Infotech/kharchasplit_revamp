import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../state/group_open_balances.dart';
import 'group_person_balance_row.dart';
import 'pay_one_by_one_sheet.dart';

/// Most people listed on the card before "See everyone's plan".
const int _maxRows = 4;

/// Top of a group with "Simplify group debts" on: what *you* do to settle,
/// with the button right there.
///
///   ✨ Simplified plan                                   ⓘ
///   To settle up, you only need to make 1 payment.
///   Emma K.  you owe            €15.00   [Pay]
///   See everyone's plan ›
///
/// Replaces the overall pill + "Simplified" chip, which said a plan
/// existed but not what it was.
class SimplifiedPlanCard extends ConsumerWidget {
  const SimplifiedPlanCard({super.key, required this.groupId, this.onSeeAll});

  final String groupId;

  /// Opens Balances (everyone's part of the plan).
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final people = ref.watch(groupOpenBalancesProvider(groupId)).values.toList()
      // Payments you make first, then who pays you; largest first.
      ..sort((a, b) {
        if ((a.net < 0) != (b.net < 0)) return a.net < 0 ? -1 : 1;
        return b.net.abs().compareTo(a.net.abs());
      });
    final pay = people.where((p) => p.net < 0).length;
    final get = people.length - pay;
    final line = pay > 0
        ? AppStrings.simplifiedPayCount(pay)
        : get > 0
        ? AppStrings.simplifiedGetCount(get)
        : AppStrings.simplifiedSettled;
    final shown = people.take(_maxRows).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: isDark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_fix_high_rounded,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    AppStrings.simplifiedPlan,
                    style: text.titleSmall?.copyWith(
                      color: isDark ? AppColors.tealLight : AppColors.brand,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Tooltip(
                message: AppStrings.simplifiedBalancesHint,
                triggerMode: TooltipTriggerMode.tap,
                showDuration: const Duration(seconds: 6),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    semanticLabel: AppStrings.simplifiedBalancesHint,
                    color: AppColors.textSecondary(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            line,
            style: text.bodyMedium?.copyWith(
              color: AppColors.textPrimary(isDark),
            ),
          ),
          const SizedBox(height: 4),
          for (final p in shown)
            GroupPersonBalanceRow(groupId: groupId, person: p),
          Wrap(
            spacing: 4,
            children: [
              if (onSeeAll != null)
                TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    people.length > shown.length
                        ? AppStrings.seeAllPlan(people.length)
                        : AppStrings.seeEveryonesPlan,
                  ),
                ),
              if (pay > 0)
                TextButton(
                  onPressed: () => showPayOneByOneSheet(context, groupId),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(AppStrings.payOneByOne),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
