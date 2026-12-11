import 'package:flutter/material.dart';

import '../../../components/list/list_components.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/models.dart';
import '../state/groups_list_view.dart';
import 'group_balance_summary.dart';
import 'group_cover_thumb.dart';
import 'group_settle_button.dart';
import 'simplified_plan_button.dart';

/// A group on the Groups tab, as a rounded card (Dribbble split-app style):
/// cover, name, "10 members · €840 spent" and your net on top; under it a
/// tinted "YOU OWE" tile and a "YOU GET" tile, each with its total, faces
/// and Pay / Remind. Same height for 3 people or 30.
class GroupRowCard extends StatelessWidget {
  const GroupRowCard({
    super.key,
    required this.group,
    this.people = const [],
    this.onTap,
    this.showDivider = true,
  });

  final GroupModel group;

  /// Who owes whom in this group (from [groupPersonBalancesProvider]).
  final List<GroupPersonBalance> people;
  final VoidCallback? onTap;

  /// Kept for callers; cards are spaced, not divided.
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final tone = BalanceTone.fromAmount(group.myBalance);
    final noExpenses =
        tone == BalanceTone.settled && group.totalExpenses.abs() < 0.005;
    // Simplified groups keep the compact card with one small button that
    // acts on the plan ([people] already follows it: the server's
    // per-group nets are the plan's transfers).
    final showTiles =
        !group.isArchived && !group.simplifyDebts && people.isNotEmpty;
    final planButton =
        !group.isArchived && group.simplifyDebts && people.isNotEmpty;
    final split = splitPeople(people);
    final settle = showTiles || planButton
        ? null
        : groupSettleAction(group, people);
    final status = group.isArchived
        ? (group.isCompleted ? AppStrings.completed : AppStrings.archived)
        : null;
    final details = [
      ?status,
      if (group.simplifyDebts) '✨ ${AppStrings.simplified}',
      if (group.memberCount > 0) AppStrings.membersCount(group.memberCount),
      if (group.totalExpenses.abs() >= 0.005)
        AppStrings.spentTotal(
          CurrencyFormatter.format(
            group.totalExpenses,
            currency: group.currency,
            decimalPlaces: 0,
          ),
        ),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Semantics(
        button: onTap != null,
        label: [group.name, details].where((s) => s.isNotEmpty).join(', '),
        child: Material(
          color: AppColors.surface(isDark),
          elevation: isDark ? 0 : 1.5,
          shadowColor: Colors.black.withValues(alpha: 0.15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppColors.divider(isDark), width: 0.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.inputFill(isDark),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: GroupCoverThumb(
                          coverImageBase64: group.coverImageBase64,
                          coverEmoji: group.coverEmoji,
                          size: 44,
                          borderRadius: 12,
                          emojiFontSize: 22,
                          fallbackIconColor: AppColors.brand,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ExcludeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium?.copyWith(
                                  color: AppColors.textPrimary(isDark),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (details.isNotEmpty)
                                Text(
                                  details,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.textSecondary(isDark),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      BalanceAmountLabel(
                        tone: tone,
                        amount: group.myBalance,
                        currency: group.currency,
                        label: noExpenses ? AppStrings.noExpenses : null,
                      ),
                    ],
                  ),
                  if (showTiles) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (split.owe.isNotEmpty)
                          Expanded(
                            child: GroupBalanceTile(
                              groupId: group.id,
                              people: split.owe,
                            ),
                          ),
                        if (split.owe.isNotEmpty && split.owed.isNotEmpty)
                          const SizedBox(width: 10),
                        if (split.owed.isNotEmpty)
                          Expanded(
                            child: GroupBalanceTile(
                              groupId: group.id,
                              people: split.owed,
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (planButton)
                    SimplifiedPlanButton(groupId: group.id, people: people),
                  if (settle != null)
                    GroupSettleButton(
                      groupId: group.id,
                      action: settle.action,
                      youOwe: settle.youOwe,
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
