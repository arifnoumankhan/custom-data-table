import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';
import '../toolbar/table_icon_button_face.dart';
import 'table_popover.dart';

/// Preset list for the style picker popover.
class TableStylePickerContent extends StatelessWidget {
  const TableStylePickerContent({
    super.key,
    required this.selected,
    required this.presets,
    required this.onPicked,
    this.style,
  });

  final TableStylePreset selected;
  final List<TableStylePreset> presets;

  /// Called after the popover closed, with the tapped preset (also when it is
  /// the already selected one; the owner ignores same-id picks).
  final ValueChanged<TableStylePreset> onPicked;
  final TableStyleResolved? style;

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
          for (final preset in presets)
            Builder(builder: (context) {
              final isSelected = preset.id == selected.id;
              return TablePopoverItem(
                style: st,
                selected: isSelected,
                onTap: () {
                  TablePopoverScope.close(context);
                  onPicked(preset);
                },
                child: Row(
                  children: [
                    Icon(
                      preset.icon,
                      size: 16,
                      color: isSelected
                          ? cs.primary
                          : cs.onSurface.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        preset.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w500 : FontWeight.normal,
                          color: isSelected ? cs.primary : cs.onSurface,
                        ),
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.check, size: 14, color: cs.primary),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Drop-in body for `TableStylePicker` (same constructor fields). Owns its own
/// popover controller so it works standalone, outside the table.
class TableStylePickerButton extends StatefulWidget {
  const TableStylePickerButton({
    super.key,
    required this.selected,
    required this.presets,
    required this.onChanged,
    this.tooltip,
  });

  final TableStylePreset selected;
  final List<TableStylePreset> presets;
  final ValueChanged<TableStylePreset> onChanged;
  final String? tooltip;

  @override
  State<TableStylePickerButton> createState() => _TableStylePickerButtonState();
}

class _TableStylePickerButtonState extends State<TableStylePickerButton> {
  final TablePopoverController _controller = TablePopoverController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final st = TableStyleResolved.from(widget.selected, cs);
    final label = widget.tooltip ?? 'Table style';
    return TablePopoverTrigger(
      controller: _controller,
      id: 'style-picker',
      minWidth: 180,
      semanticLabel: label,
      popoverBuilder: (_) => TableStylePickerContent(
        selected: widget.selected,
        presets: widget.presets,
        style: st,
        onPicked: (picked) {
          if (picked.id != widget.selected.id) widget.onChanged(picked);
        },
      ),
      builder: (context, isOpen, toggle, focusNode) {
        return Tooltip(
          message: label,
          child: Semantics(
            button: true,
            label: label,
            expanded: isOpen,
            excludeSemantics: true,
            onTap: toggle,
            child: InkWell(
              focusNode: focusNode,
              onTap: toggle,
              borderRadius: BorderRadius.circular(TableIconButtonMetrics.radius),
              hoverColor: Colors.transparent,
              highlightColor: Colors.transparent,
              splashColor: Colors.transparent,
              focusColor: Colors.transparent,
              splashFactory: NoSplash.splashFactory,
              child: TableIconButtonFace(icon: widget.selected.icon),
            ),
          ),
        );
      },
    );
  }
}
