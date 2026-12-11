import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../state/group_currency_change.dart';

/// What to do with a group's existing amounts when its currency changes.
enum CurrencyChangeChoice { convert, keep }

/// "Change currency to EUR?" — convert every expense and payment at
/// today's rate, or keep the current currency. Null when dismissed.
Future<CurrencyChangeChoice?> showConvertCurrencyDialog(
  BuildContext context, {
  required String from,
  required String to,
}) {
  return showDialog<CurrencyChangeChoice>(
    context: context,
    useRootNavigator: true,
    builder: (_) => _ConvertCurrencyDialog(from: from, to: to),
  );
}

class _ConvertCurrencyDialog extends ConsumerWidget {
  const _ConvertCurrencyDialog({required this.from, required this.to});

  final String from;
  final String to;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref.watch(currencyChangeRateProvider((from: from, to: to)));
    final line = rate.value;
    final noRate = rate.hasValue && line == null;
    return AlertDialog(
      title: Text(AppStrings.convertGroupTitle(to)),
      content: rate.isLoading
          ? const SizedBox(
              height: 48,
              child: Center(child: CircularProgressIndicator()),
            )
          : Text(
              noRate
                  ? AppStrings.convertGroupNoRate
                  : AppStrings.convertGroupBody(from, to, line!),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(CurrencyChangeChoice.keep),
          child: Text(AppStrings.keepGroupCurrency(from)),
        ),
        if (!noRate)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
            ),
            onPressed: rate.isLoading
                ? null
                : () => Navigator.of(context).pop(CurrencyChangeChoice.convert),
            child: Text(AppStrings.convertGroupConfirm(to)),
          ),
      ],
    );
  }
}
