import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';
import '../toolbar/table_glyphs.dart';
import 'table_popover.dart';

/// Per-column popover content (demo `#filterPopover`): filter option list plus
/// a foot with `Clear filter` and the runtime freeze toggle.
///
/// Replaces the old two-step menu (`Freeze/Unfreeze` + `Filter >` submenu).
/// Selecting an option / clearing closes the popover first, then calls the
/// callback. The freeze toggle keeps the popover open: the owner calls
/// `TablePopoverController.markDirty()` after applying it so [frozen] refreshes.
class ColumnFilterPopoverContent extends StatelessWidget {
  const ColumnFilterPopoverContent({
    super.key,
    required this.options,
    required this.activeValue,
    required this.canFreeze,
    required this.frozen,
    required this.onSelectOption,
    required this.onClear,
    required this.onToggleFreeze,
    this.style,
  });

  /// Options in the order provided by the table (non-empty => has filter).
  final List<dynamic> options;

  /// Currently applied filter value (`_columnFilters[key]`); matched with `==`.
  final dynamic activeValue;

  /// `enableRuntimeFreeze` and not a system column.
  final bool canFreeze;

  /// Column currently frozen at runtime.
  final bool frozen;

  /// -> `_onColumnFilterChanged(key, option)`.
  final ValueChanged<dynamic> onSelectOption;

  /// -> `_onColumnFilterChanged(key, null)`.
  final VoidCallback onClear;

  /// -> `_onColumnFreezeToggled(key)`.
  final VoidCallback onToggleFreeze;

  final TableStyleResolved? style;

  bool get hasFilter => options.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final st = tableResolveStyle(context, style);
    final cs = Theme.of(context).colorScheme;

    Widget? body;
    if (hasFilter) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final opt in options)
            _optionRow(context, st, cs, opt, activeValue == opt),
        ],
      );
    }

    Widget? foot;
    if (hasFilter || canFreeze) {
      foot = Wrap(
        alignment: hasFilter ? WrapAlignment.spaceBetween : WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          if (hasFilter)
            TablePopoverButton(
              label: 'Clear filter',
              style: st,
              onPressed: () {
                TablePopoverScope.close(context);
                onClear();
              },
            ),
          if (canFreeze) _freezeToggle(st, cs),
        ],
      );
    }

    return TablePopoverSurface(
      style: st,
      body: body ?? const SizedBox.shrink(),
      bodyPadding: body == null
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      foot: foot,
    );
  }

  Widget _optionRow(
    BuildContext context,
    TableStyleResolved st,
    ColorScheme cs,
    dynamic opt,
    bool active,
  ) {
    final color = active ? cs.primary : cs.onSurface;
    return TablePopoverItem(
      style: st,
      selected: active,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      onTap: () {
        TablePopoverScope.close(context);
        onSelectOption(opt);
      },
      child: Row(
        children: [
          Expanded(
            child: Text(
              opt.toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: active ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ),
          if (active) ...[
            const SizedBox(width: 8),
            TableGlyphIcon(TableGlyph.check, size: 14, color: cs.primary),
          ],
        ],
      ),
    );
  }

  Widget _freezeToggle(TableStyleResolved st, ColorScheme cs) {
    final color = frozen ? cs.primary : cs.onSurfaceVariant;
    return TableFocusRing(
      style: st,
      radius: 6,
      child: Semantics(
        toggled: frozen,
        button: true,
        label: frozen ? 'Unfreeze column' : 'Freeze column',
        excludeSemantics: true,
        child: InkWell(
          onTap: onToggleFreeze,
          borderRadius: BorderRadius.circular(6),
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          // Demo label has no padding: it sits flush at the foot padding.
          child: Padding(
            padding: EdgeInsets.zero,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TableGlyphIcon(frozen ? TableGlyph.lock : TableGlyph.unlock,
                    size: 14, color: color),
                const SizedBox(width: 5),
                Text(
                  frozen ? 'Frozen' : 'Freeze column',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
