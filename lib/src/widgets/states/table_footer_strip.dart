import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';

/// Styling helpers for the totals / footer strip (demo `.cdt-totalsrow`).
class CdtFooterStyle {
  CdtFooterStyle._();

  /// Strip background (opaque surfaceContainerHighest, all presets).
  static Color background(TableStyleResolved r) => r.surfaceHighOpaque;

  /// Row height: exactly the preset row height (minHeight so big text can grow).
  static double minHeight(TableStyleResolved r) => r.preset.rowHeight;

  /// Default text style: weight 500, tabular figures, cell font size. A caller
  /// supplied `totalTextStyle` always wins.
  static TextStyle textStyle(
    BuildContext context, {
    TextStyle? callerStyle,
    double? cellFontSize,
  }) {
    if (callerStyle != null) return callerStyle;
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    return base.copyWith(
      fontSize: cellFontSize ?? base.fontSize,
      fontWeight: FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// 1px top border of the strip.
  static Border topBorder(TableStyleResolved r) =>
      Border(top: BorderSide(color: r.separatorColor, width: 1));

  /// Sum formatting: always 2 decimals (same as before the refined chrome).
  static String formatSum(double sum) => sum.toStringAsFixed(2);
}

/// Container for one footer strip section: background, top border, min height,
/// vertically centered content.
class CdtFooterStrip extends StatelessWidget {
  const CdtFooterStrip({
    super.key,
    required this.resolved,
    required this.child,
    this.width,
    this.border,
  });

  final TableStyleResolved resolved;
  final Widget child;
  final double? width;

  /// Extra border merged on top of the top border (e.g. right edge separator).
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final top = CdtFooterStyle.topBorder(resolved);
    return Container(
      width: width,
      constraints:
          BoxConstraints(minHeight: CdtFooterStyle.minHeight(resolved)),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: CdtFooterStyle.background(resolved),
        border: border == null
            ? top
            : Border(
                top: top.top,
                right: border!.right,
                left: border!.left,
                bottom: border!.bottom),
      ),
      child: child,
    );
  }
}
