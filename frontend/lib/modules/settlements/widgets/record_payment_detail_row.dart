import 'package:flutter/material.dart';

import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// One row of the Settle up details card: icon, label on the left, the
/// current value and a chevron on the right; the whole row is the button.
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.isDark,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.muted = false,
    this.missing = false,
    this.last = false,
  });

  final bool isDark;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  /// Grey value: nothing chosen yet, and that's fine (optional).
  final bool muted;

  /// Orange value: has to be chosen before saving.
  final bool missing;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final valueColor = missing
        ? AppColors.owe
        : muted
        ? AppColors.textSecondary(isDark)
        : AppColors.textPrimary(isDark);
    return Semantics(
      button: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          HapticService.instance.selection();
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: AppColors.divider(isDark))),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.tealDark),
              const SizedBox(width: 14),
              Text(label, style: AppTextStyles.body1(isDark)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body1(isDark).copyWith(
                    color: valueColor,
                    fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary(isDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
