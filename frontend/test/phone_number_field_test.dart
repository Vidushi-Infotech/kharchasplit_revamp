import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/components/inputs/phone_number_field.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

void main() {
  Future<({TextEditingController text, List<IsoCode> picked})> pump(
    WidgetTester tester,
  ) async {
    final text = TextEditingController();
    final picked = <IsoCode>[];
    var country = IsoCode.IN;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => PhoneNumberField(
              controller: text,
              country: country,
              isDark: false,
              onCountryChanged: (c) => setState(() {
                country = c;
                picked.add(c);
              }),
            ),
          ),
        ),
      ),
    );
    addTearDown(text.dispose);
    return (text: text, picked: picked);
  }

  testWidgets('shows India by default and lets you pick Germany', (
    tester,
  ) async {
    final r = await pump(tester);
    expect(find.text('+91'), findsOneWidget);

    await tester.tap(find.text('+91'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'germ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Germany'));
    await tester.pumpAndSettle();

    expect(r.picked, [IsoCode.DE]);
    expect(find.text('+49'), findsOneWidget);
  });

  testWidgets('search by dial code', (tester) async {
    await pump(tester);
    await tester.tap(find.text('+91'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '+44');
    await tester.pumpAndSettle();
    expect(find.text('United Kingdom'), findsOneWidget);
  });

  testWidgets('pasting a full +44 number switches the country', (tester) async {
    final r = await pump(tester);
    await tester.enterText(find.byType(TextField), '+44 7400 123456');
    await tester.pump();
    expect(r.picked, [IsoCode.GB]);
    expect(r.text.text, '7400123456');
    expect(find.text('+44'), findsOneWidget);
  });
}
