import 'package:flutter/material.dart';

import 'table_column.dart';

/// How [CustomDataTable] renders its rows on narrow widths.
enum MobileLayout {
  /// Always the classic table (the default everywhere).
  table,

  /// Always one card per row.
  cards,

  /// Cards when the table's available width is below the breakpoint
  /// (default 600), otherwise the table.
  auto,
}

/// Role of a column inside a row card. [auto] lets the table decide (see
/// `resolveCardRoles`).
enum CardColumnRole {
  /// Assigned automatically (first column title, second subtitle, status-like
  /// column chip, the rest details).
  auto,

  /// Bold card title (first explicit column wins).
  title,

  /// Small muted line under the title (first explicit column wins).
  subtitle,

  /// The pill shown at the bottom-left of the card (first explicit wins).
  chip,

  /// A label / value row.
  detail,

  /// Never shown on a card (the table still shows it).
  hidden,
}

/// Copy of the card view chrome (English defaults).
class CdtCardLabels {
  const CdtCardLabels({
    this.sort = 'Sort',
    this.sortDefault = 'Default',
    this.showMore,
    this.showLess = 'Show less',
    this.showDetails = 'Show details',
    this.totals = 'Totals',
  });

  final String sort;
  final String sortDefault;

  /// Builds "Show N more". Default `Show $n more`.
  final String Function(int count)? showMore;
  final String showLess;

  /// Toggle label when a card has only expansion content (no extra columns).
  final String showDetails;
  final String totals;

  String showMoreLabel(int count) =>
      showMore != null ? showMore!(count) : 'Show $count more';

  // Value equality (the `showMore` closure is compared by its output) so an
  // app that rebuilds its labels every frame does not re-notify the scope.
  @override
  bool operator ==(Object other) =>
      other is CdtCardLabels &&
      other.sort == sort &&
      other.sortDefault == sortDefault &&
      other.showLess == showLess &&
      other.showDetails == showDetails &&
      other.totals == totals &&
      other.showMoreLabel(2) == showMoreLabel(2);

  @override
  int get hashCode =>
      Object.hash(sort, sortDefault, showLess, showDetails, totals, showMoreLabel(2));
}

/// Everything a custom card needs (see [CustomDataTable.cardBuilder]).
class TableCardInfo {
  const TableCardInfo({
    required this.rowIndex,
    required this.rowData,
    required this.selected,
    required this.onSelectedChanged,
    required this.expanded,
    required this.onToggleExpanded,
    required this.columns,
    this.accent,
    this.actionsMenu,
  });

  /// Index of the row in the currently displayed (filtered / sorted) data.
  final int rowIndex;
  final Map<String, dynamic> rowData;
  final bool selected;

  /// Null when row selection is off.
  final ValueChanged<bool?>? onSelectedChanged;
  final bool expanded;
  final VoidCallback onToggleExpanded;

  /// Row severity colour from `rowAccentBuilder`.
  final Color? accent;

  /// The same three-dot row-actions button the table uses (null when the row
  /// has no actions).
  final Widget? actionsMenu;

  /// Visible data columns in on-screen order.
  final List<TableColumn> columns;
}

typedef TableCardBuilder = Widget Function(
    BuildContext context, TableCardInfo info);

/// App-wide defaults for the mobile card view. Wrap the app (e.g. in
/// `MaterialApp.builder`) once and every [CustomDataTable] below follows it;
/// a table's own `mobileLayout` / `mobileBreakpoint` / `cardLabels` win.
///
/// Without a scope (and without a per-table value) tables stay tables.
class CustomDataTableScope extends InheritedWidget {
  const CustomDataTableScope({
    super.key,
    this.mobileLayout = MobileLayout.table,
    this.mobileBreakpoint = 600,
    this.cardLabels,
    required super.child,
  });

  final MobileLayout mobileLayout;
  final double mobileBreakpoint;
  final CdtCardLabels? cardLabels;

  static CustomDataTableScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CustomDataTableScope>();

  @override
  bool updateShouldNotify(CustomDataTableScope old) =>
      mobileLayout != old.mobileLayout ||
      mobileBreakpoint != old.mobileBreakpoint ||
      cardLabels != old.cardLabels;
}
