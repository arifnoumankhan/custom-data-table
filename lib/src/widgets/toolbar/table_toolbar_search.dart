import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'table_glyphs.dart';
import 'table_icon_button_face.dart';

/// When the clear (x) button of a [TableSearchField] is visible.
enum TableSearchClearMode {
  /// Never built (also keeps it out of the tab order).
  none,

  /// Visible while the field has any text (even whitespace).
  whenHasText,

  /// Always visible (compact takeover).
  always,
}

/// Restyled search input shared by the collapsible toolbar search and the
/// legacy always-visible field. 32px high, radius 7, 1px outlineVariant border,
/// 13px text, leading glyph at 7.5px, optional trailing clear button, and a
/// focus ring (2px surface gap + 2px primary, border stays 1px).
///
/// Exactly one [TextField] (one `EditableText`) is built.
class TableSearchField extends StatelessWidget {
  const TableSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.onChanged,
    this.onEditingComplete,
    this.onClearPressed,
    this.clearMode = TableSearchClearMode.whenHasText,
    this.compactClear = false,
    this.clearFocusNode,
    this.clearTooltip = 'Clear search',
    this.hoverTint,
    this.showLeadingGlyph = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final ValueChanged<String> onChanged;

  /// false while collapsed: the toggle shows the only search glyph.
  final bool showLeadingGlyph;

  /// Called on Enter / soft-keyboard search. Providing it (even a no-op)
  /// prevents the default "unfocus on submit".
  final VoidCallback? onEditingComplete;

  /// Custom clear action. Default: `controller.clear(); onChanged('')`.
  final VoidCallback? onClearPressed;
  final TableSearchClearMode clearMode;

  /// 32x32 clear hit area at end 0 (compact takeover) instead of 24x24 at 4.
  final bool compactClear;
  final FocusNode? clearFocusNode;
  final String clearTooltip;
  final Color? hoverTint;

  static const double height = 32;
  static const double radius = 7;

  void _defaultClear() {
    controller.clear();
    onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hintStyle = TextStyle(fontSize: 13, letterSpacing: 0, color: cs.secondary);
    final radiusGeom = BorderRadius.circular(radius);

    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final hasText = controller.text.isNotEmpty;
        final showClear = clearMode == TableSearchClearMode.always ||
            (clearMode == TableSearchClearMode.whenHasText && hasText);
        final endPad = showClear ? 32.0 : 10.0;
        final focused = focusNode.hasFocus;

        return Semantics(
          container: true,
          explicitChildNodes: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radiusGeom,
              boxShadow: focused
                  ? [
                      BoxShadow(color: cs.surface, spreadRadius: 2),
                      BoxShadow(color: cs.primary, spreadRadius: 4),
                    ]
                  : const [],
            ),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: radiusGeom,
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  Positioned.fill(
                    child: Semantics(
                      textField: true,
                      label: hintText,
                      excludeSemantics: false,
                      // Centre the single text line in the 32px box at every
                      // text scale; the whole box still focuses the field.
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: focusNode.requestFocus,
                        child: Center(
                          child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        onChanged: onChanged,
                        onEditingComplete: onEditingComplete,
                        textInputAction: TextInputAction.search,
                        keyboardType: TextInputType.text,
                        textCapitalization: TextCapitalization.none,
                        autocorrect: false,
                        enableSuggestions: false,
                        spellCheckConfiguration:
                            const SpellCheckConfiguration.disabled(),
                        maxLines: 1,
                        textAlignVertical: TextAlignVertical.center,
                        style: TextStyle(
                            fontSize: 13,
                            letterSpacing: 0,
                            color: cs.onSurface),
                        cursorColor: cs.primary,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: hintText,
                          hintStyle: hintStyle,
                          contentPadding: EdgeInsetsDirectional.only(
                            start: 32,
                            end: endPad,
                          ),
                        ),
                      ),
                        ),
                      ),
                    ),
                  ),
                  if (showLeadingGlyph)
                    PositionedDirectional(
                      start: 7.5 - 1,
                      child: IgnorePointer(
                        child: TableGlyphIcon(TableGlyph.search,
                            size: TableIconButtonMetrics.glyph,
                            color: cs.onSurfaceVariant),
                      ),
                    ),
                  if (showClear)
                    PositionedDirectional(
                      end: compactClear ? -1 : 3,
                      top: compactClear ? -1 : 3,
                      child: TextFieldTapRegion(
                        child: TableSearchClearButton(
                          focusNode: clearFocusNode,
                          size: compactClear ? 32 : 24,
                          tooltip: clearTooltip,
                          hoverTint: hoverTint,
                          onPressed: onClearPressed ?? _defaultClear,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Clear (x) button of the search field: 24x24 (32x32 compact), radius 6,
/// 14px glyph, inset 2px primary focus ring.
class TableSearchClearButton extends StatefulWidget {
  const TableSearchClearButton({
    super.key,
    required this.onPressed,
    required this.tooltip,
    this.focusNode,
    this.size = 24,
    this.hoverTint,
  });

  final VoidCallback onPressed;
  final String tooltip;
  final FocusNode? focusNode;
  final double size;
  final Color? hoverTint;

  @override
  State<TableSearchClearButton> createState() => _TableSearchClearButtonState();
}

class _TableSearchClearButtonState extends State<TableSearchClearButton> {
  bool _hovered = false;
  bool _focusVisible = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tint = widget.hoverTint ?? cs.onSurface.withValues(alpha: 0.05);
    final radius = BorderRadius.circular(6);
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Semantics(
      button: true,
      label: widget.tooltip,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: Tooltip(
        message: widget.tooltip,
        excludeFromSemantics: true,
        child: FocusableActionDetector(
          focusNode: widget.focusNode,
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (v) => setState(() => _hovered = v),
          onShowFocusHighlight: (v) => setState(() => _focusVisible = v),
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          },
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onPressed();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Center(
                child: AnimatedContainer(
                  duration: reduced
                      ? Duration.zero
                      : TableIconButtonMetrics.transition,
                  curve: Curves.ease,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: _hovered ? tint : Colors.transparent,
                    borderRadius: radius,
                    border: _focusVisible
                        ? Border.all(color: cs.primary, width: 2)
                        : null,
                  ),
                  child: TableGlyphIcon(
                    TableGlyph.close,
                    size: 14,
                    color: _hovered ? cs.onSurface : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Legacy, non-collapsible search (`collapsibleSearch: false`): the restyled
/// field always visible. Owns its own [FocusNode] unless one is provided.
///
/// Used inline in the toolbar (width [width], default 280) on wide layouts and,
/// with `width: null`, in the separate row on compact layouts.
class TableInlineSearchField extends StatefulWidget {
  const TableInlineSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hintText = 'Search...',
    this.width = 280,
    this.clearTooltip = 'Clear search',
    this.hoverTint,
    this.focusNode,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;

  /// null = fill the available width.
  final double? width;
  final String clearTooltip;
  final Color? hoverTint;
  final FocusNode? focusNode;

  @override
  State<TableInlineSearchField> createState() => _TableInlineSearchFieldState();
}

class _TableInlineSearchFieldState extends State<TableInlineSearchField> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void dispose() {
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = TableSearchField(
      controller: widget.controller,
      focusNode: _focus,
      hintText: widget.hintText,
      onChanged: widget.onChanged,
      onEditingComplete: () {}, // keep focus on Enter; debounce already runs
      clearTooltip: widget.clearTooltip,
      hoverTint: widget.hoverTint,
      onClearPressed: () {
        widget.controller.clear();
        widget.onChanged('');
        _focus.requestFocus();
      },
    );
    if (widget.width == null) return field;
    return SizedBox(width: widget.width, child: field);
  }
}
