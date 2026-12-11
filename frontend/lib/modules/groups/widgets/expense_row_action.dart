import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../state/group_open_balances.dart';
import 'group_balance_summary.dart';
import 'group_person_balance_row.dart';

/// Small Pay / Remind under an expense's "you borrowed / you lent": pays
/// (or reminds) the people that expense is with, for what is still open
/// with them. Nothing once it's paid back.
class ExpenseRowAction extends ConsumerWidget {
  const ExpenseRowAction({
    super.key,
    required this.groupId,
    required this.counterparts,
  });

  final String groupId;

  /// From [ExpenseRowView.counterparts].
  final Map<String, double> counterparts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(groupOpenBalancesProvider(groupId));
    final people = expenseActionPeople(counterparts, open);
    if (people.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final youOwe = people.first.net < 0;

    void act() => people.length == 1
        ? GroupPersonActions.run(context, groupId, people.single)
        : showGroupPeopleSheet(context, groupId: groupId, people: people);

    const style = TextStyle(fontSize: 12, fontWeight: FontWeight.w700);
    const size = Size(68, 28);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: youOwe
          ? FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.owe,
                foregroundColor: Colors.white,
                minimumSize: size,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: const StadiumBorder(),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: act,
              child: const Text(AppStrings.pay, style: style),
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.owed,
                side: BorderSide(
                  color: AppColors.owed.withValues(alpha: isDark ? 0.6 : 0.45),
                ),
                minimumSize: size,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: const StadiumBorder(),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: act,
              child: const Text(AppStrings.remind, style: style),
            ),
    );
  }
}
