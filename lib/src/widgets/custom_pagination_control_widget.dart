import 'package:flutter/material.dart';

import '../models/pagination_per_page_option.dart';
import '../theme/table_theme.dart';

/// Pagination footer: per-page dropdown (left), "Showing x–y of N" (center),
/// pill-style page numbers with ellipsis + prev/next chevrons (right).
class CustomPaginationControlWidget extends StatefulWidget {
  const CustomPaginationControlWidget({
    super.key,
    required this.currentPerPage,
    required this.currentPage,
    required this.lastPage,
    this.perPageOptions = PaginationPerPageOption.defaults,
    this.showPerPageDropdown = true,
    this.labels = PaginationControlLabels.defaults,
    this.onPerPageChanged,
    this.onNext,
    this.onPrev,
    this.totalItems,
    this.rowsOnPage,
    this.style,
  });

  final int currentPerPage;
  final int currentPage;
  final int lastPage;
  final List<PaginationPerPageOption> perPageOptions;
  final bool showPerPageDropdown;
  final PaginationControlLabels labels;
  final ValueChanged<int>? onPerPageChanged;
  final ValueChanged<int>? onNext;
  final ValueChanged<int>? onPrev;

  /// Total row count across all pages — enables "Showing x–y of N".
  final int? totalItems;

  /// Rows on the current page (defaults to [currentPerPage]).
  final int? rowsOnPage;

  /// Resolved table style (hover tint, demo text colours). Optional: without
  /// it the demo defaults are used.
  final TableStyleResolved? style;

  @override
  State<CustomPaginationControlWidget> createState() =>
      _CustomPaginationControlWidgetState();
}

class _CustomPaginationControlWidgetState
    extends State<CustomPaginationControlWidget> {
  PaginationPerPageOption? _selectedOption;

  @override
  void didUpdateWidget(CustomPaginationControlWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentPerPage != widget.currentPerPage ||
        oldWidget.perPageOptions != widget.perPageOptions) {
      _selectedOption = null;
    }
  }

  PaginationPerPageOption _resolveSelectedOption() {
    if (_selectedOption != null &&
        _selectedOption!.value == widget.currentPerPage) {
      return _selectedOption!;
    }
    for (final option in widget.perPageOptions) {
      if (option.value == widget.currentPerPage) {
        return option;
      }
    }
    return PaginationPerPageOption(
      value: widget.currentPerPage,
      label: widget.currentPerPage == 0 ? 'All' : '${widget.currentPerPage}',
    );
  }

  List<PaginationPerPageOption> _dropdownOptions() {
    final selected = _resolveSelectedOption();
    if (widget.perPageOptions.any((o) => o.value == selected.value)) {
      return widget.perPageOptions;
    }
    return [selected, ...widget.perPageOptions];
  }

  bool get _hasPrev => widget.currentPage > 1;

  bool get _hasNext =>
      widget.lastPage > 0 && widget.currentPage < widget.lastPage;

  /// Page numbers to render: 1 … window around current … last.
  /// `null` entries mark ellipsis gaps.
  List<int?> _pageWindow() {
    final last = widget.lastPage;
    final current = widget.currentPage;
    if (last <= 7) {
      return [for (var i = 1; i <= last; i++) i];
    }
    final pages = <int?>[1];
    final start = (current - 1).clamp(2, last - 3);
    final end = (current + 1).clamp(4, last - 1);
    if (start > 2) pages.add(null);
    for (var i = start; i <= end; i++) {
      pages.add(i);
    }
    if (end < last - 1) pages.add(null);
    pages.add(last);
    return pages;
  }

  String? _showingText() {
    final rows = widget.rowsOnPage ?? widget.currentPerPage;
    if (rows <= 0) {
      // Nothing on the page (empty data or a search without results).
      if (widget.rowsOnPage != null || widget.currentPerPage > 0) {
        return 'Showing 0 of 0';
      }
      return null;
    }
    final start = (widget.currentPage - 1) * widget.currentPerPage + 1;
    final end = start + rows - 1;
    final total = widget.totalItems;
    if (total != null && total > 0) {
      return 'Showing $start–${end > total ? total : end} of $total';
    }
    return 'Showing $start–$end';
  }

  void _goTo(int page) {
    if (page == widget.currentPage) return;
    if (page < widget.currentPage) {
      widget.onPrev?.call(page);
    } else {
      widget.onNext?.call(page);
    }
  }

  Widget _pill(
    BuildContext context, {
    Widget? child,
    String? text,
    String? semanticLabel,
    bool active = false,
    VoidCallback? onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    final fg = active
        ? cs.onPrimary
        : (widget.style?.paginationPageColor ?? const Color(0xFF565D68));
    // Demo `--c-hover-bg` (barioo: primaryContainer @ 30%); no ripple, and the
    // active pill does not change on hover.
    final hover = active
        ? Colors.transparent
        : (widget.style?.hoverTint ?? cs.primaryContainer.withValues(alpha: 0.3));
    final pill = Material(
      color: active ? cs.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
          borderRadius: BorderRadius.circular(7),
          hoverColor: hover,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              border: Border.all(color: active ? cs.primary : cs.outlineVariant),
              borderRadius: BorderRadius.circular(7),
            ),
            child: child ??
                Text(
                  text ?? '',
                  style: DefaultTextStyle.of(context).style.copyWith(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                    letterSpacing: 0,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: fg,
                  ),
                ),
          ),
        ),
    );
    final semantic = Semantics(
      container: true,
      button: true,
      selected: active,
      enabled: onTap != null || active,
      label: semanticLabel ?? text,
      onTap: onTap,
      excludeSemantics: true,
      child: pill,
    );
    return onTap == null && !active ? Opacity(opacity: 0.35, child: semantic) : semantic;
  }

  /// Demo prev/next: a text glyph (single angle quote) at 12.5px.
  Widget _glyph(BuildContext context, String g) => Text(g,
      style: TextStyle(
          fontSize: 12.5,
          letterSpacing: 0,
          color: widget.style?.paginationPageColor ?? const Color(0xFF565D68)));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final labelColor = widget.style?.paginationLabelColor ?? const Color(0xFF6B7280);
    final textStyle = DefaultTextStyle.of(context)
        .style
        .copyWith(fontSize: 12, letterSpacing: 0, color: labelColor);
    final showing = _showingText();

    final showPerPage = widget.showPerPageDropdown &&
        widget.onPerPageChanged != null &&
        widget.perPageOptions.isNotEmpty;
    final selectStyle = (theme.textTheme.titleMedium ?? const TextStyle())
        .copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w400,
            letterSpacing: 0,
            color: cs.onSurface);
    // Demo `<select>`: content-sized (min 59x30), padding 0 6, 1px border.
    final select = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 59),
      child: IntrinsicWidth(
        child: SizedBox(
          height: 30,
          child: DropdownButtonFormField<PaginationPerPageOption>(
            key: ValueKey(_resolveSelectedOption().value),
            isExpanded: true,
            style: selectStyle,
            icon: Icon(Icons.keyboard_arrow_down_rounded,
                size: 16, color: cs.onSurface),
            iconSize: 16,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: cs.surface,
              constraints: const BoxConstraints(maxHeight: 30),
              // Net result: 1px border + 6px inset on the text side (the
              // dropdown adds ~3px itself), arrow near the right edge.
              contentPadding: const EdgeInsets.only(left: 3, right: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
            ),
            // No hint: the value is always set, and a hint would widen the
            // content-sized select.
            initialValue: _resolveSelectedOption(),
            items: _dropdownOptions()
                .map(
                  (option) => DropdownMenuItem(
                    value: option,
                    child: Text(
                      option.label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (option) {
              if (option == null) return;
              setState(() => _selectedOption = option);
              widget.onPerPageChanged!(option.value);
            },
          ),
        ),
      ),
    );

    // Demo `.cdt-perpage`: one non-wrapping flex row (gap 9); its text items
    // shrink and wrap in place at very narrow widths.
    final perPageItems = <Widget>[
      if (showPerPage) Flexible(child: Text(widget.labels.showPrefix, style: textStyle)),
      if (showPerPage) select,
      if (showing != null)
        Flexible(
          child: Text(
            showing,
            style: textStyle.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
    ];

    final pager = <Widget>[
      _pill(
        context,
        child: _glyph(context, '\u2039'),
        semanticLabel: widget.labels.previousPage,
        onTap: _hasPrev ? () => _goTo(widget.currentPage - 1) : null,
      ),
      for (final page in _pageWindow())
        page == null
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text('…',
                    style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 0,
                        color: widget.style?.iconFaint ??
                            const Color(0xFF9AA1AC))),
              )
            : _pill(
                context,
                text: '$page',
                active: page == widget.currentPage,
                onTap: () => _goTo(page),
              ),
      _pill(
        context,
        child: _glyph(context, '\u203A'),
        semanticLabel: widget.labels.nextPage,
        onTap: _hasNext ? () => _goTo(widget.currentPage + 1) : null,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW =
              constraints.hasBoundedWidth ? constraints.maxWidth : double.infinity;
          // One Wrap: the info group on the left, the pager on the right when
          // both fit on a line, stacked otherwise (no overflow at any width or
          // text scale; a very long pager scrolls horizontally).
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 14,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < perPageItems.length; i++) ...[
                      if (i > 0) const SizedBox(width: 9),
                      perPageItems[i],
                    ],
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < pager.length; i++) ...[
                        if (i > 0) const SizedBox(width: 3),
                        pager[i],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
