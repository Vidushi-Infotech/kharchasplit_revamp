import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/models/group_model.dart';
import 'package:kharchasplit/modules/groups/state/groups_list_view.dart';

GroupModel _group({
  double balance = 0,
  double spent = 0,
  double youOwe = 0,
  bool simplify = false,
}) => GroupModel(
  id: 'g',
  name: 'g',
  coverEmoji: '👥',
  members: const [],
  myBalance: balance,
  totalExpenses: spent,
  youOweInGroup: youOwe,
  simplifyDebts: simplify,
  createdAt: DateTime(2026),
);

GroupPersonBalance _p(String id, double net) =>
    GroupPersonBalance(userId: id, name: id, net: net, currency: 'EUR');

void main() {
  test('money still open: live', () {
    expect(isGroupLive(_group(balance: 120, spent: 500)), isTrue);
    expect(isGroupLive(_group(balance: -40, spent: 500)), isTrue);
  });

  test('no expenses yet: live (just created)', () {
    expect(isGroupLive(_group()), isTrue);
  });

  test('everything paid back: settled, folded away', () {
    expect(isGroupLive(_group(spent: 500)), isFalse);
    // Rounding noise is not money.
    expect(isGroupLive(_group(balance: 0.001, spent: 500)), isFalse);
  });

  test('Settle up on a row: pay the one person you owe directly', () {
    final s = groupSettleAction(
      _group(balance: -20, spent: 100, youOwe: 20),
      [_p('asha', -20)],
    )!;
    expect(s.youOwe, isTrue);
    final pay = s.action as SettlePayOne;
    expect([pay.userId, pay.amount], ['asha', 20]);
  });

  test('several to pay, only owed, or simplified: the Balances page', () {
    final several = groupSettleAction(
      _group(balance: -30, spent: 100, youOwe: 30),
      [_p('a', -10), _p('b', -20)],
    )!;
    expect(several.action, isA<SettleOpenBalances>());
    expect(several.youOwe, isTrue);

    final owed = groupSettleAction(_group(balance: 40, spent: 80), [
      _p('a', 40),
    ])!;
    expect(owed.action, isA<SettleOpenBalances>());
    expect(owed.youOwe, isFalse);

    final simplified = groupSettleAction(
      _group(balance: -20, spent: 100, youOwe: 20, simplify: true),
      [_p('a', -20)],
    )!;
    expect(simplified.action, isA<SettleOpenBalances>());
  });

  test('nothing open: no button', () {
    expect(groupSettleAction(_group(spent: 100), const []), isNull);
    expect(groupSettleAction(_group(), const []), isNull);
  });
}
