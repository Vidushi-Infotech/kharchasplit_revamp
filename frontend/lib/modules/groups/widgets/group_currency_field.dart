import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/phone/countries.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_catalog.dart';
import '../../profile/state/currency_setup_provider.dart';
import '../../profile/widgets/default_currency_picker.dart';

/// The group's currency: a row that opens the currency picker, and — on a
/// trip, before the user picked one — "In France? Use € EUR".
class GroupCurrencyField extends ConsumerWidget {
  const GroupCurrencyField({
    super.key,
    required this.currency,
    required this.onChanged,
    required this.isDark,
    this.showTripHint = false,
  });

  /// ISO code shown.
  final String currency;
  final ValueChanged<String> onChanged;
  final bool isDark;

  /// Offer the local currency when the phone is abroad (new groups).
  final bool showTripHint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = CurrencyCatalog.byCode(currency);
    final label = info == null ? currency : '${info.symbol}  ${info.name}';
    final trip = showTripHint ? ref.watch(tripCurrencyProvider) : null;
    final tripInfo = trip == null || trip.currency == currency
        ? null
        : CurrencyCatalog.byCode(trip.currency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: 'Group currency: $label. Change',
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
                current: currency,
                onSelected: onChanged,
                subtitle: AppStrings.groupCurrencyPickerHint,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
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
                    Text(
                      currency,
                      style: AppTextStyles.caption(isDark).copyWith(
                        color: AppColors.textSecondary(isDark),
                        fontWeight: FontWeight.w700,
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
        if (tripInfo != null) ...[
          const SizedBox(height: 8),
          ActionChip(
            avatar: const Icon(Icons.flight_takeoff_rounded, size: 16),
            label: Text(
              AppStrings.tripCurrencyHint(
                _countryName(trip!.country),
                '${tripInfo.symbol} ${tripInfo.code}',
              ),
            ),
            onPressed: () => onChanged(tripInfo.code),
          ),
        ],
      ],
    );
  }

  static String? _countryName(String? iso) {
    if (iso == null) return null;
    for (final c in countries) {
      if (c.iso == iso) return c.name;
    }
    return null;
  }
}
