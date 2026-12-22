import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';

/// One action in [CdtBulkBar].
class CdtBulkBarAction {
  const CdtBulkBarAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// Explicit foreground colour (wins over the default).
  final Color? color;
  final bool danger;
}

/// Bulk-actions bar: selection-tinted, "N row(s) selected", outlined action
/// buttons and a right-aligned "Clear selection" link.
class CdtBulkBar extends StatelessWidget {
  const CdtBulkBar({
    super.key,
    required this.selectedCount,
    required this.actions,
    required this.onClear,
    required this.resolved,
    this.clearLabel = 'Clear selection',
    this.singularLabel = 'row selected',
    this.pluralLabel = 'rows selected',
  });

  final int selectedCount;
  final List<CdtBulkBarAction> actions;
  final VoidCallback onClear;
  final TableStyleResolved resolved;
  final String clearLabel;
  final String singularLabel;
  final String pluralLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final btnText = _buttonText(context);
    final count = Text(
      '$selectedCount ${selectedCount == 1 ? singularLabel : pluralLabel}',
      style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
          color: cs.onSurface),
    );
    // Demo `.cdt-linkbtn`: no padding, flush with the bar's 16px inset.
    final clear = TextButton(
      onPressed: onClear,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: cs.primary,
        textStyle: btnText,
        splashFactory: NoSplash.splashFactory,
      ).copyWith(overlayColor: _noHoverOverlay),
      child: Text(clearLabel, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: resolved.selectionBackgroundColor == null
            ? cs.primaryContainer
            : Color.alphaBlend(
                resolved.selectionBackgroundColor!, resolved.surfaceColor),
        border:
            Border(bottom: BorderSide(color: cs.outlineVariant, width: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: LayoutBuilder(
          builder: (context, box) {
            final maxW = box.hasBoundedWidth ? box.maxWidth : double.infinity;
            // Demo: buttons never wrap (nowrap flex); the count and the clear
            // link wrap instead. Buttons scroll sideways only when even that
            // is not enough, so every action stays reachable.
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxW * 0.35),
                        child: count,
                      ),
                      // margin-right 4 + gap 8
                      const SizedBox(width: 12),
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < actions.length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                _button(context, cs, actions[i]),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxW * 0.4),
                  child: clear,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Demo has no `:hover` rule on bulk-bar buttons: no hover / press tint.
  static final WidgetStateProperty<Color?> _noHoverOverlay =
      WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.focused) ? null : Colors.transparent);

  /// 12.5px weight-400 button label that keeps the app's theme font family.
  static TextStyle _buttonText(BuildContext context) =>
      (Theme.of(context).textTheme.labelLarge ?? const TextStyle()).copyWith(
          fontSize: 12.5, fontWeight: FontWeight.w400, letterSpacing: 0);

  Widget _button(BuildContext context, ColorScheme cs, CdtBulkBarAction a) {
    final fg = a.color ?? (a.danger ? resolved.dangerColor : cs.onSurface);
    final side = a.danger
        ? resolved.dangerColor.withValues(alpha: 0.35)
        : cs.outlineVariant;
    return OutlinedButton(
      onPressed: a.onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 28),
        // 1px border + 10px padding (border-box in the demo).
        padding: const EdgeInsets.symmetric(horizontal: 11),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: fg,
        backgroundColor: cs.surface,
        side: BorderSide(color: side),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: _buttonText(context),
        splashFactory: NoSplash.splashFactory,
      ).copyWith(overlayColor: _noHoverOverlay),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(a.icon, size: 14),
          const SizedBox(width: 5),
          Text(a.label),
        ],
      ),
    );
  }
}
