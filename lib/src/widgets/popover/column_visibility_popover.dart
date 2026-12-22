import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';
import 'table_popover.dart';

/// One toggleable column row (locked / system columns are NOT passed in).
class TableColumnVisibilityEntry {
  const TableColumnVisibilityEntry({required this.key, required this.header});

  final String key;
  final String header;
}

/// Column-visibility popover content (demo `#colVisPopover`).
///
/// Pure data in / callback out: every action computes the new full
/// visibility map with the same rules as the previous `PopupMenuButton`
/// implementation and reports it through [onChanged]. The owner must apply it
/// (persist, notify, setState) and then call `TablePopoverController.markDirty`
/// so [visibility] is re-read.
class ColumnVisibilityPopoverContent extends StatelessWidget {
  const ColumnVisibilityPopoverContent({
    super.key,
    required this.columns,
    required this.visibility,
    required this.hasLockedDataColumns,
    required this.onChanged,
    this.initialVisibility,
    this.style,
  });

  /// Toggleable columns in display order.
  final List<TableColumnVisibilityEntry> columns;

  /// Current effective visibility (missing key == visible).
  final Map<String, bool> visibility;

  /// True when at least one locked DATA column exists (disables the
  /// last-visible-column protection and the Hide-all keep-first rule).
  final bool hasLockedDataColumns;

  /// Receives the complete new map.
  final ValueChanged<Map<String, bool>> onChanged;

  /// `Reset` target; null resets everything to visible.
  final Map<String, bool>? initialVisibility;

  final TableStyleResolved? style;

  @override
  Widget build(BuildContext context) {
    final st = tableResolveStyle(context, style);
    final cs = Theme.of(context).colorScheme;
    final total = columns.length;
    final visibleCount = columns.where((c) => visibility[c.key] ?? true).length;

    void showAll() {
      final next = Map<String, bool>.from(visibility);
      for (final c in columns) {
        next[c.key] = true;
      }
      onChanged(next);
    }

    void hideAll() {
      final next = Map<String, bool>.from(visibility);
      for (final c in columns) {
        next[c.key] = false;
      }
      if (!hasLockedDataColumns && columns.isNotEmpty) {
        next[columns.first.key] = true;
      }
      onChanged(next);
    }

    void reset() {
      final next = initialVisibility != null
          ? Map<String, bool>.from(initialVisibility!)
          : {for (final c in columns) c.key: true};
      onChanged(next);
    }

    final head = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 2,
      children: [
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TablePopoverLink(label: 'Show all', onTap: showAll, style: st),
            TablePopoverLink(label: 'Hide all', onTap: hideAll, style: st),
            TablePopoverLink(label: 'Reset', onTap: reset, style: st),
          ],
        ),
        Semantics(
          liveRegion: true,
          label: '$visibleCount of $total columns visible',
          excludeSemantics: true,
          child: Text(
            '($visibleCount/$total)',
            style: TextStyle(fontSize: 11, height: 1.2, color: st.iconMuted),
          ),
        ),
      ],
    );

    final rows = <Widget>[];
    for (final col in columns) {
      final isVisible = visibility[col.key] ?? true;
      final isLastVisible =
          hasLockedDataColumns ? false : (visibleCount == 1 && isVisible);
      rows.add(
        TablePopoverItem(
          style: st,
          checked: isVisible,
          disabledCursor: isLastVisible,
          semanticLabel: col.header,
          onTap: isLastVisible
              ? null
              : () {
                  final next = Map<String, bool>.from(visibility);
                  next[col.key] = !isVisible;
                  onChanged(next);
                },
          child: Row(
            children: [
              // Native checkbox UA margins: 3 / 4 / 3 / 3.
              ExcludeFocus(
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(3, 3, 4, 3),
                    child: SizedBox(
                    width: 14,
                    height: 14,
                    child: Transform.scale(
                      scale: 14 / 18,
                      child: Checkbox(
                        value: isVisible,
                        onChanged: isLastVisible ? null : (_) {},
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        activeColor: cs.primary,
                        checkColor: cs.onPrimary,
                        side: BorderSide(color: cs.outline, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Tooltip(
                  message: col.header.length > 30 ? col.header : '',
                  child: Text(
                    col.header,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: isLastVisible
                          ? cs.onSurface.withValues(alpha: 0.38)
                          : cs.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return TablePopoverSurface(
      style: st,
      head: head,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}
