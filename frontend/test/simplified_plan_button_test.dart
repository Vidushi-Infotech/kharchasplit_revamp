import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/modules/groups/state/groups_list_view.dart';
import 'package:kharchasplit/models/group_model.dart';
import 'package:kharchasplit/modules/groups/state/group_open_balances.dart';
import 'package:kharchasplit/modules/groups/widgets/group_row_card.dart';
import 'package:kharchasplit/modules/groups/widgets/simplified_plan_button.dart';

GroupPersonBalance _p(String name, double net) =>
    GroupPersonBalance(userId: name, name: name, net: net, currency: 'EUR');

Future<void> _pump(WidgetTester t, List<GroupPersonBalance> people) =>
    t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SimplifiedPlanButton(groupId: 'g', people: people),
          ),
        ),
      ),
    );

void main() {
  testWidgets('one payment: names who', (t) async {
    await _pump(t, [_p('Emma Koch', -15)]);
    expect(find.text('Pay Emma K.'), findsOneWidget);
  });

  testWidgets('several payments: Pay opens the sheet', (t) async {
    await _pump(t, [_p('Noah Schulz', -20), _p('Emma Koch', -5)]);
    await t.tap(find.text('Pay'));
    await t.pumpAndSettle();
    expect(find.text('Who do you want to pay?'), findsOneWidget);
  });

  testWidgets('only paid to you: Remind them, no "One by one"', (t) async {
    await _pump(t, [_p('Lukas Wagner', 5)]);
    expect(find.text('Remind Lukas W.'), findsOneWidget);
    expect(find.text('One by one'), findsNothing);
  });

  testWidgets('you owe: "One by one" sits next to the plan', (t) async {
    await _pump(t, [_p('Emma Koch', -15)]);
    expect(find.text('One by one'), findsOneWidget);
  });

  testWidgets('"One by one" on a card opens only the sheet, not the group', (
    t,
  ) async {
    var opened = 0;
    final group = GroupModel(
      id: 'g',
      name: 'Paris',
      coverEmoji: '👥',
      members: const [],
      myBalance: -15,
      totalExpenses: 790,
      currency: 'EUR',
      simplifyDebts: true,
      createdAt: DateTime(2026),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          groupOneByOneProvider('g').overrideWithValue([
            _p('Shoaib Test', -60),
            _p('Emma Koch', -20),
          ]),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                GroupRowCard(
                  group: group,
                  people: [_p('Emma Koch', -15)],
                  onTap: () => opened++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Pay Emma K.'), findsOneWidget);
    await t.tap(find.text('One by one'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Pay one by one'), findsOneWidget);
    expect(find.text('Shoaib T.'), findsOneWidget);
    expect(opened, 0);
  });
}
