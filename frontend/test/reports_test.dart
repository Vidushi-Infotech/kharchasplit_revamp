import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kharchasplit/modules/reports/screens/reports_screen.dart';
import 'package:kharchasplit/modules/reports/state/reports_provider.dart';

Map<String, dynamic> _json({bool empty = false}) => {
  'period': 'month',
  'currency': 'INR',
  'approx': true,
  'window': {'bucket': 'day'},
  'summary': {
    'spent': empty ? 0 : 1250,
    'prevSpent': 500,
    'changePercent': empty ? null : 150,
    'paid': empty ? 0 : 2000,
    'expenseCount': empty ? 0 : 3,
    'avgPerDay': 312.5,
    'avgPerExpense': 416.67,
    'busiest': empty ? null : {'key': '2026-12-01', 'spent': 900},
  },
  'categories': empty
      ? []
      : [
          {'category': 'food', 'amount': 1150, 'count': 2, 'percent': 92, 'prevAmount': 500, 'changePercent': 130},
          {'category': 'travel', 'amount': 100, 'count': 1, 'percent': 8, 'prevAmount': 0, 'changePercent': null},
        ],
  'trend': [
    {'key': '2026-12-01', 'spent': empty ? 0 : 900, 'paid': 0},
    {'key': '2026-12-02', 'spent': empty ? 0 : 250, 'paid': 1000},
    {'key': '2026-12-03', 'spent': empty ? 0 : 100, 'paid': 0},
  ],
  'weekdays': empty ? [0, 0, 0, 0, 0, 0, 0] : [0, 900, 250, 100, 0, 0, 0],
  'groups': empty
      ? []
      : [
          {'groupId': 'g1', 'name': 'Goa trip', 'isDirect': false, 'spent': 1250, 'paid': 2000, 'count': 3},
        ],
  'topPeople': empty
      ? []
      : [
          {'userId': 'u2', 'name': 'Asha Rao', 'count': 2, 'amount': 350},
        ],
  'topExpenses': empty
      ? []
      : [
          {'id': 'e1', 'description': 'Beach shack dinner', 'category': 'food', 'date': '2026-12-01', 'groupName': 'Goa trip', 'amount': 900, 'total': 3600},
        ],
  'settlements': {'paid': 300, 'received': 90},
  'youOwe': 120,
  'owedToYou': 450,
};

Widget _app() => MaterialApp.router(
  routerConfig: GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const ReportsScreen())],
  ),
);

void main() {
  test('parses the report', () {
    final r = UserReport.fromJson(_json());
    expect(r.summary.spent, 1250);
    expect(r.summary.changePercent, 150);
    expect(r.categories.first.id, 'food');
    expect(r.categories.last.changePercent, isNull);
    expect(r.weekdays, hasLength(7));
    expect(r.topExpenses.single.date, DateTime(2026, 12, 1));
    expect(r.settledReceived, 90);
    expect(r.approx, isTrue);
    expect(r.isEmpty, isFalse);
  });

  test('older servers: only the old fields still give a report', () {
    final r = UserReport.fromJson({'totalSpending': 40, 'youOwe': 5});
    expect(r.summary.spent, 40);
    expect(r.weekdays, List.filled(7, 0.0));
    expect(r.categories, isEmpty);
  });

  test('insights say what changed and where the money went', () {
    final lines = reportInsights(
      UserReport.fromJson(_json()),
      ReportsPeriod.month,
      (v) => '₹${v.toStringAsFixed(0)}',
    );
    expect(lines, [
      'You spent 150% more than last month (₹500).',
      'Food is 92% of your spending (₹1150).',
      'Food is up 130% on last month.',
      'You spend the most on Tuesdays (72%).',
      'You shared 2 expenses with Asha Rao.',
      'You paid ₹750 more than your share, for others.',
    ]);
    expect(
      reportInsights(UserReport.fromJson(_json(empty: true)), ReportsPeriod.month, (v) => '$v'),
      isEmpty,
    );
  });

  for (final width in [360.0, 800.0, 1300.0]) {
    testWidgets('screen lays out at $width wide', (tester) async {
      tester.view.physicalSize = Size(width, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportsProvider.overrideWith((ref) async => UserReport.fromJson(_json())),
          ],
          child: _app(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('By category'), findsOneWidget);
      expect(find.text('Beach shack dinner'), findsOneWidget);
    });
  }

  testWidgets('nothing spent: an empty state, balances still shown', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportsProvider.overrideWith((ref) async => UserReport.fromJson(_json(empty: true))),
        ],
        child: _app(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nothing to report yet'), findsOneWidget);
    expect(find.text('Payments & balances'), findsOneWidget);
  });
}
