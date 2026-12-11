import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/components/system/keyboard_behavior.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required TextInputType type,
    double keyboard = 300,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(viewInsets: EdgeInsets.only(bottom: keyboard)),
          child: KeyboardBehavior(child: child!),
        ),
        home: Scaffold(
          body: ListView(
            children: [
              TextField(key: const Key('field'), keyboardType: type),
              const SizedBox(height: 2000, child: Text('empty space')),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> focus(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();
  }

  bool focused(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  testWidgets('iOS: a Done bar over number keyboards closes the keyboard', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await pump(
      tester,
      type: const TextInputType.numberWithOptions(decimal: true),
    );
    await focus(tester);
    expect(find.text('Done'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(focused(tester), isFalse);
    expect(find.text('Done'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('iOS: no Done bar for text keyboards (they have a return key)', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await pump(tester, type: TextInputType.text);
    await focus(tester);
    expect(find.text('Done'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Android: no Done bar (its keyboards have one)', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await pump(tester, type: TextInputType.number);
    await focus(tester);
    expect(find.text('Done'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('tapping outside a field closes the keyboard', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await pump(tester, type: TextInputType.text);
    await focus(tester);
    expect(focused(tester), isTrue);
    await tester.tapAt(const Offset(400, 200));
    await tester.pump();
    expect(focused(tester), isFalse);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final (platform, staysOpen) in [
    (TargetPlatform.iOS, false),
    (TargetPlatform.android, true),
  ]) {
    testWidgets('$platform: keyboard on a scroll stays open = $staysOpen', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      await pump(tester, type: TextInputType.text);
      await focus(tester);
      // Above the 300px keyboard (the body is the top 300px).
      await tester.dragFrom(const Offset(400, 200), const Offset(0, -60));
      await tester.pump();
      expect(focused(tester), staysOpen);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  test('autofill and autocorrect follow the keyboard', () {
    expect(autofillHintsFor(TextInputType.emailAddress), ['email']);
    expect(autofillHintsFor(TextInputType.name), ['name']);
    expect(autofillHintsFor(TextInputType.text), isNull);
    expect(autocorrectFor(TextInputType.text), isTrue);
    expect(autocorrectFor(TextInputType.emailAddress), isFalse);
    expect(autocorrectFor(TextInputType.url), isFalse);
  });
}
