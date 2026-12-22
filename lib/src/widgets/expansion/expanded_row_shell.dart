import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../theme/table_theme.dart';
import '../../utils/hairline.dart';

/// How the expanded-row panel is laid out.
enum ExpandedRowLayout {
  /// Panel is sticky-left, clamped to the horizontal viewport width.
  stickyViewport,

  /// Panel spans the full scrollable width and scrolls horizontally with the
  /// rows (legacy behaviour, restyled).
  fullWidth,
}

/// Width of the critical accent bar (shared with the row accent stripe).
const double kCdtExpandAccentWidth = 3;

/// Internal (not exported): shell wrapping the caller's `expandedRowBuilder`
/// output. Sticky-left, viewport-clamped, opaque background, top divider,
/// optional accent bar bridging the separator.
///
/// The scrollbar gutter (`--sbw` in the demo) is always 0 in Flutter, do not
/// subtract it.
class CdtExpandedRowShell extends StatefulWidget {
  const CdtExpandedRowShell({
    super.key,
    required this.rowId,
    required this.horizontalController,
    required this.totalRowWidth,
    required this.viewportWidth,
    required this.frozenZoneWidth,
    required this.horizontalInset,
    required this.resolved,
    required this.child,
    this.layout = ExpandedRowLayout.stickyViewport,
    this.accent,
    this.isMobile = false,
    this.revealOnMount = false,
    this.verticalController,
    this.onRevealed,
    this.panelKey,
  });

  final String rowId;

  /// Body horizontal controller (never the header one).
  final ScrollController horizontalController;

  /// `innerTotalWidth` of the body.
  final double totalRowWidth;

  /// Visible horizontal viewport width of the body.
  final double viewportWidth;

  /// Right edge of the last frozen strip (special + frozen). 0 on mobile is
  /// applied internally.
  final double frozenZoneWidth;

  /// Padding of the first data column (aligns panel text with it).
  final double horizontalInset;
  final TableStyleResolved resolved;
  final Widget child;
  final ExpandedRowLayout layout;

  /// Row accent colour; when non-null the panel is tinted and an accent bar is
  /// drawn.
  final Color? accent;
  final bool isMobile;

  /// One-shot: scroll the panel into view (vertical only) after first layout.
  final bool revealOnMount;
  final ScrollController? verticalController;
  final VoidCallback? onRevealed;

  /// Key attached to the fixed-width panel box (tests / geometry).
  final Key? panelKey;

  @override
  State<CdtExpandedRowShell> createState() => _CdtExpandedRowShellState();
}

class _CdtExpandedRowShellState extends State<CdtExpandedRowShell> {
  @override
  void initState() {
    super.initState();
    if (widget.revealOnMount) {
      widget.onRevealed?.call();
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  void _reveal() {
    if (!mounted) return;
    final controller = widget.verticalController;
    final ro = context.findRenderObject();
    if (controller == null || !controller.hasClients) return;
    if (ro == null || !ro.attached || ro is! RenderBox || !ro.hasSize) return;
    final position = controller.position;
    // Vertical position only: Scrollable.ensureVisible would also scroll the
    // horizontal scroller. No scroll-padding needed: header and totals are
    // outside the scrollable.
    position.ensureVisible(
      ro,
      alignment: 0,
      duration: Duration.zero,
      alignmentPolicy: ro.size.height > position.viewportDimension
          ? ScrollPositionAlignmentPolicy.keepVisibleAtStart
          : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = widget.resolved;
    final preset = r.preset;
    final accent = widget.accent;
    final sticky = widget.layout == ExpandedRowLayout.stickyViewport;

    final bg =
        accent == null ? cs.surfaceContainerHighest : r.criticalFlat(accent);

    final v = widget.viewportWidth;
    final fz = (widget.isMobile || !sticky) ? 0.0 : widget.frozenZoneWidth;
    final fzc = sticky ? math.min(fz, math.max(0.0, v - 240)) : 0.0;
    final pw = sticky ? math.max(240.0, v - fzc) : widget.totalRowWidth;
    final padL = widget.isMobile ? 20.0 : widget.horizontalInset;
    const padR = 20.0;
    final contentMax = math.max(0.0, pw - padL - padR);
    final maxLeft = math.max(0.0, widget.totalRowWidth - pw);

    final panel = CdtPixelSnapBox(
      child: SizedBox(
        key: widget.panelKey,
        width: pw,
        child: Padding(
          padding: EdgeInsets.fromLTRB(padL, 14, padR, 16),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: contentMax),
              child: widget.child,
            ),
          ),
        ),
      ),
    );

    final controller = widget.horizontalController;
    double offset() => controller.hasClients ? controller.offset : 0.0;

    Widget body = DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        border: preset.showRowSeparators
            ? Border(
                // The row above already paints its own bottom separator; the
                // panel only closes itself (demo `.cdt-expandrow td`).
                bottom: BorderSide(
                    color: r.separatorColor,
                    width: snapHairline(context, preset.rowSeparatorWidth)))
            : null,
      ),
      child: SizedBox(
        width: widget.totalRowWidth,
        child: sticky
            ? ListenableBuilder(
                listenable: controller,
                child: panel,
                builder: (context, child) => Transform.translate(
                  offset: Offset(math.min(offset() + fzc, maxLeft), 0),
                  child: Align(alignment: Alignment.topLeft, child: child),
                ),
              )
            : Align(alignment: Alignment.topLeft, child: panel),
      ),
    );

    if (accent != null) {
      // Bar starts at y=0 of the row (includes the top divider) so it bridges
      // the separator; it stays at the viewport's left edge while scrolling.
      body = Stack(
        children: [
          body,
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            right: 0,
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final x = sticky
                    ? math.min(
                        offset(),
                        math.max(
                            0.0, widget.totalRowWidth - kCdtExpandAccentWidth))
                    : 0.0;
                return Align(
                  alignment: Alignment.topLeft,
                  child: Transform.translate(
                    offset: Offset(x, 0),
                    child: SizedBox(
                      width: kCdtExpandAccentWidth,
                      child: ColoredBox(color: accent),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    return ClipRect(
      child: Semantics(container: true, label: 'Row details', child: body),
    );
  }
}

/// Rounds the child's height up to a whole pixel (avoids fractional row
/// heights that blur hairline separators).
class CdtPixelSnapBox extends SingleChildRenderObjectWidget {
  const CdtPixelSnapBox({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPixelSnap();
}

class _RenderPixelSnap extends RenderProxyBox {
  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    c.layout(constraints, parentUsesSize: true);
    size =
        constraints.constrain(Size(c.size.width, c.size.height.ceilToDouble()));
  }
}

/// 26x26 chevron toggle for the `_expand` column (rotates 90 degrees when
/// open). Keyboard focusable; Enter/Space activate via InkWell.
class CdtExpandChevron extends StatelessWidget {
  const CdtExpandChevron({
    super.key,
    required this.open,
    required this.onPressed,
    this.hoverColor,
    this.iconColor,
    this.semanticLabel = 'Row details',
  });

  /// Resting chevron colour (demo iconMuted); turns on-surface on hover.
  final Color? iconColor;

  final bool open;
  final VoidCallback? onPressed;

  /// Hover/focus fill; defaults to onSurface @ 5%.
  final Color? hoverColor;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fill = hoverColor ?? cs.onSurface.withValues(alpha: 0.05);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      expanded: open,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onPressed,
      child: SizedBox(
        width: 26,
        height: 26,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            hoverColor: fill,
            focusColor: fill,
            mouseCursor: SystemMouseCursors.click,
            onTap: onPressed,
            child: Center(
              child: AnimatedRotation(
                turns: open ? 0.25 : 0,
                duration:
                    reduce ? Duration.zero : const Duration(milliseconds: 120),
                curve: Curves.ease,
                child: _HoverChevron(
                  base: iconColor ?? const Color(0xFF8A8F98),
                  hover: cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Demo chevron: 14px box, 1.6 stroke polyline (6x10 glyph); colour follows
/// hover like the demo's icon buttons.
class _HoverChevron extends StatefulWidget {
  const _HoverChevron({required this.base, required this.hover});
  final Color base;
  final Color hover;

  @override
  State<_HoverChevron> createState() => _HoverChevronState();
}

class _HoverChevronState extends State<_HoverChevron> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: CustomPaint(
        size: const Size(14, 14),
        painter: _ChevronPainter(_hovered ? widget.hover : widget.base),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  _ChevronPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(5.3, 2.8)
      ..lineTo(9.7, 7)
      ..lineTo(5.3, 11.2);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => old.color != color;
}
