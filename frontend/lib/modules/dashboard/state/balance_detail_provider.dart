import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/models.dart';
import '../../groups/state/groups_provider.dart';
import 'dashboard_provider.dart';

// Sources from groupsProvider (the full list, up to 50). The detail screens
// filter by PAIR-level totals (youAreOwedInGroup / youOweInGroup), NOT by the
// per-group net (myBalance). Reason: in a group like "Dami" a user may net
// +566 (myBalance positive) but still owe one specific member -1633; without
// pair-level filtering that group would vanish from the "You owe" drill-down
// even though the homescreen counts ₹1633 of debt there.
//
// Backwards compatibility: when an older backend hasn't shipped the new
// fields, GroupModel.fromJson derives them from myBalance so existing
// installs continue to work.

const double _epsilon = 0.005;

/// Groups where someone in the group owes the user money.
final owedToMeGroupsProvider = Provider<List<GroupModel>>((ref) {
  final groups = ref.watch(groupsProvider).value ?? const <GroupModel>[];
  return groups.where((g) => g.youAreOwedInGroup > _epsilon).toList()
    ..sort((a, b) => b.youAreOwedInGroup.compareTo(a.youAreOwedInGroup));
});

/// Groups where the user owes someone money.
final iOweGroupsProvider = Provider<List<GroupModel>>((ref) {
  final groups = ref.watch(groupsProvider).value ?? const <GroupModel>[];
  return groups.where((g) => g.youOweInGroup > _epsilon).toList()
    ..sort((a, b) => b.youOweInGroup.compareTo(a.youOweInGroup));
});

/// A total across groups: in the user's home currency, [approx] when
/// groups in other currencies were converted at today's rate.
typedef BalanceTotal = ({double amount, String? currency, bool approx});

/// Total amount owed to the user. From the dashboard (converted to the
/// home currency by the server); the plain sum of the groups until it has
/// loaded, which is right while every group shares one currency.
final totalOwedToMeProvider = Provider<BalanceTotal>((ref) {
  final dash = ref.watch(dashboardProvider).value;
  if (dash != null) {
    return (
      amount: dash.youAreOwed,
      currency: dash.currency,
      approx: dash.approx,
    );
  }
  final groups = ref.watch(owedToMeGroupsProvider);
  return (
    amount: groups.fold<double>(0, (sum, g) => sum + g.youAreOwedInGroup),
    currency: null,
    approx: false,
  );
});

/// Total amount the user owes; see [totalOwedToMeProvider].
final totalIOweProvider = Provider<BalanceTotal>((ref) {
  final dash = ref.watch(dashboardProvider).value;
  if (dash != null) {
    return (amount: dash.youOwe, currency: dash.currency, approx: dash.approx);
  }
  final groups = ref.watch(iOweGroupsProvider);
  return (
    amount: groups.fold<double>(0, (sum, g) => sum + g.youOweInGroup),
    currency: null,
    approx: false,
  );
});
