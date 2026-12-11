import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/models/group_model.dart';
import 'package:kharchasplit/modules/groups/state/groups_list_view.dart';
import 'package:kharchasplit/modules/groups/widgets/group_balance_summary.dart';
import 'package:kharchasplit/modules/groups/widgets/group_row_card.dart';

GroupPersonBalance _p(String name, double net) =>
    GroupPersonBalance(userId: name, name: name, net: net, currency: 'EUR');

Widget _app(Widget child) => ProviderScope(
  child: MaterialApp(home: Scaffold(body: ListView(children: [child]))),
);

void main() {
  testWidgets('one person: their name, Pay acts on them', (tester) async {
    await tester.pumpWidget(
      _app(GroupBalanceTile(groupId: 'g', people: [_p('Shoaib Test', -60)])),
    );
    expect(find.text('Shoaib T.'), findsOneWidget);
    expect(find.text('YOU OWE'), findsOneWidget);
    expect(find.text('Pay'), findsOneWidget);
  });

  testWidgets('9 people: one tile; Pay opens everyone in a sheet', (
    tester,
  ) async {
    final people = [for (var i = 0; i < 9; i++) _p('Person $i', -10.0 - i)];
    await tester.pumpWidget(_app(GroupBalanceTile(groupId: 'g', people: people)));
    expect(find.text('YOU OWE · 9'), findsOneWidget);
    expect(find.text('€126.00'), findsOneWidget);
    await tester.tap(find.text('Pay'));
    await tester.pumpAndSettle();
    expect(find.text('Who do you want to pay?'), findsOneWidget);
  });

  testWidgets('a card has a tile per side, the same size for any group', (
    tester,
  ) async {
    final group = GroupModel(
      id: 'g',
      name: 'Paris',
      coverEmoji: '👥',
      members: const [],
      myBalance: -15,
      totalExpenses: 840,
      currency: 'EUR',
      createdAt: DateTime(2026),
    );
    Future<double> height(int each) async {
      await tester.pumpWidget(
        _app(
          GroupRowCard(
            group: group,
            people: [
              for (var i = 0; i < each; i++) _p('Owe $i', -10),
              for (var i = 0; i < each; i++) _p('Get $i', 10),
            ],
          ),
        ),
      );
      return tester.getSize(find.byType(GroupRowCard)).height;
    }

    final small = await height(2);
    expect(find.text('YOU OWE · 2'), findsOneWidget);
    expect(find.text('YOU GET · 2'), findsOneWidget);
    expect(find.text('Remind'), findsOneWidget);
    expect(await height(25), small);
  });
}
