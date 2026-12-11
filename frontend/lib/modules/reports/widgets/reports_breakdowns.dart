import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../components/avatar/avatar_widget.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/name_format.dart';
import '../state/reports_provider.dart';
import 'report_card.dart';

/// Your share per group, largest first, as bars against the largest; a
/// tap opens the group.
class ReportsGroups extends StatelessWidget {
  const ReportsGroups({super.key, required this.report, required this.money});

  final UserReport report;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final groups = report.groups;
    final top = groups.isEmpty ? 1.0 : groups.first.spent;

    return ReportCard(
      title: 'By group',
      icon: Icons.groups_rounded,
      subtitle: 'Your share in each group',
      child: Column(
        children: [
          for (final g in groups)
            Semantics(
              button: true,
              label: '${g.name}, ${money(g.spent)}, ${g.count} expenses',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticService.instance.selection();
                  context.push('/home/groups/${g.id}');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            g.isDirect
                                ? Icons.person_rounded
                                : Icons.group_rounded,
                            size: 18,
                            color: AppColors.textSecondary(isDark),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              g.isDirect ? 'Non-group expenses' : g.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium?.copyWith(
                                color: AppColors.textPrimary(isDark),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            money(g.spent),
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.textPrimary(isDark),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.textSecondary(isDark),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: top <= 0 ? 0 : (g.spent / top).clamp(0, 1),
                          minHeight: 6,
                          color: AppColors.brand,
                          backgroundColor: AppColors.divider(isDark),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${g.count} ${g.count == 1 ? 'expense' : 'expenses'}'
                        ' · you paid ${money(g.paid)}',
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The people you shared the most expenses with, as a scrollable row of
/// faces with the count.
class ReportsPeople extends StatelessWidget {
  const ReportsPeople({super.key, required this.report, required this.money});

  final UserReport report;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    return ReportCard(
      title: 'Shared most with',
      icon: Icons.people_alt_rounded,
      subtitle: 'Expenses you split with each person',
      child: SizedBox(
        height: 112,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: report.topPeople.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final p = report.topPeople[i];
            final name = NameFormat.short(p.name);
            return Semantics(
              label: '$name, ${p.count} shared expenses',
              excludeSemantics: true,
              child: Container(
                width: 92,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.inputFill(isDark),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    AvatarWidget(name: p.name, radius: 20),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textPrimary(isDark),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${p.count} shared',
                      style: text.labelSmall?.copyWith(
                        color: AppColors.brand,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
