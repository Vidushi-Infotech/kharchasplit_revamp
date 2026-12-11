import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_catalog.dart';
import '../state/currency_setup_provider.dart';
import 'default_currency_picker.dart';

/// The currency row of profile set-up: the detected currency, tap to pick
/// another. [picked] null = the detected one.
class SetupCurrencyField extends ConsumerWidget {
  const SetupCurrencyField({
    super.key,
    required this.picked,
    required this.onPicked,
    required this.isDark,
  });

  final String? picked;
  final ValueChanged<String> onPicked;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detected = ref.watch(currencySuggestionProvider).value?.currency;
    final code = picked ?? detected ?? 'INR';
    final info = CurrencyCatalog.byCode(code);
    final label = info == null ? code : '${info.symbol}  ${info.name} ($code)';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: 'Currency: $label. Change',
          child: Material(
            color: AppColors.cardBg(isDark),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: AppColors.divider(isDark)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => DefaultCurrencyPicker.show(
                context,
                current: code,
                onSelected: onPicked,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.currency_exchange_rounded,
                      size: 20,
                      color: AppColors.textSecondary(isDark),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: AppTextStyles.body1(
                          isDark,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.homeCurrencyHint,
          style: AppTextStyles.caption(
            isDark,
          ).copyWith(color: AppColors.textSecondary(isDark)),
        ),
      ],
    );
  }
}
