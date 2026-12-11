import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../state/groups_list_view.dart';

/// "Settle up" on a Groups-list row. Solid when you owe (your move),
/// outlined when you are only owed. Paying one person goes straight to the
/// payment screen with the amount filled in; otherwise the group's
/// Balances page, to pick who.
class GroupSettleButton extends StatelessWidget {
  const GroupSettleButton({
    super.key,
    required this.groupId,
    required this.action,
    required this.youOwe,
  });

  final String groupId;
  final GroupSettleAction action;
  final bool youOwe;

  void _open(BuildContext context) {
    HapticService.instance.selection();
    switch (action) {
      case SettlePayOne(:final userId, :final amount):
        context.push(
          '/settle/$userId?groupId=$groupId'
          '&amount=${amount.toStringAsFixed(2)}',
        );
      case SettleOpenBalances():
        context.push('/home/groups/$groupId/balances');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const size = Size(0, 34);
    const padding = EdgeInsets.symmetric(horizontal: 14);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
    );
    final label = Text(
      AppStrings.settleUp,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: youOwe
            ? FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.owe,
                  foregroundColor: Colors.white,
                  minimumSize: size,
                  padding: padding,
                  shape: shape,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _open(context),
                child: label,
              )
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brand,
                  side: BorderSide(color: AppColors.divider(isDark)),
                  minimumSize: size,
                  padding: padding,
                  shape: shape,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _open(context),
                child: label,
              ),
      ),
    );
  }
}
