import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'table_glyphs.dart';

/// Shared metrics for the toolbar icon buttons (demo `.cdt-iconbtn`).
class TableIconButtonMetrics {
  TableIconButtonMetrics._();

  static const double size = 32;
  static const double radius = 7;
  static const double glyph = 17;
  static const Duration transition = Duration(milliseconds: 120);
}

bool _reducedMotion(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// Pure visual of a 32x32 toolbar icon button. It has no interaction of its
/// own: callers feed it hover / pressed / focus-visible flags.
class TableIconButtonVisual extends StatelessWidget {
  const TableIconButtonVisual({
    super.key,
    required this.icon,
    this.glyph,
    this.hovered = false,
    this.pressed = false,
    this.focusVisible = false,
    this.active = false,
    this.hoverTint,
    this.iconSize = TableIconButtonMetrics.glyph,
    this.badge = false,
  });

  final IconData icon;

  /// Painted demo glyph; takes precedence over [icon] when set.
  final TableGlyph? glyph;
  final bool hovered;
  final bool pressed;

  /// Keyboard focus ring (2px surface gap + 2px primary).
  final bool focusVisible;

  /// "Has value" look: primary border + primary glyph.
  final bool active;

  /// Fill used on hover/press. Falls back to `onSurface @ 4%`.
  final Color? hoverTint;
  final double iconSize;

  /// Shows the 7x7 primary dot (top 4 / end 4, 1.5px surface ring).
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final duration = _reducedMotion(context)
        ? Duration.zero
        : TableIconButtonMetrics.transition;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;

    final tint = hoverTint ?? cs.onSurface.withValues(alpha: 0.04);
    // Demo has no :active style: hover fill only.
    final Color fill = (hovered || pressed) ? tint : Colors.transparent;
    final glyphColor = active
        ? cs.primary
        : (hovered || pressed ? cs.onSurface : cs.onSurfaceVariant);
    final borderColor = active ? cs.primary : cs.outlineVariant;
    final borderWidth = (active && highContrast) ? 2.0 : 1.0;
    final radius = BorderRadius.circular(TableIconButtonMetrics.radius);

    return DecoratedBox(
      position: DecorationPosition.background,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: focusVisible
            ? [
                BoxShadow(color: cs.surface, spreadRadius: 2),
                BoxShadow(color: cs.primary, spreadRadius: 4),
              ]
            : const [],
      ),
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.ease,
        width: TableIconButtonMetrics.size,
        height: TableIconButtonMetrics.size,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: glyphColor),
              duration: duration,
              curve: Curves.ease,
              builder: (context, color, _) =>
                  glyph != null
                      ? TableGlyphIcon(glyph!,
                          size: iconSize, color: color ?? glyphColor)
                      : Icon(icon, size: iconSize, color: color ?? glyphColor),
            ),
            if (badge)
              PositionedDirectional(
                // CSS top/right:4 resolve against the padding box (inside the
                // 1px border), which is where this Stack already sits.
                top: 4,
                end: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: cs.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: cs.surface, spreadRadius: 1.5),
                    ],
                  ),
                  child: const SizedBox(width: 7, height: 7),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Icon-button face meant to be used as the `child:` of a `PopupMenuButton`
/// (or any other ancestor that owns the tap + focus). The face only tracks
/// hover and reads the focus state of the nearest ancestor [Focus].
///
/// When used inside `PopupMenuButton` pass `padding: EdgeInsets.zero` so the
/// button is exactly 32x32.
class TableIconButtonFace extends StatefulWidget {
  const TableIconButtonFace({
    super.key,
    required this.icon,
    this.glyph,
    this.hoverTint,
    this.active = false,
    this.iconSize = TableIconButtonMetrics.glyph,
  });

  final IconData icon;
  final TableGlyph? glyph;
  final Color? hoverTint;
  final bool active;
  final double iconSize;

  @override
  State<TableIconButtonFace> createState() => _TableIconButtonFaceState();
}

class _TableIconButtonFaceState extends State<TableIconButtonFace> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    // Registers a dependency on the ancestor focus node (e.g. the InkWell of
    // PopupMenuButton) so the ring follows keyboard focus.
    final ancestorFocus = Focus.maybeOf(context, scopeOk: false);
    final focusVisible = (ancestorFocus?.hasFocus ?? false) &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: TableIconButtonVisual(
        icon: widget.icon,
        glyph: widget.glyph,
        hovered: _hovered,
        focusVisible: focusVisible,
        active: widget.active,
        hoverTint: widget.hoverTint,
        iconSize: widget.iconSize,
      ),
    );
  }
}

/// Self-contained 32x32 icon button (own focus, hover, press, tooltip and
/// semantics). Used by the search toggle and by triggers that open the
/// shared popover primitive: [onPressed] receives the button's own
/// [BuildContext] so the caller can read its `RenderBox` as the anchor.
class TableIconButton extends StatefulWidget {
  const TableIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.glyph,
    this.tooltip,
    this.semanticLabel,
    this.hoverTint,
    this.active = false,
    this.badge = false,
    this.expanded,
    this.focusNode,
    this.iconSize = TableIconButtonMetrics.glyph,
  });

  final IconData icon;
  final TableGlyph? glyph;
  final void Function(BuildContext buttonContext) onPressed;
  final String? tooltip;

  /// Defaults to [tooltip].
  final String? semanticLabel;
  final Color? hoverTint;
  final bool active;
  final bool badge;

  /// Reported as `aria-expanded` equivalent (menus / search toggle).
  final bool? expanded;
  final FocusNode? focusNode;
  final double iconSize;

  @override
  State<TableIconButton> createState() => _TableIconButtonState();
}

class _TableIconButtonState extends State<TableIconButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focusVisible = false;

  void _activate(BuildContext context) => widget.onPressed(context);

  @override
  Widget build(BuildContext context) {
    final label = widget.semanticLabel ?? widget.tooltip;
    Widget button = Builder(
      builder: (buttonContext) => FocusableActionDetector(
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
              _activate(buttonContext);
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: () => _activate(buttonContext),
          child: TableIconButtonVisual(
            icon: widget.icon,
            glyph: widget.glyph,
            hovered: _hovered,
            pressed: _pressed,
            focusVisible: _focusVisible,
            active: widget.active,
            badge: widget.badge,
            hoverTint: widget.hoverTint,
            iconSize: widget.iconSize,
          ),
        ),
      ),
    );

    button = Semantics(
      button: true,
      label: label,
      expanded: widget.expanded,
      excludeSemantics: true,
      onTap: () => _activate(context),
      child: button,
    );
    if (widget.tooltip != null) {
      button = Tooltip(
        message: widget.tooltip,
        excludeFromSemantics: true,
        child: button,
      );
    }
    return button;
  }
}
