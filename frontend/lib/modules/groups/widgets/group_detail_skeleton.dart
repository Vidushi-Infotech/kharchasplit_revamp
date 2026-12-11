import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

/// Loading state of a group's page, shaped like the page itself: name,
/// balance pill, the members row, action chips, then a month of expense
/// rows. Swapping to the real page then moves nothing around.
///
/// [title] is drawn as real text when the Groups list already knows it.
class GroupDetailSkeleton extends StatelessWidget {
  const GroupDetailSkeleton({super.key, this.title, this.rows = 6});

  final String? title;
  final int rows;

  static const _maxWidth = 760.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final pad = width < 600 ? 16.0 : 24.0;

    return Semantics(
      label: AppStrings.loadingGroup,
      liveRegion: true,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null && title!.isNotEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(pad, 8, pad, 0),
                  child: ExcludeSemantics(
                    child: Text(
                      title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.headlineSmall?.copyWith(
                        color: AppColors.textPrimary(isDark),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              Shimmer.fromColors(
                // Shimmer paints the blocks in these two, so they must
                // stand off the page (surface tones vanished on white).
                baseColor: AppColors.divider(isDark),
                highlightColor: AppColors.divider(
                  isDark,
                ).withValues(alpha: 0.35),
                child: _Blocks(
                  pad: pad,
                  showTitle: title == null || title!.isEmpty,
                  rows: rows,
                  color: AppColors.divider(isDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Blocks extends StatelessWidget {
  const _Blocks({
    required this.pad,
    required this.showTitle,
    required this.rows,
    required this.color,
  });

  final double pad;
  final bool showTitle;
  final int rows;
  final Color color;

  Widget _bar(double w, double h, [double r = 6]) => Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(r),
    ),
  );

  Widget _circle(double d) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad, showTitle ? 12 : 10, pad, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showTitle) ...[_bar(180, 24), const SizedBox(height: 12)],
            // "You owe €15.00 overall ›"
            _bar(220, 40, 20),
            const SizedBox(height: 14),
            // Members row: face, name, amount.
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 6,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, _) => SizedBox(
                  width: 76,
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      _circle(52),
                      const SizedBox(height: 8),
                      _bar(44, 10),
                      const SizedBox(height: 5),
                      _bar(32, 9),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Action chips.
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 4,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) =>
                    _bar(const [96.0, 84.0, 92.0, 80.0][i], 34, 17),
              ),
            ),
            const SizedBox(height: 22),
            // Month header, then expense rows.
            _bar(90, 12),
            const SizedBox(height: 14),
            for (var i = 0; i < rows; i++) ...[
              _ExpenseRow(bar: _bar, wide: i.isEven),
              const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }
}

/// Date · category icon · description and who paid · amount and label.
class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.bar, required this.wide});

  final Widget Function(double w, double h, [double r]) bar;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(children: [bar(22, 9), const SizedBox(height: 4), bar(18, 14)]),
        const SizedBox(width: 12),
        bar(42, 42, 12),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: wide ? 0.75 : 0.55,
                child: bar(double.infinity, 13),
              ),
              const SizedBox(height: 7),
              FractionallySizedBox(
                widthFactor: wide ? 0.5 : 0.65,
                child: bar(double.infinity, 10),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [bar(52, 10), const SizedBox(height: 6), bar(64, 13)],
        ),
      ],
    );
  }
}
