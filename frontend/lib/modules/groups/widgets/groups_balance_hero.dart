import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../dashboard/state/dashboard_provider.dart';
import '../state/groups_list_view.dart';

/// Top of the Groups tab: a teal balance card ("You owe overall ≈ ₹1,514"
/// with "You get" / "You owe" pills that open their breakdowns), then
/// filter chips. Replaces the plain "Overall, you owe …" line.
class GroupsBalanceHero extends ConsumerWidget {
  const GroupsBalanceHero({super.key});

  static const _epsilon = 0.005;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dashboardProvider).value;
    final text = Theme.of(context).textTheme;
    void open(String location) {
      HapticService.instance.selection();
      context.push(location);
    }

    String money(double v) =>
        '${data?.approx == true ? '≈ ' : ''}'
        '${CurrencyFormatter.format(v.abs(), currency: data?.currency)}';

    final net = data?.totalBalance ?? 0;
    final owed = data?.youAreOwed ?? 0;
    final owe = data?.youOwe ?? 0;
    final settled = data != null && net.abs() < _epsilon && owed < _epsilon;
    final headline = data == null
        ? ''
        : settled
        ? AppStrings.youAreAllSettledUp
        : net >= 0
        ? AppStrings.youAreOwedOverall
        : AppStrings.youOweOverall;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A7A6E), Color(0xFF25A08F)],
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
                  headline,
                  style: text.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                // Loading: keep the height without claiming a balance.
                SizedBox(
                  height: 40,
                  child: data == null
                      ? null
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            settled ? '🎉' : money(net),
                            style: text.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                ),
                if (data != null && !settled) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _Pill(
                          label: AppStrings.youGet,
                          amount: money(owed),
                          icon: Icons.south_west_rounded,
                          onTap: owed > _epsilon
                              ? () => open('/home/owed-to-me')
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Pill(
                          label: AppStrings.youOweLower,
                          amount: money(owe),
                          icon: Icons.north_east_rounded,
                          onTap: owe > _epsilon
                              ? () => open('/home/i-owe')
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          const _FilterChips(),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// "↙ You get ≈ ₹15,142" on the balance card; opens the breakdown.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.amount,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String amount;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: onTap != null,
      label: '$label $amount',
      excludeSemantics: true,
      child: Material(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 15, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label[0].toUpperCase() + label.substring(1),
                        style: text.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          amount,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// All · Outstanding · You owe · Owe you, as chips (was a hidden menu).
class _FilterChips extends ConsumerWidget {
  const _FilterChips();

  static const _options = <(GroupsListFilter, String)>[
    (GroupsListFilter.all, AppStrings.filterChipAll),
    (GroupsListFilter.outstanding, AppStrings.filterChipOutstanding),
    (GroupsListFilter.youOwe, AppStrings.filterChipYouOwe),
    (GroupsListFilter.oweYou, AppStrings.filterChipOweYou),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final current = ref.watch(groupsListFilterProvider);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (value, label) = _options[i];
          final selected = value == current;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) {
              HapticService.instance.selection();
              ref.read(groupsListFilterProvider.notifier).set(value);
            },
            labelStyle: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary(isDark),
            ),
            selectedColor: AppColors.brand,
            backgroundColor: AppColors.surface(isDark),
            side: BorderSide(
              color: selected ? AppColors.brand : AppColors.divider(isDark),
            ),
            shape: const StadiumBorder(),
            visualDensity: VisualDensity.compact,
          );
        },
      ),
    );
  }
}
