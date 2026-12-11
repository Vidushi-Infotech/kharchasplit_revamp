import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/web/adaptive_sheet.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../state/group_open_balances.dart';
import 'group_person_balance_row.dart';

/// "Pay one by one": in a simplified group, pay each person what you owe
/// them from the expenses (as before simplify), each with their own Pay.
/// Totals stay right either way; the plan updates after each payment.
Future<void> showPayOneByOneSheet(BuildContext context, String groupId) {
  HapticService.instance.selection();
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showAdaptiveSheet<void>(
    context: context,
    size: AdaptiveSheetSize.medium,
    useRootNavigator: true,
    backgroundColor: AppColors.background(isDark),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _Sheet(groupId: groupId),
  );
}

class _Sheet extends ConsumerWidget {
  const _Sheet({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final people = ref.watch(groupOneByOneProvider(groupId));
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider(isDark),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                AppStrings.payOneByOne,
                style: AppTextStyles.headline3(isDark),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                AppStrings.payOneByOneHint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary(isDark),
                ),
              ),
            ),
            if (people == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (people.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Text(
                  AppStrings.nothingOneByOne,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  itemCount: people.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: AppColors.divider(isDark)),
                  itemBuilder: (_, i) => GroupPersonBalanceRow(
                    groupId: groupId,
                    person: people[i],
                    inSheet: true,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
