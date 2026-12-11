import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/components.dart';
import '../../../components/web/web_page_header.dart';
import '../../../core/responsive/breakpoints.dart';
import '../../../core/responsive/content_width.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../state/reports_provider.dart';
import '../widgets/reports_balances.dart';
import '../widgets/reports_breakdowns.dart';
import '../widgets/reports_categories.dart';
import '../widgets/reports_details.dart';
import '../widgets/reports_hero.dart';
import '../widgets/reports_period_switch.dart';
import '../widgets/reports_skeleton.dart';
import '../widgets/reports_trend_chart.dart';

/// Reports: what you spent (your share) in the chosen period, compared
/// with the period before, with insights and breakdowns by time, category,
/// group, weekday and people, your biggest expenses, and payments and
/// balances. One column on phones, two from 600 wide.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isWeb = context.widthTier.isWebTier;
    final reportAsync = ref.watch(reportsProvider);
    final period = ref.watch(reportsPeriodProvider);
    final pad = width < 600 ? 16.0 : (width < 1100 ? 24.0 : 32.0);

    Future<void> refresh() async {
      ref.invalidate(reportsProvider);
      await ref.read(reportsProvider.future);
    }

    // Keep the last report on screen while a new period loads.
    final report = reportAsync.value;
    final Widget content;
    if (report == null && reportAsync.hasError) {
      content = ErrorStateWidget(
        title: 'Failed to load reports',
        message: 'Unable to fetch report data. Please try again.',
        onRetry: () => ref.invalidate(reportsProvider),
      );
    } else {
      content = RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(pad, 12, pad, 40),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: width >= 1100
                      ? ContentWidth.wide.atWide
                      : double.infinity,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isWeb) ...[
                      const SizedBox(height: 20),
                      const WebPageHeader(
                        title: 'Reports',
                        subtitle: 'Where your money went, and who it went to.',
                      ),
                      const SizedBox(height: 16),
                    ],
                    const ReportsPeriodSwitch(),
                    const SizedBox(height: 14),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: report == null || reportAsync.isLoading
                          ? const ReportsSkeleton(key: ValueKey('skeleton'))
                          : _ReportBody(
                              key: ValueKey(period),
                              report: report,
                              period: period,
                              twoColumns: width >= 600,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background(isDark),
      // The web shell supplies navigation and the page header.
      appBar: isWeb
          ? null
          : AppBar(
              // Pushed from Account inside the content shell's own
              // navigator, where the implied back button never shows.
              leading: context.canPop()
                  ? GlassBackButton(onPressed: () => context.pop())
                  : null,
              title: const Text('Reports'),
              elevation: 0,
              backgroundColor: AppColors.background(isDark),
            ),
      body: content,
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({
    super.key,
    required this.report,
    required this.period,
    required this.twoColumns,
  });

  final UserReport report;
  final ReportsPeriod period;
  final bool twoColumns;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String money(double v) =>
        CurrencyFormatter.format(v, currency: report.currency);
    String compact(double v) =>
        CurrencyFormatter.compact(v, currency: report.currency);
    final insights = reportInsights(report, period, money);
    const gap = SizedBox(height: 14);

    final hero = ReportsHero(report: report, period: period, money: money);
    final balances = ReportsBalances(report: report, money: money);
    if (report.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          hero,
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: EmptyStateWidget(
              icon: '📊',
              iconSize: 56,
              title: 'Nothing to report yet',
              subtitle:
                  'Add expenses in your groups and this period\'s '
                  'analytics show up here.',
            ),
          ),
          balances,
        ],
      );
    }

    final trend = ReportsTrendChart(
      report: report,
      money: money,
      compact: compact,
    );
    final categories = ReportsCategories(report: report, money: money);
    final groups = report.groups.isEmpty
        ? null
        : ReportsGroups(report: report, money: money);
    final people = report.topPeople.isEmpty
        ? null
        : ReportsPeople(report: report, money: money);
    final top = report.topExpenses.isEmpty
        ? null
        : ReportsTopExpenses(report: report, money: money);
    final weekdays = ReportsWeekdays(report: report, money: money);
    final note = report.approx
        ? Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Amounts from groups in other currencies are converted to '
              '${report.currency} at today\'s rate.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
            ),
          )
        : null;

    if (!twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          hero,
          if (insights.isNotEmpty) ...[gap, ReportsInsights(lines: insights)],
          gap,
          trend,
          gap,
          categories,
          if (groups != null) ...[gap, groups],
          if (top != null) ...[gap, top],
          gap,
          weekdays,
          if (people != null) ...[gap, people],
          gap,
          balances,
          ?note,
        ],
      );
    }

    // Two columns: left reads as "how much and when", right as "on what
    // and with whom".
    Widget col(List<Widget?> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, w) in items.nonNulls.indexed) ...[if (i > 0) gap, w],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: col([
                hero,
                if (insights.isNotEmpty) ReportsInsights(lines: insights),
                trend,
                weekdays,
                balances,
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(child: col([categories, groups, top, people])),
          ],
        ),
        ?note,
      ],
    );
  }
}
