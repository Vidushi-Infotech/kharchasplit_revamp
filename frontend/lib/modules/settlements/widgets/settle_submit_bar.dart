import 'package:flutter/material.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// The Settle up screen's main button, pinned to the bottom where the thumb
/// is, with a line under it saying what it does ("records it, sends no
/// money, notifies them"). Lifts above the keyboard.
class SettleSubmitBar extends StatelessWidget {
  const SettleSubmitBar({
    super.key,
    required this.isDark,
    required this.label,
    required this.caption,
    required this.onPressed,
    required this.loading,
  });

  final bool isDark;
  final String label;
  final String caption;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final pad = width < 600 ? 16.0 : (width < 1100 ? 24.0 : 32.0);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background(isDark),
        border: Border(top: BorderSide(color: AppColors.divider(isDark))),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, 12, pad, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    button: true,
                    label: label,
                    child: PrimaryButton(
                      label: label,
                      onPressed: onPressed,
                      isLoading: loading,
                      height: 54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption(
                      isDark,
                    ).copyWith(color: AppColors.textSecondary(isDark)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
