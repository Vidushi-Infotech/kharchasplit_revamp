import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/core/currency/currency_detector.dart';
import 'package:kharchasplit/models/user_model.dart';
import 'package:kharchasplit/modules/auth/state/auth_provider.dart';
import 'package:kharchasplit/modules/profile/state/currency_setup_provider.dart';
import 'package:kharchasplit/modules/profile/widgets/currency_prompt_strip.dart';

class _FakeAuth extends AuthNotifier {
  _FakeAuth(this.user);
  final UserModel user;

  @override
  AuthData build() => AuthData(user: user);
}

class _FakeSetup extends CurrencySetup {
  _FakeSetup(super.ref, this.calls);
  final List<String> calls;

  @override
  Future<bool> accept(CurrencySuggestion s) async {
    calls.add('accept ${s.currency}');
    return true;
  }

  @override
  Future<bool> keep() async {
    calls.add('keep');
    return true;
  }
}

void main() {
  UserModel user({String currency = 'INR', String source = 'default'}) =>
      UserModel(
        id: 'u1',
        name: 'Asha',
        email: 'a@example.com',
        phone: '+4915123456789',
        preferredCurrency: currency,
        currencySource: source,
        createdAt: DateTime(2026),
      );

  Future<List<String>> pump(
    WidgetTester tester,
    UserModel u,
    CurrencySuggestion suggestion,
  ) async {
    final calls = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _FakeAuth(u)),
          currencySuggestionProvider.overrideWith((ref) async => suggestion),
          currencySetupProvider.overrideWith((ref) => _FakeSetup(ref, calls)),
        ],
        child: const MaterialApp(home: Scaffold(body: CurrencyPromptStrip())),
      ),
    );
    await tester.pumpAndSettle();
    return calls;
  }

  const germany = CurrencySuggestion('EUR', 'DE');

  testWidgets('asks a never-set user in Germany, and saves the answer', (
    tester,
  ) async {
    final calls = await pump(tester, user(), germany);
    expect(find.textContaining("you're in Germany"), findsOneWidget);
    await tester.tap(find.text('Use EUR'));
    await tester.pumpAndSettle();
    expect(calls, ['accept EUR']);
  });

  testWidgets('"Keep ₹" keeps rupees', (tester) async {
    final calls = await pump(tester, user(), germany);
    await tester.tap(find.text('Keep ₹'));
    await tester.pumpAndSettle();
    expect(calls, ['keep']);
  });

  testWidgets('says nothing once the currency was chosen', (tester) async {
    await pump(tester, user(source: 'manual'), germany);
    expect(find.text('Use EUR'), findsNothing);
  });

  testWidgets('says nothing when detection agrees', (tester) async {
    await pump(tester, user(currency: 'EUR'), germany);
    expect(find.text('Use EUR'), findsNothing);
  });
}
