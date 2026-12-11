import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/users/users_repository.dart';
import '../../auth/state/auth_provider.dart';
import '../../settlements/state/payment_link.dart';

/// Saves the signed-in user's PayPal.me / Revolut.me link and pulls the
/// fresh profile into [authProvider].
class PaymentLinkController {
  PaymentLinkController(this._ref);
  final Ref _ref;

  /// [raw] empty clears it. Throws [UsersApiException] when it isn't a
  /// PayPal.me / Revolut.me link or the save fails.
  Future<void> save(String raw) async {
    final user = _ref.read(authProvider).user;
    if (user == null) throw UsersApiException('Not signed in');
    final link = normalizePaymentLink(raw);
    if (link == null) throw UsersApiException(paymentLinkInvalid);
    await _ref
        .read(usersRepositoryProvider)
        .updatePaymentLink(user.id, link.isEmpty ? null : link);
    await _ref.read(authProvider.notifier).refreshProfile();
  }
}

const paymentLinkInvalid =
    'Enter your PayPal.me or Revolut.me link, like paypal.me/yourname';

final paymentLinkControllerProvider = Provider<PaymentLinkController>(
  PaymentLinkController.new,
);
