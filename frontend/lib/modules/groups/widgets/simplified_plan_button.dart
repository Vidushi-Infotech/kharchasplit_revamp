import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/name_format.dart';
import '../state/groups_list_view.dart';
import 'group_balance_summary.dart';
import 'group_person_balance_row.dart';
import 'pay_one_by_one_sheet.dart';

/// The small button under a simplified group on the Groups tab, acting on
/// the group's plan ([people] already follows it):
///   one person to pay → "Pay Emma K."  (payment screen, amount filled)
///   several to pay    → "Pay"          (sheet: each with their own Pay)
///   only paid to you  → "Remind Lukas W." / "Remind" (sheet)
/// plus "One by one" when you owe: pay each person as before simplify.
class SimplifiedPlanButton extends StatelessWidget {
  const SimplifiedPlanButton({
    super.key,
    required this.groupId,
    required this.people,
  });

  final String groupId;
  final List<GroupPersonBalance> people;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final split = splitPeople(people);
    final youOwe = split.owe.isNotEmpty;
    final side = youOwe ? split.owe : split.owed;
    if (side.isEmpty) return const SizedBox.shrink();
    final single = side.length == 1;
    final verb = youOwe ? AppStrings.pay : AppStrings.remind;
    final label = single ? '$verb ${NameFormat.short(side.single.name)}' : verb;

    void act() => single
        ? GroupPersonActions.run(context, groupId, side.single)
        : showGroupPeopleSheet(context, groupId: groupId, people: side);

    const size = Size(0, 34);
    const padding = EdgeInsets.symmetric(horizontal: 14);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
    );
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
    );
    final plan = youOwe
        ? FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.owe,
              foregroundColor: Colors.white,
              minimumSize: size,
              padding: padding,
              shape: shape,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: act,
            child: text,
          )
        : OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.brand,
              side: BorderSide(color: AppColors.divider(isDark)),
              minimumSize: size,
              padding: padding,
              shape: shape,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: act,
            child: text,
          );
    // The plan is one way to settle; paying each person as before simplify
    // is the other (only when you owe: reminders follow the plan).
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          plan,
          if (youOwe)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.owe,
                side: BorderSide(color: AppColors.divider(isDark)),
                minimumSize: size,
                padding: padding,
                shape: shape,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => showPayOneByOneSheet(context, groupId),
              child: const Text(
                AppStrings.oneByOne,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}
