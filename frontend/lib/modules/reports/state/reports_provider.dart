import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../data/reports/reports_repository.dart';
import '../../../models/category_model.dart';
import '../../auth/state/auth_provider.dart';

export '../../../data/reports/report_models.dart';

enum ReportsPeriod {
  month('month', 'This month', 'last month'),
  quarter('quarter', '3 months', 'the 3 months before'),
  year('year', '12 months', 'the 12 months before');

  const ReportsPeriod(this.wire, this.label, this.previous);

  final String wire;
  final String label;

  /// "vs `previous`" under the total.
  final String previous;
}

/// The Month / 3 months / 12 months switch; [reportsProvider] follows it.
final reportsPeriodProvider = StateProvider<ReportsPeriod>(
  (ref) => ReportsPeriod.month,
);

/// The selected period's report, re-fetched when the period or the
/// signed-in user changes.
final reportsProvider = FutureProvider<UserReport?>((ref) async {
  final user = ref.watch(authProvider).user;
  if (user == null) return null;
  final period = ref.watch(reportsPeriodProvider);
  return ref
      .read(reportsRepositoryProvider)
      .getForUser(user.id, period: period.wire);
});

/// The expense category for a report's category id (unknown → Other).
CategoryModel reportCategory(String id) =>
    CategoryModel.all.firstWhereOrNull((c) => c.id == id.toLowerCase()) ??
    CategoryModel.other;

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// A few plain sentences about the period, most telling first: the change
/// against the period before, the biggest category, the day you spend
/// most on, who you share with most, and what you covered for others.
/// [money] formats an amount in the report's currency.
List<String> reportInsights(
  UserReport r,
  ReportsPeriod period,
  String Function(double) money,
) {
  final out = <String>[];
  final s = r.summary;
  if (r.isEmpty) return out;

  final change = s.changePercent;
  if (change != null && change.abs() >= 1) {
    final dir = change > 0 ? 'more' : 'less';
    out.add(
      'You spent ${change.abs().round()}% $dir than ${period.previous} '
      '(${money(s.prevSpent)}).',
    );
  } else if (change == null && s.spent > 0) {
    out.add('No spending in ${period.previous} to compare with.');
  }

  final top = r.categories.firstOrNull;
  if (top != null && r.categories.length > 1) {
    out.add(
      '${reportCategory(top.id).name} is ${top.percent.round()}% of your '
      'spending (${money(top.amount)}).',
    );
  }

  // One category: its change is the total's change, already said.
  final rising = r.categories.length < 2
      ? null
      : r.categories
            .where((c) => (c.changePercent ?? 0) >= 25 && c.prevAmount > 0)
            .sortedBy<num>((c) => -(c.changePercent ?? 0))
            .firstOrNull;
  if (rising != null) {
    out.add(
      '${reportCategory(rising.id).name} is up '
      '${rising.changePercent!.round()}% on ${period.previous}.',
    );
  }

  final maxDay = r.weekdays.max;
  final total = r.weekdays.sum;
  // Only when spending is spread over a few days of the week.
  final activeDays = r.weekdays.where((v) => v > 0).length;
  if (maxDay > 0 && activeDays >= 3 && maxDay / total >= 0.25) {
    final day = weekdayNames[r.weekdays.indexOf(maxDay)];
    out.add(
      'You spend the most on ${day}s (${(maxDay / total * 100).round()}%).',
    );
  }

  final buddy = r.topPeople.firstOrNull;
  if (buddy != null && buddy.count >= 2) {
    out.add('You shared ${buddy.count} expenses with ${buddy.name}.');
  }

  final covered = s.paid - s.spent;
  if (covered >= 1) {
    out.add('You paid ${money(covered)} more than your share, for others.');
  }
  return out;
}
