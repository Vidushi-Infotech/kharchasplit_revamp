import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/state/connectivity_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../state/payment_info_provider.dart';
import '../state/payment_link.dart';
import '../state/upi_pay.dart';

/// Pay-by-link block on the Record payment screen, for groups not in
/// rupees (where UPI doesn't work): "Pay €45 with PayPal" opens the
/// payee's PayPal.me / Revolut.me page; back in the app the payer says
/// whether it went through, and only a "yes" records the payment.
/// Without a link, a line saying to pay their usual way. Nothing offline,
/// for rupees, or when the lookup fails — manual "Record payment" below
/// always works.
class SettleLinkSection extends ConsumerWidget {
  const SettleLinkSection({
    super.key,
    required this.recipientUserId,
    required this.recipientName,
    required this.currency,
    required this.amountController,
    required this.onConfirmedPaid,
  });

  final String recipientUserId;
  final String recipientName;

  /// Group currency (ISO code or symbol).
  final String currency;
  final TextEditingController amountController;
  final Future<void> Function() onConfirmedPaid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isUpiCurrency(currency) || ref.watch(isOfflineProvider)) {
      return const SizedBox.shrink();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final info = ref.watch(paymentInfoProvider(recipientUserId)).value;
    if (info == null) return const SizedBox.shrink();
    final name = info.name.isNotEmpty ? info.name : recipientName;
    final link = info.paymentLink;
    final kind = link == null ? null : paymentLinkKind(link);

    if (link == null || kind == null) {
      if (info.hasPaymentLink) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          AppStrings.noPaymentLink(name),
          style: AppTextStyles.caption(
            isDark,
          ).copyWith(color: AppColors.textSecondary(isDark)),
        ),
      );
    }

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: amountController,
      builder: (context, value, _) {
        final amount = double.tryParse(value.text.trim()) ?? 0;
        if (amount <= 0) return const SizedBox.shrink();
        final label = CurrencyFormatter.format(amount, currency: currency);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(AppStrings.payWithLink(label, paymentLinkName(kind))),
              onPressed: () => _pay(context, link, amount, label, name),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pay(
    BuildContext context,
    String link,
    double amount,
    String label,
    String name,
  ) async {
    final opened = await launchUrl(
      paymentLinkUri(link, amount, currency),
      mode: LaunchMode.externalApplication,
    );
    if (!opened || !context.mounted) return;
    final paid = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.didLinkPaymentGoThrough(label, name)),
        content: const Text(AppStrings.linkCheckYourApp),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.linkNotPaid),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.linkPaid),
          ),
        ],
      ),
    );
    if (paid == true) await onConfirmedPaid();
  }
}
