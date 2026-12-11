import 'package:flutter/material.dart';

import '../../../components/avatar/avatar_widget.dart';
import '../../../components/web/adaptive_sheet.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/name_format.dart';
import '../state/groups_list_view.dart';
import 'group_person_balance_row.dart';

/// A group's people, split by side.
({List<GroupPersonBalance> owe, List<GroupPersonBalance> owed}) splitPeople(
  List<GroupPersonBalance> people,
) => (
  owe: [
    for (final p in people)
      if (p.net < 0) p,
  ],
  owed: [
    for (final p in people)
      if (p.net > 0) p,
  ],
);

/// One side of a group card, as a tinted tile (Dribbble split-app style):
/// "YOU OWE · €165.00 · faces · [Pay]" or "YOU GET · €150.00 · faces ·
/// [Remind]". One person: their name, and the button acts on them;
/// several: the button opens a sheet with each person's own action. The
/// tile is the same size whatever the group's size.
class GroupBalanceTile extends StatelessWidget {
  const GroupBalanceTile({
    super.key,
    required this.groupId,
    required this.people,
  });

  final String groupId;

  /// All on one side, largest first.
  final List<GroupPersonBalance> people;

  bool get _youOwe => people.first.net < 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final color = _youOwe ? AppColors.owe : AppColors.owed;
    final total = people.fold<double>(0, (s, p) => s + p.net.abs());
    final amount = CurrencyFormatter.format(
      total,
      currency: people.first.currency,
    );
    final single = people.length == 1;
    final who = single
        ? NameFormat.short(people.single.name)
        : AppStrings.peopleCount(people.length);

    void act() {
      if (single) {
        GroupPersonActions.run(context, groupId, people.single);
      } else {
        showGroupPeopleSheet(context, groupId: groupId, people: people);
      }
    }

    return Semantics(
      label:
          '${_youOwe ? AppStrings.youOweLower : AppStrings.youGet} $who, $amount',
      child: Material(
        color: color.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: act,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      (_youOwe ? AppStrings.youOweLower : AppStrings.youGet)
                          .toUpperCase(),
                      if (!single) '${people.length}',
                    ].join(' · '),
                    style: text.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amount,
                      maxLines: 1,
                      style: text.titleLarge?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      StackedAvatarsWidget(
                        names: [for (final p in people) p.name],
                        imageUrls: const [],
                        radius: 10,
                        maxVisible: 3,
                      ),
                      const SizedBox(width: 4),
                      // Several people: the faces and "+N" say it.
                      if (single)
                        Expanded(
                          child: Text(
                            who,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(
                              color: AppColors.textSecondary(isDark),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: _youOwe
                        ? FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.owe,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.zero,
                              shape: const StadiumBorder(),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: act,
                            child: const Text(
                              AppStrings.pay,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          )
                        : OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.owed,
                              backgroundColor: AppColors.surface(isDark),
                              side: BorderSide(
                                color: AppColors.owed.withValues(alpha: 0.5),
                              ),
                              padding: EdgeInsets.zero,
                              shape: const StadiumBorder(),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: act,
                            child: const Text(
                              AppStrings.remind,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Who do you want to pay?" / "…remind?": every person on that side,
/// each with their own Pay / Remind. Scrolls, so a big group is fine.
Future<void> showGroupPeopleSheet(
  BuildContext context, {
  required String groupId,
  required List<GroupPersonBalance> people,
}) {
  HapticService.instance.selection();
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final youOwe = people.first.net < 0;
  return showAdaptiveSheet<void>(
    context: context,
    size: AdaptiveSheetSize.medium,
    useRootNavigator: true,
    backgroundColor: AppColors.background(isDark),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider(isDark),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                youOwe ? AppStrings.payWho : AppStrings.remindWho,
                style: AppTextStyles.headline3(isDark),
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                itemCount: people.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: AppColors.divider(isDark)),
                itemBuilder: (_, i) => GroupPersonBalanceRow(
                  groupId: groupId,
                  person: people[i],
                  inSheet: true,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
