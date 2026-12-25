import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';
import '../../utils/hairline.dart';
import '../popover/table_popover.dart';
import '../states/table_footer_strip.dart';
import '../states/table_skeleton.dart';
import '../toolbar/table_sort_glyph.dart';

/// One "label  value" row of a card.
class CdtCardDetail {
  const CdtCardDetail({required this.label, required this.value});

  final String label;
  final Widget value;
}

/// Stateless row card (mobile card view). Every piece is built by the table
/// and handed in, so this widget only lays things out.
class CdtRowCard extends StatelessWidget {
  const CdtRowCard({
    super.key,
    required this.resolved,
    required this.background,
    required this.selected,
    required this.expanded,
    required this.details,
    required this.moreDetails,
    this.title,
    this.subtitle,
    this.chip,
    this.checkbox,
    this.actionsMenu,
    this.expansion,
    this.accent,
    this.onTap,
    this.onToggleExpanded,
    this.toggleLabel,
  });

  final TableStyleResolved resolved;
  final Color background;
  final bool selected;
  final bool expanded;
  final Widget? title;
  final Widget? subtitle;
  final Widget? chip;
  final Widget? checkbox;
  final Widget? actionsMenu;
  final List<CdtCardDetail> details;
  final List<CdtCardDetail> moreDetails;

  /// Panel built by `expandedRowBuilder` (shown while [expanded]).
  final Widget? expansion;
  final Color? accent;
  final VoidCallback? onTap;

  /// Null hides the toggle.
  final VoidCallback? onToggleExpanded;
  final String? toggleLabel;

  static const double radius = 12;

  Widget _detailRow(BuildContext context, CdtCardDetail d) {
    final muted = TextStyle(
      fontSize: 13,
      height: 1.3,
      color: resolved.onSurfaceMuted,
    );
    // Demo grid `auto 1fr`: the label takes its own width (capped at 45% so a
    // long label ellipsizes), the value fills the rest, right aligned.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.45),
              child: Text(d.label,
                  style: muted, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: d.value),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hairline = snapHairline(context, 0.5);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: selected
          ? BorderSide(color: resolved.primaryColor, width: 1.5)
          : BorderSide(color: resolved.separatorColor, width: hairline),
    );

    final hasTitleBlock = title != null || subtitle != null;
    final top = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (checkbox != null)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: SizedBox(width: 30, height: 30, child: Center(child: checkbox)),
          ),
        Expanded(
          child: hasTitleBlock
              ? Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title != null) title!,
                      if (subtitle != null)
                        Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: subtitle!),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
        if (actionsMenu != null)
          // Min (not fixed) size: `actionWidgets` can be several buttons.
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            child: Center(child: actionsMenu),
          ),
      ],
    );

    final hasDetails = details.isNotEmpty;
    final hasMore = moreDetails.isNotEmpty;
    final hasFooter = chip != null || onToggleExpanded != null;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        top,
        if (hasDetails || (expanded && hasMore))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final d in details) _detailRow(context, d),
                if (expanded)
                  for (final d in moreDetails) _detailRow(context, d),
              ],
            ),
          ),
        if (expanded && expansion != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: resolved.separatorColor, width: hairline)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: expansion,
              ),
            ),
          ),
        if (hasFooter)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: CustomPaint(
              painter: _DashedTopPainter(resolved.separatorColor),
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: chip ?? const SizedBox.shrink(),
                      ),
                    ),
                    if (onToggleExpanded != null)
                      Flexible(
                        child: Semantics(
                          button: true,
                          expanded: expanded,
                          child: InkWell(
                            onTap: onToggleExpanded,
                            borderRadius: BorderRadius.circular(6),
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(minHeight: 32),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  widthFactor: 1,
                                  child: Text(
                                    toggleLabel ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: cs.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      selected: selected,
      container: true,
      child: Material(
        color: background,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InkWell(
              onTap: onTap,
              mouseCursor: onTap == null
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.click,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: AnimatedSize(
                  duration:
                      reduce ? Duration.zero : const Duration(milliseconds: 160),
                  alignment: Alignment.topCenter,
                  curve: Curves.easeOut,
                  child: body,
                ),
              ),
            ),
            if (accent != null)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3,
                child: IgnorePointer(child: ColoredBox(color: accent!)),
              ),
          ],
        ),
      ),
    );
  }
}

/// 1px dashed line above the footer of a card.
class _DashedTopPainter extends CustomPainter {
  _DashedTopPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(0, 0.5)
      ..lineTo(size.width, 0.5);
    for (final PathMetric m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
        d += 7;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedTopPainter old) => old.color != color;
}

/// A sort choice: `key == null` is "Default" (no direction glyph).
class CdtSortOption {
  const CdtSortOption({required this.key, required this.ascending, required this.label});

  final String? key;
  final bool ascending;
  final String label;
}

/// "Sort" row above the cards: optional select-all checkbox, label, and a
/// select-like field that opens the shared popover.
class CdtCardSortBar extends StatelessWidget {
  const CdtCardSortBar({
    super.key,
    required this.resolved,
    required this.controller,
    required this.sortLabel,
    required this.options,
    required this.current,
    required this.isCurrent,
    required this.onSelected,
    this.selectAll,
  });

  final TableStyleResolved resolved;
  final TablePopoverController controller;
  final String sortLabel;
  final List<CdtSortOption> options;
  final CdtSortOption current;
  final bool Function(CdtSortOption option) isCurrent;
  final ValueChanged<CdtSortOption> onSelected;

  /// Leading select-all checkbox (null when selection is off).
  final Widget? selectAll;

  Widget _optionLabel(CdtSortOption o, Color color, ColorScheme cs) {
    return Row(
      children: [
        Flexible(
          child: Text(o.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: color)),
        ),
        if (o.key != null) ...[
          const SizedBox(width: 6),
          TableSortGlyph.sorted(
              ascending: o.ascending, color: resolved.iconMuted, size: 11),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasSort = options.length > 1;
    return Row(
      children: [
        if (selectAll != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, right: 10),
            child: SizedBox(width: 30, height: 30, child: Center(child: selectAll)),
          ),
        if (hasSort) ...[
          Text(sortLabel,
              style: TextStyle(fontSize: 12, color: resolved.onSurfaceMuted)),
          const SizedBox(width: 8),
          Expanded(
            child: TablePopoverTrigger(
              controller: controller,
              id: 'cardsort',
              minWidth: 200,
              semanticLabel: sortLabel,
              popoverBuilder: (_) => TablePopoverSurface(
                style: resolved,
                body: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final o in options)
                      Builder(builder: (ictx) => TablePopoverItem(
                        key: ValueKey('cdt_sort_${o.key}_${o.ascending}'),
                        style: resolved,
                        selected: isCurrent(o),
                        onTap: () {
                          TablePopoverScope.close(ictx);
                          onSelected(o);
                        },
                        child: Row(
                          children: [
                            Expanded(child: _optionLabel(o, cs.onSurface, cs)),
                            if (isCurrent(o))
                              Icon(Icons.check, size: 16, color: cs.primary),
                          ],
                        ),
                      )),
                  ],
                ),
              ),
              builder: (ctx, isOpen, toggle, focusNode) => Semantics(
                button: true,
                expanded: isOpen,
                label: sortLabel,
                value: current.label,
                excludeSemantics: true,
                onTap: toggle,
                child: InkWell(
                  focusNode: focusNode,
                  onTap: toggle,
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.only(left: 10, right: 4),
                    decoration: BoxDecoration(
                      color: resolved.surfaceColor,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                          color: isOpen ? cs.primary : resolved.popoverBorder,
                          width: 1),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: _optionLabel(current, cs.onSurface, cs)),
                        Icon(Icons.arrow_drop_down,
                            size: 20, color: resolved.iconMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ] else
          const Spacer(),
      ],
    );
  }
}

/// Compact "Totals" strip pinned above the pagination (cards have no
/// column-aligned footer row). One line that scrolls sideways, so a table with
/// many totals never eats the list.
class CdtCardTotals extends StatelessWidget {
  const CdtCardTotals({
    super.key,
    required this.resolved,
    required this.label,
    required this.entries,
    required this.valueStyle,
  });

  final TableStyleResolved resolved;
  final String label;

  /// `key` is the column header; an empty key is a plain text entry (the
  /// footer's own "Total (N items)" label).
  final List<MapEntry<String, String>> entries;
  final TextStyle valueStyle;

  @override
  Widget build(BuildContext context) {
    final muted = valueStyle.copyWith(
        color: resolved.iconMuted, fontWeight: FontWeight.w400);
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: CdtFooterStyle.minHeight(resolved)),
      decoration: BoxDecoration(
        color: CdtFooterStyle.background(resolved),
        border: CdtFooterStyle.topBorder(resolved),
      ),
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Text(label,
                style: muted.copyWith(fontWeight: FontWeight.w600),
                maxLines: 1),
            for (final e in entries) ...[
              const SizedBox(width: 18),
              Text.rich(
                TextSpan(children: [
                  if (e.key.isNotEmpty) TextSpan(text: '${e.key}  ', style: muted),
                  TextSpan(text: e.value, style: e.key.isEmpty ? muted : valueStyle),
                ]),
                maxLines: 1,
                softWrap: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shimmering placeholder cards (first load).
class CdtCardSkeleton extends StatelessWidget {
  const CdtCardSkeleton({
    super.key,
    required this.resolved,
    this.count = 4,
  });

  final TableStyleResolved resolved;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: AbsorbPointer(
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth.isFinite ? box.maxWidth : 300.0;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: i == count - 1 ? 0 : 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: resolved.surfaceColor,
                      borderRadius: BorderRadius.circular(CdtRowCard.radius),
                      border: Border.all(color: resolved.separatorColor),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: CdtSkeletonRows(
                        resolved: resolved,
                        rowCount: 3,
                        rowHeight: 28,
                        horizontalPadding: 0,
                        columns: [
                          CdtSkeletonColumn(
                              key: 'card$i', width: (w - 26).clamp(60.0, 600.0)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}
