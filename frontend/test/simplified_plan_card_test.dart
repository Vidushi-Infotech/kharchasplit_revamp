import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/modules/groups/state/group_open_balances.dart';
import 'package:kharchasplit/modules/groups/state/groups_list_view.dart';
import 'package:kharchasplit/modules/groups/widgets/simplified_plan_card.dart';

GroupPersonBalance _p(String name, double net) =>
    GroupPersonBalance(userId: name, name: name, net: net, currency: 'EUR');

Future<void> _pump(WidgetTester t, List<GroupPersonBalance> people) =>
    t.pumpWidget(
      ProviderScope(
        overrides: [
          groupOpenBalancesProvider('g').overrideWithValue({
            for (final p in people) p.userId: p,
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SimplifiedPlanCard(groupId: 'g', onSeeAll: () {}),
          ),
        ),
      ),
    );

void main() {
  testWidgets('you pay one person: says so, Pay right there', (t) async {
    await _pump(t, [_p('Emma Koch', -15)]);
    expect(find.text('Simplified plan'), findsOneWidget);
    expect(
      find.text('To settle up, you only need to make 1 payment.'),
      findsOneWidget,
    );
    expect(find.text('Emma K.'), findsOneWidget);
    expect(find.text('Pay'), findsOneWidget);
  });

  testWidgets('you pay first, then who pays you', (t) async {
    await _pump(t, [_p('Lukas Wagner', 5), _p('Noah Schulz', -20)]);
    final noah = t.getTopLeft(find.text('Noah S.')).dy;
    final lukas = t.getTopLeft(find.text('Lukas W.')).dy;
    expect(noah, lessThan(lukas));
    expect(find.text('Remind'), findsOneWidget);
  });

  testWidgets('nothing open: settled message, no buttons', (t) async {
    await _pump(t, []);
    expect(find.text("You're settled up here. Nothing to pay. 🎉"), findsOneWidget);
    expect(find.text('Pay'), findsNothing);
  });
}
