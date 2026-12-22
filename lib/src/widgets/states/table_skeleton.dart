import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';

/// Column description for [CdtSkeletonRows].
class CdtSkeletonColumn {
  const CdtSkeletonColumn({
    required this.key,
    required this.width,
    this.isSystem = false,
  });

  final String key;

  /// Full slot width (including cell padding / section insets).
  final double width;

  /// System columns (expand, checkbox, row number) render empty.
  final bool isSystem;
}

/// Skeleton loading rows with a shared shimmer. Non-scrolling; place inside the
/// body's horizontal scroller (width = sum of column widths).
class CdtSkeletonRows extends StatefulWidget {
  const CdtSkeletonRows({
    super.key,
    required this.columns,
    required this.rowCount,
    required this.resolved,
    this.rowHeight,
    this.horizontalPadding = 14,
  });

  final List<CdtSkeletonColumn> columns;
  final int rowCount;
  final TableStyleResolved resolved;

  /// Defaults to `resolved.preset.rowHeight`.
  final double? rowHeight;
  final double horizontalPadding;

  /// Demo: `min(rows || perPage || 6, 8) || 6`.
  static int countFor({int? rows, int? perPage}) {
    final n = (rows != null && rows > 0)
        ? rows
        : (perPage != null && perPage > 0 ? perPage : 6);
    return math.min(n, 8);
  }

  /// Demo: `max(24, round(colWidth * (0.4 + ((rowIndex*7 + key.length) % 5)
  /// * 0.1)) - 24)` where `si` is the ROW index (widths vary row to row).
  static double barWidth(int si, CdtSkeletonColumn col) {
    final f = 0.4 + ((si * 7 + col.key.length) % 5) * 0.1;
    return math.max(24.0, (col.width * f).roundToDouble() - 24);
  }

  @override
  State<CdtSkeletonRows> createState() => _CdtSkeletonRowsState();
}

class _CdtSkeletonRowsState extends State<CdtSkeletonRows>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _c.stop();
      _reduce = true;
    } else {
      _reduce = false;
      if (!_c.isAnimating) _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resolved;
    final preset = r.preset;
    final h = widget.rowHeight ?? preset.rowHeight;
    Widget cellsFor(int row) => Row(children: [
          for (final col in widget.columns)
            SizedBox(
              width: col.width,
              child: col.isSystem
                  ? null
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: widget.horizontalPadding),
                        child: _bar(r, CdtSkeletonRows.barWidth(row, col)),
                      ),
                    ),
            ),
        ]);
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.rowCount; i++)
            Container(
              height: h,
              decoration: BoxDecoration(
                border: preset.showRowSeparators
                    ? Border(
                        bottom: BorderSide(
                            color: r.separatorColor,
                            width: preset.rowSeparatorWidth))
                    : null,
              ),
              child: cellsFor(i),
            ),
        ],
      ),
    );
  }

  Widget _bar(TableStyleResolved r, double w) {
    // Demo `.cdt-skel`: 11px bar, radius 5, whole element at opacity .55,
    // gradient base 25% / shine 37% / base 63% over a 4x wide image.
    Widget bar(double? t) => Opacity(
          opacity: 0.55,
          child: Container(
            width: w,
            height: 11,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: t == null ? r.skeletonBase : null,
              gradient: t == null
                  ? null
                  : LinearGradient(
                      colors: [
                        r.skeletonBase,
                        r.skeletonBase,
                        r.skeletonHighlight,
                        r.skeletonBase,
                        r.skeletonBase,
                      ],
                      stops: const [0, 0.25, 0.37, 0.63, 1],
                      tileMode: TileMode.repeated,
                      transform: _SlideGradient(t),
                    ),
            ),
          ),
        );
    // prefers-reduced-motion: animation none => flat base-colour bar.
    if (_reduce) return bar(null);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => bar(Curves.easeInOut.transform(_c.value)),
    );
  }
}

/// Demo `background-size:400%` with `background-position` 100% -> -100%: the
/// 4x wide image slides left to right and tiles (repeats) at the edges.
class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.t);
  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    final w = bounds.width;
    final offset = 3 * w * (2 * t - 1);
    return Matrix4.identity()
      ..translateByDouble(bounds.left + offset, 0, 0, 1)
      ..scaleByDouble(4, 1, 1, 1)
      ..translateByDouble(-bounds.left, 0, 0, 1);
  }
}
