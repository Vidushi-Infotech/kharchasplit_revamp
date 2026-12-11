import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/avatar/avatar_widget.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/name_format.dart';
import '../../../models/user_model.dart';
import '../state/group_detail_provider.dart';
import '../state/group_open_balances.dart';
import 'group_member_actions.dart';
import 'group_person_balance_row.dart';

/// The group's people in a row under its name: face, short name and
/// where you stand with each ("owes you €75" / "you owe €60" /
/// "settled"). People with money open come first; a tap pays or reminds
/// them. "+ Add" at the end invites someone (not in a one-to-one group).
class GroupMembersStrip extends ConsumerWidget {
  const GroupMembersStrip({
    super.key,
    required this.detail,
    required this.myId,
    this.horizontalPadding = 16,
  });

  final GroupDetail detail;
  final String? myId;
  final double horizontalPadding;

  static const _itemWidth = 76.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(groupOpenBalancesProvider(detail.group.id));
    final others = [
      for (final m in detail.members)
        if (m.id != myId) m,
    ];
    // Open balances first, largest first; then everyone else by name.
    others.sort((a, b) {
      final x = open[a.id]?.net.abs() ?? 0;
      final y = open[b.id]?.net.abs() ?? 0;
      if (x != y) return y.compareTo(x);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    final canAdd = !detail.group.isDirect && !detail.group.isArchived;

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        itemCount: others.length + (canAdd ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          if (i == others.length) {
            return _AddMember(
              width: _itemWidth,
              onTap: () => showGroupInviteDialog(detail.group.id, context, ref),
            );
          }
          final m = others[i];
          return _Member(
            width: _itemWidth,
            member: m,
            balance: open[m.id]?.net ?? 0,
            currency: detail.group.currency,
            onTap: open[m.id] == null
                ? null
                : () => GroupPersonActions.run(
                    context,
                    detail.group.id,
                    open[m.id]!,
                  ),
          );
        },
      ),
    );
  }
}

class _Member extends StatelessWidget {
  const _Member({
    required this.width,
    required this.member,
    required this.balance,
    required this.currency,
    required this.onTap,
  });

  final double width;
  final UserModel member;

  /// Positive = they owe you.
  final double balance;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final name = member.name.trim().isEmpty
        ? AppStrings.formerMember
        : NameFormat.short(member.name);
    final amount = CurrencyFormatter.format(
      balance.abs(),
      currency: currency,
      decimalPlaces: balance.abs() == balance.abs().roundToDouble() ? 0 : null,
    );
    final (status, color) = balance > 0.004
        ? (amount, AppColors.owed)
        : balance < -0.004
        ? (amount, AppColors.owe)
        : (AppStrings.settledUpLower, AppColors.textSecondary(isDark));
    final ring = balance.abs() > 0.004 ? color : AppColors.divider(isDark);

    return Semantics(
      button: onTap != null,
      label: balance > 0.004
          ? AppStrings.nameOwesYou(name, amount)
          : balance < -0.004
          ? AppStrings.youOweName(name, amount)
          : '$name, ${AppStrings.settledUpLower}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ring, width: 2),
                ),
                child: AvatarWidget(
                  name: member.name,
                  imageUrl: member.avatarUrl,
                  radius: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(
                  color: AppColors.textPrimary(isDark),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddMember extends StatelessWidget {
  const _AddMember({required this.width, required this.onTap});

  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: AppStrings.addPeopleToGroup,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              const SizedBox(height: 4),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.brand.withValues(alpha: isDark ? 0.2 : 0.08),
                  border: Border.all(
                    color: AppColors.brand.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.brand,
                  size: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.add,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.brand,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
