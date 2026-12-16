import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/components/states/empty_state_widget.dart';

void main() {
  testWidgets('a long action label stays on one line, not cut', (tester) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyStateWidget(
            icon: '📊',
            title: 'Nothing this month yet',
            subtitle: 'Add expenses or income and see where your money goes.',
            actionLabel: 'Add personal expense',
            onActionPressed: () {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final label = tester.renderObject<RenderParagraph>(
      find.text('Add personal expense'),
    );
    expect(label.didExceedMaxLines, isFalse);
    expect(tester.getSize(find.byType(ElevatedButton)).width, greaterThan(200));
  });
}
