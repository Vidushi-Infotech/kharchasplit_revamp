import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/name_format.dart';
import '../../../models/group_model.dart';
import '../../friends/state/friends_provider.dart';

/// Filter menu on the Groups tab.
enum GroupsListFilter { all, outstanding, youOwe, oweYou }

final groupsListFilterProvider =
    NotifierProvider<GroupsListFilterNotifier, GroupsListFilter>(
      GroupsListFilterNotifier.new,
    );

class GroupsListFilterNotifier extends Notifier<GroupsListFilter> {
  @override
  GroupsListFilter build() => GroupsListFilter.all;

  void set(GroupsListFilter value) => state = value;
}

/// Whether the archived groups are listed under the active ones.
final showArchivedGroupsProvider =
    NotifierProvider<ShowArchivedGroupsNotifier, bool>(
      ShowArchivedGroupsNotifier.new,
    );

class ShowArchivedGroupsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Whether the settled-up groups are listed (under the live ones). Closed
/// by default, so the Groups tab shows the groups that need something.
final showSettledGroupsProvider =
    NotifierProvider<ShowSettledGroupsNotifier, bool>(
      ShowSettledGroupsNotifier.new,
    );

class ShowSettledGroupsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// A group to keep open on the Groups tab: money still open in it, or no
/// expenses yet (just created, about to be used). A settled group, all
/// paid back, goes in the collapsed "Settled up" section.
bool isGroupLive(GroupModel g) =>
    g.myBalance.abs() > _epsilon || g.totalExpenses.abs() < _epsilon;

/// Balances below this are rounding noise, not money.
const double _epsilon = 0.005;

/// Groups matching [filter], by the signed balance shown on each row.
List<GroupModel> filterGroups(
  Iterable<GroupModel> groups,
  GroupsListFilter filter,
) => groups.where((g) {
  final b = g.myBalance;
  return switch (filter) {
    GroupsListFilter.all => true,
    GroupsListFilter.outstanding => b.abs() > _epsilon,
    GroupsListFilter.youOwe => b < -_epsilon,
    GroupsListFilter.oweYou => b > _epsilon,
  };
}).toList();

/// One person's open balance with you inside one group.
class GroupPersonBalance {
  const GroupPersonBalance({
    this.userId = '',
    required this.name,
    required this.net,
    required this.currency,
  });

  final String userId;
  final String name;

  /// Positive = they owe you; negative = you owe them.
  final double net;

  /// ISO code, e.g. `INR`.
  final String currency;
}

/// Per-group, per-person balances, regrouped from the friends ledger
/// (GET /users/:id/friends `groups[]`) — data the app already has, so the
/// Groups rows need no extra request. Largest balance first.
final groupPersonBalancesProvider =
    Provider<Map<String, List<GroupPersonBalance>>>((ref) {
      final friends = ref.watch(friendsProvider).value ?? const [];
      return groupPersonBalancesFrom(friends);
    });

/// Pure part of [groupPersonBalancesProvider].
Map<String, List<GroupPersonBalance>> groupPersonBalancesFrom(
  List<FriendBalance> friends,
) {
  final out = <String, List<GroupPersonBalance>>{};
  for (final f in friends) {
    for (final g in f.groups) {
      if (g.net.abs() <= _epsilon) continue;
      out
          .putIfAbsent(g.groupId, () => [])
          .add(
            GroupPersonBalance(
              userId: f.user.id,
              name: f.user.name,
              net: g.net,
              currency: g.currency,
            ),
          );
    }
  }
  for (final list in out.values) {
    list.sort((a, b) => b.net.abs().compareTo(a.net.abs()));
  }
  return out;
}

/// Gray lines under a group's name: up to two "Test F. owes you ₹200" /
/// "You owe Test R. ₹50", then "Plus N more balances". Empty when the
/// group is settled — and for groups with simplify debts on, whose
/// settle-up plan differs from the pairwise ledger (the trailing amount
/// still shows the total).
List<String> groupBalanceLines(
  GroupModel group,
  List<GroupPersonBalance> people,
) {
  if (group.simplifyDebts || people.isEmpty) return const [];
  final lines = <String>[
    for (final p in people.take(2))
      p.net > 0
          ? AppStrings.nameOwesYou(
              NameFormat.short(p.name),
              CurrencyFormatter.format(p.net.abs(), currency: p.currency),
            )
          : AppStrings.youOweName(
              NameFormat.short(p.name),
              CurrencyFormatter.format(p.net.abs(), currency: p.currency),
            ),
  ];
  if (people.length > 2) {
    lines.add(AppStrings.plusMoreBalances(people.length - 2));
  }
  return lines;
}

/// Where "Settle up" on a group's row goes.
sealed class GroupSettleAction {
  const GroupSettleAction();
}

/// You owe exactly one person: straight to paying them.
class SettlePayOne extends GroupSettleAction {
  const SettlePayOne(this.userId, this.amount);
  final String userId;
  final double amount;
}

/// Several people, only money owed to you, or simplified debts: the
/// group's Balances page, to pick who.
class SettleOpenBalances extends GroupSettleAction {
  const SettleOpenBalances();
}

/// The row's Settle up button: null when the group has nothing open
/// (settled, no expenses, archived). [youOwe] = whether it is your move
/// (the button is the strong one then).
({GroupSettleAction action, bool youOwe})? groupSettleAction(
  GroupModel group,
  List<GroupPersonBalance> people,
) {
  if (group.isArchived || group.myBalance.abs() <= _epsilon) return null;
  final owe = [
    for (final p in people)
      if (p.net < -_epsilon) p,
  ];
  final youOwe = group.youOweInGroup > _epsilon || owe.isNotEmpty;
  if (!group.simplifyDebts && owe.length == 1 && owe.single.userId.isNotEmpty) {
    return (
      action: SettlePayOne(owe.single.userId, -owe.single.net),
      youOwe: true,
    );
  }
  return (action: const SettleOpenBalances(), youOwe: youOwe);
}
