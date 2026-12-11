import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/modules/settlements/state/payment_link.dart';

void main() {
  test('links are normalised like the server does', () {
    expect(normalizePaymentLink('paypal.me/asha'), 'https://paypal.me/asha');
    expect(
      normalizePaymentLink('https://www.paypal.com/paypalme/Asha.K/'),
      'https://paypal.me/Asha.K',
    );
    expect(normalizePaymentLink('revolut.me/asha'), 'https://revolut.me/asha');
    expect(normalizePaymentLink('  '), '');
    expect(normalizePaymentLink('https://evil.com/paypal.me/x'), isNull);
  });

  test('PayPal opens with the amount filled in; Revolut on the person', () {
    expect(
      paymentLinkUri('https://paypal.me/asha', 45, 'EUR').toString(),
      'https://paypal.me/asha/45.00EUR',
    );
    expect(
      paymentLinkUri('https://paypal.me/asha', 1200, 'JPY').toString(),
      'https://paypal.me/asha/1200JPY',
    );
    expect(
      paymentLinkUri('https://revolut.me/asha', 45, 'EUR').toString(),
      'https://revolut.me/asha',
    );
  });
}
