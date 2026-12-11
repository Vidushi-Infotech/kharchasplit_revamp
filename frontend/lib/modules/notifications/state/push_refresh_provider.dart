import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/push_service.dart';
import '../../dashboard/state/dashboard_provider.dart';
import '../../expenses/state/expense_comments_provider.dart';
import '../../expenses/state/expense_detail_provider.dart';
import '../../expenses/state/expense_history_provider.dart';
import '../../expenses/state/recurring_rule_provider.dart';
import '../../groups/state/group_detail_provider.dart';
import '../../groups/state/groups_provider.dart';
import '../../settlements/state/pending_settlements_provider.dart';

/// Push types that change balances, membership or the group list. When one
/// arrives while the app is in the foreground, the affected data is
/// refetched so whatever screen is open shows it without a pull-to-refresh
/// (e.g. the receiver sees "Settled" the moment the payer settles).
const _balanceTypes = <String>{
  'EXPENSE_ADDED',
  // A recurring rule added this occurrence — same as an expense added.
  'RECURRING_EXPENSE_ADDED',
  'EXPENSE_UPDATED',
  'EXPENSE_DELETED',
  'SETTLEMENT_CREATED',
  'SETTLEMENT_CONFIRMED',
  'SETTLEMENT_DELETED',
  'BALANCE_WRITTEN_OFF',
  'PAYMENT_NOT_RECEIVED',
  'SETTLE_ALL_RECEIVED',
  // Who pays whom changed (not how much in total).
  'SIMPLIFY_DEBTS_CHANGED',
};

const _groupListTypes = <String>{
  'GROUP_INVITE',
  'GROUP_ARCHIVED',
  'GROUP_COMPLETED',
  'GROUP_DELETED',
  'REMOVED_FROM_GROUP',
  'MEMBER_ADDED',
  'SIMPLIFY_DEBTS_CHANGED',
  'MEMBER_LEFT',
  'MEMBER_REMOVED',
  // Group cards carry balances too; a rejected payment or a settle-all
  // (which spans groups, no groupId) changes them.
  'PAYMENT_NOT_RECEIVED',
  'SETTLE_ALL_RECEIVED',
};

/// Keep-alive listener; read it once from the app root to start it.
final pushRefreshProvider = Provider<void>((ref) {
  if (!PushService.isSupportedPlatform) return;

  final StreamSubscription sub =
      PushService.instance.onForegroundMessage.listen((message) {
    final type = (message.data['type'] ?? '').toString();
    final groupId = (message.data['groupId'] ?? '').toString();
    // A new comment only changes that expense's thread (if it's open).
    if (type == 'EXPENSE_COMMENT') {
      final expenseId = (message.data['expenseId'] ?? '').toString();
      if (expenseId.isNotEmpty) {
        ref.invalidate(expenseCommentsProvider(expenseId));
      }
      return;
    }
    // An edited / deleted expense: refresh its detail + history if open.
    if (type == 'EXPENSE_UPDATED' || type == 'EXPENSE_DELETED') {
      final expenseId = (message.data['expenseId'] ?? '').toString();
      if (expenseId.isNotEmpty) {
        ref.invalidate(expenseDetailProvider(expenseId));
        ref.invalidate(expenseHistoryProvider(expenseId));
      }
    }
    // A rule moved on (next date) or was paused: refresh the group's list.
    if ((type == 'RECURRING_EXPENSE_ADDED' || type == 'RECURRING_PAUSED') &&
        groupId.isNotEmpty) {
      ref.invalidate(groupRecurringRulesProvider(groupId));
    }
    final touchesBalances = _balanceTypes.contains(type);
    final touchesGroups = _groupListTypes.contains(type);
    if (!touchesBalances && !touchesGroups) return;

    ref.invalidate(dashboardProvider);
    if (touchesGroups) ref.invalidate(groupsProvider);
    if (groupId.isNotEmpty) {
      ref.invalidate(groupDetailProvider(groupId));
      if (touchesBalances) {
        ref.invalidate(pendingIncomingSettlementsProvider(groupId));
        ref.invalidate(pendingOutgoingSettlementsProvider(groupId));
      }
    }
  });
  ref.onDispose(sub.cancel);
});
