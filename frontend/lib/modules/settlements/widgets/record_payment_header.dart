import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../components/avatar/avatar_widget.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/decimal_comma_formatter.dart';
import '../../../core/utils/name_format.dart';
import '../../../models/user_model.dart';

/// Top of the Settle up screen: who pays whom (both avatars, named), the
/// amount in its own card, and what you owe them in the group with a
/// one-tap "Pay full amount". [amountController] is owned by the screen.
class RecordPaymentHeader extends StatelessWidget {
  const RecordPaymentHeader({
    super.key,
    required this.isDark,
    required this.me,
    required this.recipient,
    required this.currency,
    required this.amountController,
    this.owed,
    this.groupName,
    this.onPayFull,
  });

  final bool isDark;
  final UserModel? me;
  final UserModel? recipient;

  /// Group currency (ISO code or symbol); '₹' until a group is picked.
  final String currency;
  final TextEditingController amountController;

  /// What you owe the recipient in the chosen group (> 0), if known.
  final double? owed;
  final String? groupName;

  /// Fills the amount with [owed].
  final VoidCallback? onPayFull;

  @override
  Widget build(BuildContext context) {
    final name = NameFormat.short(recipient?.name ?? '');
    final symbol = CurrencyFormatter.symbolFor(currency);
    final big = AppTextStyles.body1(isDark).copyWith(
      fontSize: 40,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary(isDark),
      letterSpacing: -0.6,
    );
    final caption = AppTextStyles.caption(
      isDark,
    ).copyWith(color: AppColors.textSecondary(isDark));
    final owes = owed != null && owed! > 0.004;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Party(
                isDark: isDark,
                label: AppStrings.youLabel,
                name: me?.name ?? '',
                imageUrl: me?.avatarUrl,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                children: [
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 26,
                    color: AppColors.tealDark,
                  ),
                  const SizedBox(height: 2),
                  Text(AppStrings.paysLabel, style: caption),
                ],
              ),
            ),
            Expanded(
              child: _Party(
                isDark: isDark,
                label: name.isEmpty ? '…' : name,
                name: recipient?.name ?? '',
                imageUrl: recipient?.avatarUrl,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.divider(isDark)),
          ),
          child: Column(
            children: [
              Text(
                AppStrings.amountLabel.toUpperCase(),
                style: caption.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Semantics(
                label: AppStrings.paymentAmountLabel,
                textField: true,
                child: TextFormField(
                  controller: amountController,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    const DecimalCommaFormatter(),
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  style: big,
                  decoration: InputDecoration(
                    prefixText: '$symbol ',
                    prefixStyle: big.copyWith(
                      color: AppColors.textSecondary(isDark),
                    ),
                    hintText: '0.00',
                    hintStyle: big.copyWith(
                      color: AppColors.textSecondary(isDark),
                    ),
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) {
                      return AppStrings.amountMustBePositive;
                    }
                    return null;
                  },
                ),
              ),
              if (owes) ...[
                const SizedBox(height: 6),
                Text(
                  AppStrings.youOweNameInGroup(
                    name,
                    CurrencyFormatter.format(owed!, currency: currency),
                    groupName ?? '',
                  ),
                  textAlign: TextAlign.center,
                  style: caption,
                ),
                _PayFull(
                  amountController: amountController,
                  owed: owed!,
                  onPayFull: onPayFull,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Party extends StatelessWidget {
  const _Party({
    required this.isDark,
    required this.label,
    required this.name,
    required this.imageUrl,
  });

  final bool isDark;
  final String label;
  final String name;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AvatarWidget(name: name, imageUrl: imageUrl, radius: 30),
        const SizedBox(height: 8),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.body1(
            isDark,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// "Pay full amount", hidden once the field already holds it.
class _PayFull extends StatelessWidget {
  const _PayFull({
    required this.amountController,
    required this.owed,
    required this.onPayFull,
  });

  final TextEditingController amountController;
  final double owed;
  final VoidCallback? onPayFull;

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(amountController.text.trim());
    if (onPayFull == null ||
        (amount != null && (amount - owed).abs() < 0.005)) {
      return const SizedBox(height: 4);
    }
    return TextButton(
      onPressed: onPayFull,
      style: TextButton.styleFrom(foregroundColor: AppColors.tealDark),
      child: const Text(AppStrings.payFullAmount),
    );
  }
}
