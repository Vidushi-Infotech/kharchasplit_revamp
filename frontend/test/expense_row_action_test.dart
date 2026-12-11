import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/modules/groups/state/group_open_balances.dart';
import 'package:kharchasplit/modules/groups/state/groups_list_view.dart';

GroupPersonBalance _open(String id, double net) =>
    GroupPersonBalance(userId: id, name: id, net: net, currency: 'EUR');

void main() {
  test('you borrowed €20 from Emma, €20 still open: Pay €20', () {
    final p = expenseActionPeople({'emma': -20}, {'emma': _open('emma', -20)});
    expect([p.single.userId, p.single.net], ['emma', -20]);
  });

  test('never more than what is still open with them', () {
    // Shoaib: €100 on this expense, but only €60 left overall.
    final p = expenseActionPeople({'sh': -100}, {'sh': _open('sh', -60)});
    expect(p.single.net, -60);
  });

  test('already paid back, or now they owe you: no button', () {
    expect(expenseActionPeople({'emma': -20}, const {}), isEmpty);
    expect(
      expenseActionPeople({'emma': -20}, {'emma': _open('emma', 15)}),
      isEmpty,
    );
  });

  test('you lent to two people: both, largest first', () {
    final p = expenseActionPeople(
      {'a': 10, 'b': 30},
      {'a': _open('a', 10), 'b': _open('b', 25)},
    );
    expect([for (final x in p) x.userId], ['b', 'a']);
    expect(p.first.net, 25);
  });
}
