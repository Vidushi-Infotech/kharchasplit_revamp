import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/modules/groups/widgets/group_detail_skeleton.dart';

void main() {
  for (final width in [360.0, 800.0, 1300.0]) {
    testWidgets('lays out without overflow at $width wide', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: GroupDetailSkeleton(title: 'Paris'),
            ),
          ),
        ),
      );
      expect(find.text('Paris'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('without a known name it draws a placeholder bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: GroupDetailSkeleton()),
        ),
      ),
    );
    expect(find.byType(Text), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
