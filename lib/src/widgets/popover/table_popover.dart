import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../theme/table_theme.dart';

/// Internal popover primitive for the table (INTERNAL: not exported from
/// `custom_data_table.dart`).
///
/// Mirrors the demo's `.cdt-popover`: an overlay panel anchored below a
/// trigger, closed by an outside tap, Escape, or item activation, with a
/// 160ms scale/fade-in. Triggers that belong to the same controller are
/// treated as "inside" (see [TablePopoverTapRegion]) so clicking another
/// trigger switches popovers in one gesture and clicking the same trigger
/// toggles it.

/// Demo easing `cubic-bezier(0.16, 1, 0.3, 1)`.
const Curve kTablePopoverCurve = Cubic(0.16, 1, 0.3, 1);

/// Resolves [style] or falls back to the default (barioo) preset tokens.
TableStyleResolved tableResolveStyle(
  BuildContext context,
  TableStyleResolved? style,
) {
  return style ??
      TableStyleResolved.from(
        TableStylePresets.barioo,
        Theme.of(context).colorScheme,
      );
}

/// Whether animations should be skipped (prefers-reduced-motion).
bool tableReducedMotion(BuildContext context) {
  return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
}

/// Exposed to popover content so items can close their popover.
class TablePopoverScope extends InheritedWidget {
  const TablePopoverScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final TablePopoverController controller;

  static TablePopoverController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<TablePopoverScope>()
      ?.controller;

  /// Closes the enclosing popover (no-op when there is none).
  static void close(BuildContext context) => maybeOf(context)?.close();

  @override
  bool updateShouldNotify(TablePopoverScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Owns at most one open popover. One controller per table instance (and one
/// per standalone style picker).
class TablePopoverController {
  TablePopoverController();

  /// TapRegion group shared by triggers and the popover surface.
  final Object groupId = Object();

  /// Id of the open popover, or null when closed.
  final ValueNotifier<Object?> openId = ValueNotifier<Object?>(null);

  final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  OverlayEntry? _entry;
  FocusNode? _returnFocus;
  VoidCallback? _onClosed;
  bool _disposed = false;

  bool get isOpen => _entry != null;

  bool isOpenFor(Object id) => _entry != null && openId.value == id;

  /// Rebuilds the open popover content (call after the data it shows changed).
  /// Safe to call during build: it is deferred to after the frame then.
  void markDirty() {
    if (_entry == null || _disposed) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.transientCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (_entry != null && !_disposed) _revision.value++;
      });
    } else {
      _revision.value++;
    }
  }

  /// Opens (or toggles) the popover [id] anchored to [triggerContext].
  ///
  /// * Same id already open and not [force] -> closes it (toggle).
  /// * Same id open and [force] -> just refreshes content in place.
  /// * Another id open -> it is closed and replaced.
  void show({
    required BuildContext triggerContext,
    required Object id,
    required WidgetBuilder builder,
    double gap = 6,
    double minWidth = 220,
    double maxWidth = 300,
    double anchorDx = 0,
    double? rightReserve,
    bool force = false,
    bool autofocusFirst = true,
    bool closeOnTab = false,
    String? semanticLabel,
    FocusNode? returnFocus,
    VoidCallback? onClosed,
  }) {
    if (_disposed) return;
    if (_entry != null && openId.value == id) {
      if (force) {
        markDirty();
      } else {
        close();
      }
      return;
    }
    if (_entry != null) close(restoreFocus: false);

    final overlay = Overlay.maybeOf(triggerContext, rootOverlay: true);
    if (overlay == null) return;

    final screen = overlay.context.size ?? MediaQuery.sizeOf(triggerContext);
    Rect anchor = Rect.fromCenter(
      center: Offset(screen.width / 2, screen.height / 2),
      width: 0,
      height: 0,
    );
    final rb = triggerContext.findRenderObject();
    if (rb is RenderBox && rb.attached && rb.hasSize) {
      final overlayBox = overlay.context.findRenderObject();
      final origin = overlayBox is RenderBox
          ? rb.localToGlobal(Offset.zero, ancestor: overlayBox)
          : rb.localToGlobal(Offset.zero);
      anchor = origin & rb.size;
    }

    final textDirection = Directionality.of(triggerContext);
    final captured = InheritedTheme.capture(
      from: triggerContext,
      to: overlay.context,
    );
    final mediaQuery = MediaQuery.maybeOf(triggerContext);

    _returnFocus = returnFocus;
    _onClosed = onClosed;
    openId.value = id;
    _entry = OverlayEntry(
      builder: (overlayContext) {
        Widget child = ListenableBuilder(
          listenable: _revision,
          builder: (context, _) => _PopoverHost(
            controller: this,
            anchor: anchor,
            gap: gap,
            minWidth: minWidth,
            maxWidth: maxWidth,
            anchorDx: anchorDx,
            rightReserve: rightReserve,
            autofocusFirst: autofocusFirst,
            closeOnTab: closeOnTab,
            semanticLabel: semanticLabel,
            builder: builder,
          ),
        );
        child = captured.wrap(child);
        if (mediaQuery != null) {
          child = MediaQuery(data: mediaQuery, child: child);
        }
        return Directionality(textDirection: textDirection, child: child);
      },
    );
    overlay.insert(_entry!);
  }

  /// Closes the popover (idempotent).
  void close({bool restoreFocus = true}) {
    final entry = _entry;
    if (entry == null) return;
    _entry = null;
    entry.remove();
    entry.dispose();
    openId.value = null;
    final focus = _returnFocus;
    final onClosed = _onClosed;
    _returnFocus = null;
    _onClosed = null;
    if (restoreFocus && focus != null && focus.context != null) {
      focus.requestFocus();
    }
    onClosed?.call();
  }

  /// Closes without notifying and releases notifiers.
  void dispose() {
    if (_disposed) return;
    final entry = _entry;
    _entry = null;
    if (entry != null) {
      entry.remove();
      entry.dispose();
    }
    _disposed = true;
    openId.dispose();
    _revision.dispose();
  }
}

/// Marks [child] as "inside" the controller's popover for outside-tap logic.
class TablePopoverTapRegion extends StatelessWidget {
  const TablePopoverTapRegion({
    super.key,
    required this.controller,
    required this.child,
  });

  final TablePopoverController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      TapRegion(groupId: controller.groupId, child: child);
}

/// Generic trigger: wraps whatever [builder] returns in the shared tap region,
/// tracks open state and a focus node (focus returns here on close), and opens
/// the popover anchored to its own box.
class TablePopoverTrigger extends StatefulWidget {
  const TablePopoverTrigger({
    super.key,
    required this.controller,
    required this.id,
    required this.popoverBuilder,
    required this.builder,
    this.gap = 6,
    this.minWidth = 220,
    this.maxWidth = 300,
    this.anchorDx = 0,
    this.rightReserve,
    this.closeOnTab = false,
    this.semanticLabel,
  });

  final TablePopoverController controller;
  final Object id;
  final WidgetBuilder popoverBuilder;

  /// `toggle` opens/closes the popover. Attach [focusNode] to the focusable
  /// control so focus returns to it when the popover closes.
  final Widget Function(
    BuildContext context,
    bool isOpen,
    VoidCallback toggle,
    FocusNode focusNode,
  ) builder;

  final double gap;
  final double minWidth;
  final double maxWidth;
  final double anchorDx;
  final double? rightReserve;
  final bool closeOnTab;
  final String? semanticLabel;

  @override
  State<TablePopoverTrigger> createState() => _TablePopoverTriggerState();
}

class _TablePopoverTriggerState extends State<TablePopoverTrigger> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'TablePopoverTrigger');

  @override
  void initState() {
    super.initState();
    widget.controller.openId.addListener(_onOpenChanged);
  }

  @override
  void didUpdateWidget(TablePopoverTrigger oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.openId.removeListener(_onOpenChanged);
      widget.controller.openId.addListener(_onOpenChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.openId.removeListener(_onOpenChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onOpenChanged() {
    if (mounted) setState(() {});
  }

  void _toggle() {
    widget.controller.show(
      triggerContext: context,
      id: widget.id,
      builder: widget.popoverBuilder,
      gap: widget.gap,
      minWidth: widget.minWidth,
      maxWidth: widget.maxWidth,
      anchorDx: widget.anchorDx,
      rightReserve: widget.rightReserve,
      closeOnTab: widget.closeOnTab,
      semanticLabel: widget.semanticLabel,
      returnFocus: _focusNode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = widget.controller.isOpenFor(widget.id);
    return TablePopoverTapRegion(
      controller: widget.controller,
      child: widget.builder(context, isOpen, _toggle, _focusNode),
    );
  }
}

// ---------------------------------------------------------------------------
// Host: positioning, animation, keyboard, semantics
// ---------------------------------------------------------------------------

class _PopoverHost extends StatefulWidget {
  const _PopoverHost({
    required this.controller,
    required this.anchor,
    required this.gap,
    required this.minWidth,
    required this.maxWidth,
    required this.anchorDx,
    required this.rightReserve,
    required this.autofocusFirst,
    required this.closeOnTab,
    required this.semanticLabel,
    required this.builder,
  });

  final TablePopoverController controller;
  final Rect anchor;
  final double gap;
  final double minWidth;
  final double maxWidth;
  final double anchorDx;
  final double? rightReserve;
  final bool autofocusFirst;
  final bool closeOnTab;
  final String? semanticLabel;
  final WidgetBuilder builder;

  @override
  State<_PopoverHost> createState() => _PopoverHostState();
}

class _PopoverHostState extends State<_PopoverHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final CurvedAnimation _curved =
      CurvedAnimation(parent: _anim, curve: kTablePopoverCurve);
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'TablePopover');
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (tableReducedMotion(context)) {
      _anim.value = 1;
    } else {
      _anim.forward();
    }
    if (widget.autofocusFirst) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final nodes = _scope.traversalDescendants
            .where((n) => n.canRequestFocus)
            .toList();
        (nodes.isEmpty ? _scope : nodes.first).requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _anim.dispose();
    _scope.dispose();
    super.dispose();
  }

  void _focusEdge({required bool first}) {
    final nodes =
        _scope.traversalDescendants.where((n) => n.canRequestFocus).toList();
    if (nodes.isEmpty) return;
    (first ? nodes.first : nodes.last).requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final insets = mq.viewPadding + mq.viewInsets;
    final textDirection = Directionality.of(context);
    final anchorLowerHalf =
        widget.anchor.center.dy > (MediaQuery.sizeOf(context).height / 2);
    final scaleAlignment =
        anchorLowerHalf ? Alignment.bottomCenter : Alignment.topCenter;
    final reduced = tableReducedMotion(context);

    Widget content = Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: TablePopoverScope(
        controller: widget.controller,
        child: FocusTraversalGroup(
          child: Builder(builder: widget.builder),
        ),
      ),
    );

    content = CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape):
            widget.controller.close,
        const SingleActivator(LogicalKeyboardKey.home): () =>
            _focusEdge(first: true),
        const SingleActivator(LogicalKeyboardKey.end): () =>
            _focusEdge(first: false),
        if (widget.closeOnTab) ...{
          const SingleActivator(LogicalKeyboardKey.tab):
              widget.controller.close,
          const SingleActivator(LogicalKeyboardKey.tab, shift: true):
              widget.controller.close,
        },
      },
      child: FocusScope(node: _scope, child: content),
    );

    content = TapRegion(
      groupId: widget.controller.groupId,
      onTapOutside: (_) => widget.controller.close(restoreFocus: false),
      child: content,
    );

    if (!reduced) {
      content = AnimatedBuilder(
        animation: _curved,
        builder: (context, child) {
          final t = _curved.value;
          final s = 0.96 + 0.04 * t;
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform(
              alignment: scaleAlignment,
              transform: Matrix4.translationValues(0, -4.0 * (1 - t), 0) *
                  Matrix4.diagonal3Values(s, s, 1),
              child: child,
            ),
          );
        },
        child: content,
      );
    }

    return CustomSingleChildLayout(
      delegate: _PopoverLayout(
        anchor: widget.anchor,
        gap: widget.gap,
        minWidth: widget.minWidth,
        maxWidth: widget.maxWidth,
        anchorDx: widget.anchorDx,
        rightReserve: widget.rightReserve,
        insets: insets,
        textDirection: textDirection,
      ),
      child: content,
    );
  }
}

class _PopoverLayout extends SingleChildLayoutDelegate {
  _PopoverLayout({
    required this.anchor,
    required this.gap,
    required this.minWidth,
    required this.maxWidth,
    required this.anchorDx,
    required this.rightReserve,
    required this.insets,
    required this.textDirection,
  });

  final Rect anchor;
  final double gap;
  final double minWidth;
  final double maxWidth;
  final double anchorDx;
  final double? rightReserve;
  final EdgeInsets insets;
  final TextDirection textDirection;

  static const double _edge = 12;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final availW = math.max(0.0, constraints.maxWidth - 2 * _edge);
    final availH =
        math.max(0.0, constraints.maxHeight - insets.vertical - 2 * _edge);
    final maxW = math.min(maxWidth, availW);
    final minW = math.min(minWidth, maxW);
    return BoxConstraints(
      minWidth: minW,
      maxWidth: maxW,
      maxHeight: availH,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    double x;
    if (textDirection == TextDirection.rtl) {
      x = anchor.right - childSize.width - anchorDx;
      x = math.min(x, size.width - childSize.width - _edge);
      x = math.max(_edge, x);
    } else {
      x = anchor.left + anchorDx;
      final hi = rightReserve != null
          ? size.width - rightReserve!
          : size.width - childSize.width - 16;
      x = math.min(x, hi);
      x = math.min(x, size.width - childSize.width - _edge);
      x = math.max(_edge, x);
    }

    final top = insets.top + _edge;
    final bottom = size.height - insets.bottom - _edge;
    double y = anchor.bottom + gap;
    if (y + childSize.height > bottom) {
      final roomAbove = anchor.top - gap - top;
      final roomBelow = bottom - y;
      if (roomAbove > roomBelow) {
        y = anchor.top - gap - childSize.height;
      }
      y = math.min(y, bottom - childSize.height);
      y = math.max(y, top);
    }
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_PopoverLayout old) =>
      anchor != old.anchor ||
      gap != old.gap ||
      minWidth != old.minWidth ||
      maxWidth != old.maxWidth ||
      anchorDx != old.anchorDx ||
      rightReserve != old.rightReserve ||
      insets != old.insets ||
      textDirection != old.textDirection;
}

// ---------------------------------------------------------------------------
// Shared building blocks (demo .cdt-popover parts)
// ---------------------------------------------------------------------------

/// Keyboard-only focus ring (demo: 2px surface gap + 2px primary ring).
class TableFocusRing extends StatefulWidget {
  const TableFocusRing({
    super.key,
    required this.child,
    this.style,
    this.radius = 5,
  });

  final Widget child;
  final TableStyleResolved? style;
  final double radius;

  @override
  State<TableFocusRing> createState() => _TableFocusRingState();
}

class _TableFocusRingState extends State<TableFocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final style = tableResolveStyle(context, widget.style);
    final show = _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (v) {
        if (mounted) setState(() => _focused = v);
      },
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: show
              ? [
                  BoxShadow(color: style.focusRingOuter, spreadRadius: 4),
                  BoxShadow(color: style.focusRingInner, spreadRadius: 2),
                ]
              : const [],
        ),
        child: widget.child,
      ),
    );
  }
}

/// The popover panel: optional head, scrollable body (max 300), optional foot.
class TablePopoverSurface extends StatefulWidget {
  const TablePopoverSurface({
    super.key,
    this.style,
    this.head,
    required this.body,
    this.foot,
    this.maxBodyHeight = 300,
    this.bodyPadding = const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
  });

  final TableStyleResolved? style;
  final Widget? head;
  final Widget body;
  final Widget? foot;
  final double maxBodyHeight;
  final EdgeInsetsGeometry bodyPadding;

  @override
  State<TablePopoverSurface> createState() => _TablePopoverSurfaceState();
}

class _TablePopoverSurfaceState extends State<TablePopoverSurface> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = tableResolveStyle(context, widget.style);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final divider = BorderSide(color: style.popoverDivider, width: 1);

    final children = <Widget>[
      if (widget.head != null)
        DecoratedBox(
          decoration: BoxDecoration(border: Border(bottom: divider)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: widget.head,
          ),
        ),
      Flexible(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.maxBodyHeight),
          child: Scrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: widget.bodyPadding,
              child: widget.body,
            ),
          ),
        ),
      ),
      if (widget.foot != null)
        DecoratedBox(
          decoration: BoxDecoration(border: Border(top: divider)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: widget.foot,
          ),
        ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.popoverBorder, width: 1),
        boxShadow: style.popoverShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        // Material sits INSIDE the opaque surface so ink (hover fills,
        // button borders) paints above it.
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: 13,
              height: 1.2,
              letterSpacing: 0,
              color: cs.onSurface,
            ),
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu row (`.cdt-popover-item` / `.cdt-filteropt`).
class TablePopoverItem extends StatefulWidget {
  const TablePopoverItem({
    super.key,
    required this.child,
    this.onTap,
    this.style,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.semanticLabel,
    this.selected,
    this.checked,
    this.disabledCursor = false,
  });

  final Widget child;

  /// Null disables the item (no hover, no tap).
  final VoidCallback? onTap;
  final TableStyleResolved? style;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;

  /// Reported as selected to assistive tech (menu radio-like items).
  final bool? selected;

  /// Reported as checked (checkbox rows).
  final bool? checked;
  final bool disabledCursor;

  @override
  State<TablePopoverItem> createState() => _TablePopoverItemState();
}

class _TablePopoverItemState extends State<TablePopoverItem> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final style = tableResolveStyle(context, widget.style);
    final enabled = widget.onTap != null;
    final ring = _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Semantics(
      container: true,
      button: widget.checked == null,
      enabled: enabled,
      selected: widget.selected,
      checked: widget.checked,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.onTap,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          // Same 2px primary ring as the demo's focus-visible rule (drawn
          // inset: the popover clips anything outside its edge).
          border:
              ring ? Border.all(color: style.focusRingOuter, width: 2) : null,
        ),
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (v) => setState(() => _focused = v),
          borderRadius: BorderRadius.circular(6),
          // Demo hover is a neutral #F3F5F8, not the row-hover tint.
          hoverColor: style.neutralScrim,
          focusColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          mouseCursor: enabled
              ? SystemMouseCursors.click
              : (widget.disabledCursor
                  ? SystemMouseCursors.forbidden
                  : SystemMouseCursors.basic),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}

/// Text link used in popover heads ("Show all").
class TablePopoverLink extends StatelessWidget {
  const TablePopoverLink({
    super.key,
    required this.label,
    required this.onTap,
    this.style,
  });

  final String label;
  final VoidCallback onTap;
  final TableStyleResolved? style;

  @override
  Widget build(BuildContext context) {
    final st = tableResolveStyle(context, style);
    return TableFocusRing(
      style: st,
      radius: 4,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          hoverColor: st.neutralScrim,
          child: Padding(
            // Demo links are bare text (head is 34px incl. border).
            padding: EdgeInsets.zero,
            child: Text(
              label,
              style: TextStyle(
                  fontSize: 11.5, height: 1.2, color: st.primaryColor),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small button (`Clear filter`, confirm Cancel / destructive Confirm).
class TablePopoverButton extends StatefulWidget {
  const TablePopoverButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style,
    this.destructive = false,
    this.autofocus = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    this.radius = 6,
    this.fontSize = 12,
  });

  final String label;
  final VoidCallback onPressed;
  final TableStyleResolved? style;

  /// Filled `ColorScheme.error` button instead of the outlined one.
  final bool destructive;
  final bool autofocus;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double fontSize;

  @override
  State<TablePopoverButton> createState() => _TablePopoverButtonState();
}

class _TablePopoverButtonState extends State<TablePopoverButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final style = tableResolveStyle(context, widget.style);
    final cs = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;
    BoxBorder? border;
    if (widget.destructive) {
      // Demo: fixed critical fill, 1px border of the same colour (so both
      // dialog buttons share one height), hover = brightness(.92).
      final base = style.criticalFallback;
      bg = _hover ? Color.lerp(base, Colors.black, 0.08)! : base;
      fg = cs.onError;
      border = Border.all(color: bg, width: 1);
    } else {
      bg = _hover
          ? Color.alphaBlend(style.neutralScrim, style.surfaceColor)
          : style.surfaceColor;
      fg = cs.onSurface;
      border = Border.all(color: style.popoverBorder, width: 1);
    }
    return TableFocusRing(
      style: style,
      radius: widget.radius,
      child: Semantics(
        button: true,
        child: InkWell(
          autofocus: widget.autofocus,
          onTap: widget.onPressed,
          onHover: (v) => setState(() => _hover = v),
          borderRadius: BorderRadius.circular(widget.radius),
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          mouseCursor: SystemMouseCursors.click,
          child: Ink(
            decoration: BoxDecoration(
              color: bg,
              border: border,
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            padding: widget.padding,
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: widget.fontSize,
                height: 1.2,
                letterSpacing: 0,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
