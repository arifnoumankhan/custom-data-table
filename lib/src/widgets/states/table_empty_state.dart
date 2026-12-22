import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../toolbar/table_glyphs.dart';

/// Optional copy overrides for [CdtEmptyState] (English defaults).
class CdtEmptyStateLabels {
  const CdtEmptyStateLabels({
    this.noData = 'No data',
    this.noDataHelper,
    this.noRows = 'No rows to show',
    this.noResultsFor = 'No results for',
    this.searchHelper = 'Check the spelling, or try a broader term.',
    this.searchWithFiltersHelper =
        'No rows match this search with the current filters applied.',
    this.noFilterMatch = 'No rows match your filters',
    this.filterHelper = 'Clear a filter to widen the results.',
    this.clearAction = 'Clear search & filters',
  });

  final String noData;
  final String? noDataHelper;

  /// Lead when rows exist but nothing is searched or filtered (demo
  /// "No rows to show", e.g. an empty page).
  final String noRows;
  final String noResultsFor;
  final String searchHelper;
  final String searchWithFiltersHelper;
  final String noFilterMatch;
  final String filterHelper;
  final String clearAction;
}

/// Default empty state: icon, lead, helper and a "Clear search & filters" link.
class CdtEmptyState extends StatelessWidget {
  const CdtEmptyState({
    super.key,
    this.hasData = false,
    this.searchQuery = '',
    this.hasFilters = false,
    this.onClear,
    this.labels = const CdtEmptyStateLabels(),
    this.iconColor,
  });

  /// True when the unfiltered data set has rows.
  final bool hasData;
  final String searchQuery;
  final bool hasFilters;

  /// Shown only when data exists and a search/filter is active.
  final VoidCallback? onClear;
  final CdtEmptyStateLabels labels;

  /// Inbox icon colour (defaults to the demo's #9AA1AC).
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = searchQuery.trim();
    final hasSearch = q.isNotEmpty;
    final leadStyle = TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.2,
        letterSpacing: 0,
        color: cs.onSurface);
    final subStyle = TextStyle(
        fontSize: 13,
        height: 1.2,
        letterSpacing: 0,
        color: cs.onSurfaceVariant);

    Widget lead;
    String? sub;
    if (!hasData) {
      lead = Text(labels.noData, style: leadStyle, textAlign: TextAlign.center);
      sub = labels.noDataHelper;
    } else if (hasSearch) {
      lead = Text.rich(
        TextSpan(style: leadStyle, children: [
          TextSpan(text: '${labels.noResultsFor} \u201c'),
          TextSpan(
              text: q, style: const TextStyle(fontWeight: FontWeight.w700)),
          const TextSpan(text: '\u201d'),
        ]),
        textAlign: TextAlign.center,
      );
      sub = hasFilters ? labels.searchWithFiltersHelper : labels.searchHelper;
    } else if (hasFilters) {
      lead = Text(labels.noFilterMatch,
          style: leadStyle, textAlign: TextAlign.center);
      sub = labels.filterHelper;
    } else {
      lead = Text(labels.noRows, style: leadStyle, textAlign: TextAlign.center);
      sub = null;
    }
    final showLink = hasData && (hasSearch || hasFilters) && onClear != null;

    return LayoutBuilder(builder: (context, constraints) {
      final maxW = constraints.hasBoundedWidth
          ? math.min(320.0, constraints.maxWidth)
          : 320.0;
      // Demo `.cdt-statebox`: shrink-to-fit (max 320), pinned at the left edge
      // directly under the header, not centred in the body.
      return Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Demo hard-codes #9AA1AC in both modes (iconFaint token).
                TableGlyphIcon(TableGlyph.inbox,
                    size: 26, color: iconColor ?? const Color(0xFF9AA1AC)),
                const SizedBox(height: 10),
                lead,
                if (sub != null) ...[
                  const SizedBox(height: 10),
                  Text(sub, style: subStyle, textAlign: TextAlign.center),
                ],
                if (showLink) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: onClear,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: cs.primary,
                      textStyle: (Theme.of(context).textTheme.labelLarge ??
                              const TextStyle())
                          .copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0),
                      overlayColor: Colors.transparent,
                    ),
                    child: Text(labels.clearAction),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    });
  }
}
