import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../models/table_action.dart';
import '../../theme/table_theme.dart';
import '../toolbar/table_glyphs.dart';
import 'table_popover.dart';

/// Row action menu content (demo `openRowMenu`). Closes first, then reports
/// the chosen [TableAction]; the owner calls
/// `widget.onActionTap?.call(context, rowIndex, action.key, rowData)`.
class RowActionMenuContent extends StatelessWidget {
  const RowActionMenuContent({
    super.key,
    required this.actions,
    required this.onSelected,
    this.style,
  });

  /// Already filtered by `shouldShow`.
  final List<TableAction> actions;
  final ValueChanged<TableAction> onSelected;
  final TableStyleResolved? style;

  /// Demo glyph for the well-known action keys (null = use the action's own
  /// Material icon).
  static TableGlyph? _glyphFor(TableAction action) {
    switch (action.key.toLowerCase()) {
      case 'edit':
        return TableGlyph.edit;
      case 'duplicate':
      case 'copy':
      case 'clone':
        return TableGlyph.copy;
      case 'labels':
      case 'print_labels':
        return TableGlyph.tag;
      case 'archive':
        return TableGlyph.archive;
      case 'activate':
      case 'deactivate':
        return TableGlyph.power;
      case 'delete':
      case 'remove':
        return TableGlyph.trash;
    }
    return null;
  }

  /// Neutral (onSurface) unless the caller set a colour explicitly; delete
  /// and friends are NOT red in the demo.
  static Color _iconColor(ColorScheme cs, TableAction action) {
    if (action.hasExplicitColor && action.color != null) return action.color!;
    return cs.onSurface;
  }

  @override
  Widget build(BuildContext context) {
    final st = tableResolveStyle(context, style);
    final cs = Theme.of(context).colorScheme;
    return TablePopoverSurface(
      style: st,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final action in actions)
            TablePopoverItem(
              style: st,
              onTap: () {
                TablePopoverScope.close(context);
                onSelected(action);
              },
              child: Row(
                children: [
                  if (_glyphFor(action) case final g?)
                    TableGlyphIcon(g, size: 18, color: _iconColor(cs, action))
                  else
                    Icon(action.icon,
                        size: 18, color: _iconColor(cs, action)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      action.tooltip,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: cs.onSurface),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Kebab button + row action popover in one widget (replaces the
/// `PopupMenuButton` in `_buildActionsCell`).
///
/// [revealed] false hides the kebab (opacity 0) until it is focused or its
/// menu is open; pass the row-hover state for the refined preset
/// (`style.preset.revealRowActionsOnHover`), otherwise leave true.
class TableRowActionsButton extends StatefulWidget {
  const TableRowActionsButton({
    super.key,
    required this.controller,
    required this.id,
    required this.actions,
    required this.onActionSelected,
    this.style,
    this.revealed = true,
    this.tooltip = 'Actions',
    this.size = 26,
  });

  final TablePopoverController controller;

  /// Unique per row, e.g. `'row:$rowIndex'`.
  final Object id;
  final List<TableAction> actions;
  final ValueChanged<TableAction> onActionSelected;
  final TableStyleResolved? style;
  final bool revealed;
  final String tooltip;

  /// Side of the square hit area (26 in the table, larger on cards).
  final double size;

  @override
  State<TableRowActionsButton> createState() => _TableRowActionsButtonState();
}

class _TableRowActionsButtonState extends State<TableRowActionsButton> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final st = tableResolveStyle(context, widget.style);
    final cs = Theme.of(context).colorScheme;
    return TablePopoverTrigger(
      controller: widget.controller,
      id: widget.id,
      gap: 4,
      minWidth: 170,
      // The actions column sits in the LEFT sticky zone: anchor the menu to
      // the kebab's left edge instead of the demo's right-column offset.
      anchorDx: 0,
      rightReserve: 190,
      closeOnTab: true,
      semanticLabel: widget.tooltip,
      popoverBuilder: (_) => RowActionMenuContent(
        actions: widget.actions,
        onSelected: widget.onActionSelected,
        style: st,
      ),
      builder: (context, isOpen, toggle, focusNode) {
        final show = widget.revealed || isOpen || _focused;
        return AnimatedOpacity(
          opacity: show ? 1 : 0,
          duration: const Duration(milliseconds: 120),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowDown): () {
                if (!isOpen) toggle();
              },
            },
            child: Tooltip(
              message: widget.tooltip,
              child: Semantics(
                button: true,
                label: 'Row actions',
                expanded: isOpen,
                excludeSemantics: true,
                onTap: toggle,
                child: TableFocusRing(
                  style: st,
                  radius: 5,
                  child: InkWell(
                    focusNode: focusNode,
                    onTap: toggle,
                    onFocusChange: (v) => setState(() => _focused = v),
                    onHover: (v) => setState(() => _hovered = v),
                    borderRadius: BorderRadius.circular(6),
                    hoverColor: st.neutralScrim,
                    focusColor: st.neutralScrim,
                    highlightColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    splashFactory: NoSplash.splashFactory,
                    child: SizedBox(
                      width: widget.size,
                      height: widget.size,
                      child: Icon(
                        Icons.more_vert,
                        size: widget.size > 26 ? 20 : 16,
                        color: (isOpen || _hovered)
                            ? cs.onSurface
                            : st.iconMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
