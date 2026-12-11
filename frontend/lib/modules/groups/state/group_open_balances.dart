import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../auth/state/auth_provider.dart';
import 'group_balance_helpers.dart';
import 'group_detail_provider.dart';
import 'group_member_balances.dart';
import 'groups_list_view.dart';

/// Your open balance with each member of a group, by user id (positive =
/// they owe you). The same numbers as the Balances screen.
final groupOpenBalancesProvider = Provider.autoDispose
    .family<Map<String, GroupPersonBalance>, String>((ref, groupId) {
      final detail = ref.watch(groupDetailProvider(groupId)).value;
      final myId = ref.watch(myIdProvider);
      if (detail == null || myId == null) return const {};
      final summary = buildViewerSummary(detail, myId);
      return {
        for (final l in summary.lines)
          l.other.id: GroupPersonBalance(
            userId: l.other.id,
            name: l.other.name.trim().isEmpty
                ? AppStrings.formerMember
                : l.other.name,
            net: l.amount,
            currency: detail.group.currency,
          ),
      };
    });

/// Who to pay / remind for one expense: the people it is with, for at
/// most what is still open with each (an expense already paid back, or
/// netted against another one, gets no button).
List<GroupPersonBalance> expenseActionPeople(
  Map<String, double> counterparts,
  Map<String, GroupPersonBalance> open,
) {
  final out = <GroupPersonBalance>[];
  for (final e in counterparts.entries) {
    final o = open[e.key];
    if (o == null || o.net.sign != e.value.sign) continue;
    final amount = e.value.abs() < o.net.abs() ? e.value.abs() : o.net.abs();
    if (amount < 0.005) continue;
    out.add(
      GroupPersonBalance(
        userId: o.userId,
        name: o.name,
        net: e.value.sign * amount,
        currency: o.currency,
      ),
    );
  }
  out.sort((a, b) => b.net.abs().compareTo(a.net.abs()));
  return out;
}

/// "Pay one by one" in a simplified group: what you owe each person from
/// the expenses themselves (payments counted), ignoring the plan. null
/// while the group is loading. Only the people you owe — reminding by
/// these amounts would contradict the plan the server reminds by.
final groupOneByOneProvider = Provider.autoDispose
    .family<List<GroupPersonBalance>?, String>((ref, groupId) {
      final detail = ref.watch(groupDetailProvider(groupId)).value;
      final myId = ref.watch(myIdProvider);
      if (detail == null || myId == null) return null;
      final byId = {for (final m in detail.members) m.id: m};
      final pair = groupPairwiseDebts(myId: myId, detail: detail);
      return [
        for (final e in pair.entries)
          if (e.value > 0.005)
            GroupPersonBalance(
              userId: e.key,
              name: (byId[e.key]?.name.trim().isNotEmpty ?? false)
                  ? byId[e.key]!.name
                  : AppStrings.formerMember,
              net: -e.value,
              currency: detail.group.currency,
            ),
      ]..sort((a, b) => b.net.abs().compareTo(a.net.abs()));
    });
