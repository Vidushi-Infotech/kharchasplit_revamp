import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/currency/currency_detector.dart';
import '../../../core/phone/countries.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_catalog.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/state/auth_provider.dart';
import '../state/currency_setup_provider.dart';

/// "You're in Germany. Use € Euro?" — shown once, at the top of Groups,
/// to a user whose currency was never set when the phone points to a
/// different one. Either answer saves it, so it doesn't come back. Renders
/// nothing otherwise, so callers can place it unconditionally.
class CurrencyPromptStrip extends ConsumerStatefulWidget {
  const CurrencyPromptStrip({super.key, this.bottomSpacing = 8});

  final double bottomSpacing;

  @override
  ConsumerState<CurrencyPromptStrip> createState() =>
      _CurrencyPromptStripState();
}

class _CurrencyPromptStripState extends ConsumerState<CurrencyPromptStrip> {
  bool _saving = false;

  Future<void> _answer(Future<bool> Function() save) async {
    HapticService.instance.selection();
    setState(() => _saving = true);
    final ok = await save();
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.currencySaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = ref.watch(currencyPromptProvider);
    final current = ref.watch(
      authProvider.select((a) => a.user?.preferredCurrency),
    );
    if (suggestion == null || current == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final info = CurrencyCatalog.byCode(suggestion.currency)!;
    final setup = ref.read(currencySetupProvider);
    final countryName = _countryName(suggestion);

    return Padding(
      padding: EdgeInsets.only(bottom: widget.bottomSpacing),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
        decoration: BoxDecoration(
          color: AppColors.brand.withValues(alpha: isDark ? 0.18 : 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.brand.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.currency_exchange_rounded,
                  size: 18,
                  color: AppColors.brand,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.currencyPrompt(
                      countryName,
                      '${info.symbol} ${info.name}',
                    ),
                    style: AppTextStyles.body2(isDark).copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving ? null : () => _answer(setup.keep),
                  child: Text(
                    AppStrings.currencyKeep(CurrencyCatalog.symbolFor(current)),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _saving
                      ? null
                      : () => _answer(() => setup.accept(suggestion)),
                  child: Text(AppStrings.currencyUse(info.code)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String? _countryName(CurrencySuggestion s) {
    if (s.country == null) return null;
    for (final c in countries) {
      if (c.iso == s.country) return c.name;
    }
    return null;
  }
}
