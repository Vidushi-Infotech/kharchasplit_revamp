import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';

/// "Settled up · 3 groups ⌄" — opens and closes the settled groups under
/// the live ones on the Groups tab.
class SettledGroupsHeader extends StatelessWidget {
  const SettledGroupsHeader({
    super.key,
    required this.count,
    required this.open,
    required this.onToggle,
  });

  final int count;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = AppColors.textSecondary(isDark);
    return Semantics(
      button: true,
      expanded: open,
      label: AppStrings.settledGroupsCount(count),
      excludeSemantics: true,
      child: Material(
        color: AppColors.inputFill(isDark),
        child: InkWell(
          onTap: () {
            HapticService.instance.selection();
            onToggle();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 18,
                  color: color,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppStrings.settledGroupsCount(count),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.expand_more_rounded, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
