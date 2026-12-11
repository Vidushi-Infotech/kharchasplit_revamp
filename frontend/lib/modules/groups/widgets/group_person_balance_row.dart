import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/list/balance_tone.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/name_format.dart';
import '../../../data/groups/groups_repository.dart';
import '../state/groups_list_view.dart';

/// One open balance on a Groups-list card: "Shoaib T. · you owe · €60.00
/// [Pay]" or "Anna S. · owes you · €75.00 [Remind]". Pay opens the payment
/// screen for that person with the amount filled in; Remind sends them the
/// reminder (at most one per 6 hours, the server says when it's too soon).
class GroupPersonBalanceRow extends ConsumerStatefulWidget {
  const GroupPersonBalanceRow({
    super.key,
    required this.groupId,
    required this.person,
    this.inSheet = false,
  });

  final String groupId;
  final GroupPersonBalance person;

  /// In the "Pay who?" sheet: Pay closes it before opening the payment.
  final bool inSheet;

  @override
  ConsumerState<GroupPersonBalanceRow> createState() =>
      _GroupPersonBalanceRowState();
}

class _GroupPersonBalanceRowState extends ConsumerState<GroupPersonBalanceRow> {
  bool _sending = false;

  bool get _youOwe => widget.person.net < 0;

  void _pay() {
    HapticService.instance.selection();
    final router = GoRouter.of(context);
    if (widget.inSheet) Navigator.of(context).pop();
    router.push(
      '/settle/${widget.person.userId}?groupId=${widget.groupId}'
      '&amount=${widget.person.net.abs().toStringAsFixed(2)}',
    );
  }

  Future<void> _remind() async {
    HapticService.instance.selection();
    final messenger = ScaffoldMessenger.of(context);
    final name = NameFormat.short(widget.person.name);
    setState(() => _sending = true);
    String message;
    try {
      await ref
          .read(groupsRepositoryProvider)
          .sendReminder(groupId: widget.groupId, userId: widget.person.userId);
      message = AppStrings.reminderSent(name);
    } on GroupsApiException catch (e) {
      message = e.message;
    } catch (_) {
      message = AppStrings.reminderFailed;
    }
    if (!mounted) return;
    setState(() => _sending = false);
    messenger.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final tone = _youOwe ? BalanceTone.owe : BalanceTone.owed;
    final color = tone.color(isDark);
    final name = NameFormat.short(widget.person.name);
    final amount = CurrencyFormatter.format(
      widget.person.net.abs(),
      currency: widget.person.currency,
    );
    final relation = _youOwe ? AppStrings.youOweLower : AppStrings.owesYouLower;

    return Semantics(
      label: _youOwe
          ? AppStrings.youOweName(name, amount)
          : AppStrings.nameOwesYou(name, amount),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textPrimary(isDark),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      relation,
                      style: text.bodySmall?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Shrinks rather than overflows on narrow phones / big sums.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 104),
              child: ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    amount,
                    maxLines: 1,
                    style: text.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 76,
              height: 32,
              child: _youOwe
                  ? FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.owe,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _pay,
                      child: const Text(
                        AppStrings.pay,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brand,
                        side: BorderSide(color: AppColors.divider(isDark)),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _sending ? null : _remind,
                      child: _sending
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              AppStrings.remind,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pay or remind one person from outside a [GroupPersonBalanceRow] (the
/// group card's tile when only one person is on that side).
abstract final class GroupPersonActions {
  static Future<void> run(
    BuildContext context,
    String groupId,
    GroupPersonBalance person,
  ) async {
    HapticService.instance.selection();
    if (person.net < 0) {
      context.push(
        '/settle/${person.userId}?groupId=$groupId'
        '&amount=${person.net.abs().toStringAsFixed(2)}',
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final repo = ProviderScope.containerOf(
      context,
    ).read(groupsRepositoryProvider);
    final name = NameFormat.short(person.name);
    String message;
    try {
      await repo.sendReminder(groupId: groupId, userId: person.userId);
      message = AppStrings.reminderSent(name);
    } on GroupsApiException catch (e) {
      message = e.message;
    } catch (_) {
      message = AppStrings.reminderFailed;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
