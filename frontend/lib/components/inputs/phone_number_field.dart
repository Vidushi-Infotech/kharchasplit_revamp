import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../core/phone/phone_numbers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'country_picker_sheet.dart';

/// Phone number input: a "🇮🇳 +91" country button, then the number as
/// people write it at home ("98765 43210", "0151 23456789").
///
/// Pasting a full "+49 151…" switches the country to match and keeps only
/// the local part. Turn the result into E.164 with [PhoneNumbers.e164].
class PhoneNumberField extends StatelessWidget {
  const PhoneNumberField({
    super.key,
    required this.controller,
    required this.country,
    required this.onCountryChanged,
    required this.isDark,
    this.focusNode,
    this.hasError = false,
    this.onSubmitted,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final IsoCode country;
  final ValueChanged<IsoCode> onCountryChanged;
  final bool isDark;
  final FocusNode? focusNode;
  final bool hasError;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  final bool autofocus;

  Future<void> _pickCountry(BuildContext context) async {
    final picked = await showCountryPickerSheet(
      context,
      isDark: isDark,
      selected: country,
    );
    if (picked != null && picked != country) onCountryChanged(picked);
  }

  /// "+49 151 2345 6789" pasted or typed: take the country from it.
  void _onChanged(String text) {
    onChanged?.call(text);
    final t = text.trim();
    if (!t.startsWith('+') && !t.startsWith('00')) return;
    final p = PhoneNumbers.parse(t, country);
    if (p == null || !p.isValidLength()) return;
    controller.value = TextEditingValue(
      text: p.nsn,
      selection: TextSelection.collapsed(offset: p.nsn.length),
    );
    // Same dial code (+1 US/Canada, +44 UK/Guernsey): keep the pick.
    if (PhoneNumbers.dialCode(p.isoCode) != PhoneNumbers.dialCode(country)) {
      onCountryChanged(p.isoCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? AppColors.warning.withValues(alpha: 0.6)
        : AppColors.divider(isDark);
    final c = PhoneNumbers.countryOf(country);
    final dial = PhoneNumbers.dialCode(country);
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.cardBg(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: hasError ? 1.4 : 1),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Country: ${c.name} $dial. Change',
            child: InkWell(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(14),
              ),
              onTap: () => _pickCountry(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Text(c.flag, style: const TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dial,
                      style: AppTextStyles.body1(isDark).copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(isDark),
                        fontSize: 15,
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(width: 1, height: 24, color: AppColors.divider(isDark)),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: autofocus,
              keyboardType: TextInputType.phone,
              textInputAction: textInputAction,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 20,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              ],
              onChanged: _onChanged,
              onSubmitted: onSubmitted,
              style: AppTextStyles.body1(isDark).copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                counterText: '',
                contentPadding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                hintText: _hint(country),
                hintStyle: AppTextStyles.body1(isDark).copyWith(
                  color: AppColors.textSecondary(isDark).withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _hint(IsoCode iso) => switch (iso) {
    IsoCode.IN => '98765 43210',
    IsoCode.US || IsoCode.CA => '(201) 555-0123',
    IsoCode.GB => '07400 123456',
    IsoCode.DE => '0151 23456789',
    _ => 'Phone number',
  };
}
