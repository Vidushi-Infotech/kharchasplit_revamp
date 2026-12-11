import 'package:flutter/material.dart';

import '../../../components/list/list_components.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../state/group_detail_provider.dart';
import '../state/group_display.dart';
import '../state/group_member_balances.dart';
import 'group_members_strip.dart';
import 'simplified_plan_card.dart';

/// Group name, the viewer's overall balance in the group (a tinted pill
/// that opens Balances), then the members strip (faces, where you stand
/// with each, "+ Add").
class GroupDetailSummary extends StatelessWidget {
  const GroupDetailSummary({
    super.key,
    required this.detail,
    required this.myId,
    this.onBalancesTap,
    this.horizontalPadding = 16,
  });

  final GroupDetail detail;
  final String? myId;

  /// Tapping the balance lines opens Balances.
  final VoidCallback? onBalancesTap;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final currency = detail.group.currency;
    final summary = buildViewerSummary(detail, myId);
    final tone = BalanceTone.fromAmount(summary.net);
    final net = CurrencyFormatter.format(summary.net.abs(), currency: currency);
    final overall = switch (tone) {
      BalanceTone.owed => AppStrings.groupOverallOwed(net),
      BalanceTone.owe => AppStrings.groupOverallOwe(net),
      _ => AppStrings.groupAllSettled,
    };
    final secondary = textTheme.bodyMedium?.copyWith(
      color: AppColors.textSecondary(isDark),
      height: 1.35,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              detail.group.displayTitle(myId),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.textPrimary(isDark),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (detail.group.isDirect)
            Text(AppStrings.nonGroupExpenses, style: secondary),
          const SizedBox(height: 8),
          // Simplified: the plan card says what *you* do, with Pay /
          // Remind right there. Otherwise the overall pill (opens Balances).
          if (detail.group.simplifyDebts)
            SimplifiedPlanCard(
              groupId: detail.group.id,
              onSeeAll: onBalancesTap,
            )
          else
            Semantics(
              button: onBalancesTap != null,
              child: Material(
                color: tone == BalanceTone.settled
                    ? AppColors.inputFill(isDark)
                    : tone
                          .color(isDark)
                          .withValues(alpha: isDark ? 0.16 : 0.09),
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onBalancesTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            overall,
                            style: textTheme.titleSmall?.copyWith(
                              color: tone == BalanceTone.settled
                                  ? AppColors.textSecondary(isDark)
                                  : tone.color(isDark),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (onBalancesTap != null)
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.textSecondary(isDark),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Everyone in the group, with where you stand; tap to pay /
          // remind, "+ Add" at the end.
          const SizedBox(height: 12),
          GroupMembersStrip(detail: detail, myId: myId, horizontalPadding: 0),
        ],
      ),
    );
  }
}
