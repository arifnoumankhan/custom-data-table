import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb, mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/mobile_layout.dart';
import '../models/pagination_per_page_option.dart';
import '../models/table_action.dart';
import '../models/table_column.dart';
import '../theme/table_theme.dart';
import '../utils/card_roles.dart';
import '../utils/hairline.dart';
import 'cards/table_card_list.dart';
import 'custom_pagination_control_widget.dart';
import 'expansion/expanded_row_shell.dart';
import 'popover/column_filter_popover.dart';
import 'popover/column_visibility_popover.dart';
import 'popover/export_popover.dart';
import 'popover/row_action_menu.dart';
import 'popover/table_confirm_toast.dart';
import 'popover/table_popover.dart';
import 'states/table_bulk_bar.dart';
import 'states/table_empty_state.dart';
import 'states/table_footer_strip.dart';
import 'states/table_skeleton.dart';
import 'toolbar/table_glyphs.dart';
import 'toolbar/table_icon_button_face.dart';
import 'toolbar/table_sort_glyph.dart';
import 'toolbar/table_toolbar.dart';
import 'toolbar/table_toolbar_search.dart';

export '../theme/table_theme.dart' show TableStylePreset, TableStylePresets, TableSurfaceTone;

typedef _ColumnSplit = ({
  List<TableColumn> special,
  List<TableColumn> frozen,
  List<TableColumn> scrollable,
});

typedef RowColorBuilder = Color Function(BuildContext context, int index);
/// Optional 3px left severity stripe (also tints the row) per data row. Return null → no stripe.
typedef RowAccentBuilder = Color? Function(
  BuildContext context,
  int index,
  Map<String, dynamic> rowData,
);
typedef CellTapCallback = void Function(
    BuildContext context, int rowIndex, int colIndex, dynamic value);
typedef ActionCallback = void Function(
    BuildContext context, int rowIndex, String action, dynamic rowData);

/// A feature-rich, themeable data table widget.
///
/// Supports pagination, multi-column sorting, row selection, frozen columns,
/// inline cell editing, column resizing/reordering, bulk actions, virtual
/// scrolling, conditional row formatting, export hooks, and four built-in style
/// presets (`barioo`, `classic`, `compact`, `refined`).
///
/// ## Minimal usage
/// ```dart
/// CustomDataTable(
///   columns: [
///     TableColumn(key: 'name', header: 'Name'),
///     TableColumn(key: 'email', header: 'Email'),
///   ],
///   data: [
///     {'name': 'Alice', 'email': 'alice@example.com'},
///     {'name': 'Bob',   'email': 'bob@example.com'},
///   ],
///   perPage: 10,
///   currentPage: 1,
///   lastPage: 1,
/// )
/// ```
class CustomDataTable extends StatefulWidget {
  // --- Legacy support (deprecated; use columns/data instead) ---
  final List<String>? headers;
  final List<List<dynamic>>? rows;

  // --- Primary API ---
  final List<TableColumn>? columns;
  final List<Map<String, dynamic>>? data;

  // --- Footer / totals ---
  final List<dynamic>? totalRow;
  /// Preferred footer API: values keyed by [TableColumn.key] (survives column hide/reorder).
  final Map<String, String>? totalRowByColumnKey;
  final bool showSumTotals;

  // --- Text styles ---
  final TextStyle? headerTextStyle;
  final TextStyle? cellTextStyle;
  final TextStyle? totalTextStyle;

  // --- Column widths ---
  final List<double>? columnWidths;
  final double defaultColumnWidth;

  // --- Row coloring ---
  final RowColorBuilder? rowColorBuilder;
  /// 4px left accent stripe (e.g. stock severity). Painted on the leftmost
  /// column section only when frozen/special panes are present.
  final RowAccentBuilder? rowAccentBuilder;

  // --- Pagination ---
  final int perPage;
  final int currentPage;
  final int lastPage;
  final List<PaginationPerPageOption>? perPageOptions;
  final PaginationControlLabels? paginationLabels;
  final bool showPerPageDropdown;
  final void Function(int pageNo)? onNext;
  final void Function(int pageNo)? onPrev;
  final void Function(int perPage)? onPerPageChanged;
  final bool hidePagination;

  // --- Callbacks ---
  final Function(List<Map<String, dynamic>> sortedData)? onDataSorted;
  final CellTapCallback? onCellTap;
  final ActionCallback? onActionTap;

  // --- Actions ---
  final List<TableAction>? actions;
  final List<Widget>? actionWidgets;
  final bool showActions;
  final double actionsColumnWidth;

  // --- Layout ---
  final bool responsive;
  final bool enableHorizontalScroll;
  final EdgeInsets cellPadding;
  final double? maxHeight;
  final bool stickyHeader;

  // --- States ---
  final bool isLoading;
  final Widget? loadingWidget;
  final Widget? emptyStateWidget;

  // --- UX features ---
  final bool showTooltipOnTruncate;
  final bool enableCopyToClipboard;
  final bool showRowNumbers;
  final String rowNumberHeader;

  // --- Row selection ---
  final bool enableRowSelection;
  final bool showSelectAllCheckbox;
  final void Function(List<int> selectedIndices, List<Map<String, dynamic>> selectedData)?
      onRowsSelected;

  // --- Column visibility ---
  final Map<String, bool>? columnVisibility;
  final bool showColumnVisibilityMenu;
  final List<String>? lockedColumns;
  final Map<String, bool>? initialColumnVisibility;
  final void Function(Map<String, bool> visibility)? onColumnVisibilityChanged;
  final IconData? columnVisibilityIcon;
  final String? columnVisibilityTooltip;

  // --- Export column control ---
  final List<String>? exportColumns;
  final List<String>? exportExceptColumns;

  // --- Sorting ---
  final bool enableSorting;
  final bool enableMultiSort;
  final int maxSortColumns;

  // --- Search ---
  final bool showSearch;
  final String? searchHint;
  final Function(String query)? onSearch;
  final Function(String query)? onSearchChanged;
  final Duration searchDebounceDuration;
  final bool isLocalSearch;
  final String searchQuery;

  // --- Filtering ---
  final List<String>? filterableColumns;
  @Deprecated('Use filterableColumns instead.')
  final Map<String, List<dynamic>>? columnFilterOptions;

  // --- Column manipulation ---
  final bool enableColumnResizing;
  final bool enableColumnReordering;
  final Function(List<TableColumn> reorderedColumns)? onColumnsReordered;

  // --- Export ---
  final bool showExportButtons;
  final String? exportFilename;
  final String? title;

  /// When `false`, hides the entire title toolbar (title, style picker, search,
  /// export buttons) regardless of those individual flags.
  final bool showTitleToolbar;

  final Function(List<List<dynamic>> data, List<String> headers)? onExportCsv;
  final Function(List<List<dynamic>> data, List<String> headers)? onExportExcel;
  final Function(List<List<dynamic>> data, List<String> headers, String title)? onExportPdf;
  final Function(List<List<dynamic>> data, List<String> headers, String title)? onPrintPdf;

  // --- Frozen columns ---
  final int? frozenColumnsCount;
  final int? frozenColumnsFromEnd;
  final Set<String>? runtimeFrozenColumns;
  final Function(Set<String> frozenColumnKeys)? onFrozenColumnsChanged;
  final bool enableRuntimeFreeze;

  // --- Row expansion ---
  final Widget Function(BuildContext, int, Map<String, dynamic>)? expandedRowBuilder;

  // --- Conditional formatting ---
  final List<RowFormattingRule>? rowFormattingRules;

  // --- Inline editing ---
  final bool enableInlineEditing;
  final Set<String>? editableColumns;
  final Function(
          BuildContext context, int rowIndex, String columnKey, dynamic oldValue, dynamic newValue)?
      onCellValueChanged;
  final String? Function(BuildContext context, int rowIndex, String columnKey, dynamic value)?
      validateCellValue;

  // --- Bulk actions ---
  final bool showBulkActionsToolbar;
  final List<TableAction>? bulkActions;
  final Function(BuildContext context, String action, List<int> selectedIndices,
      List<Map<String, dynamic>> selectedData)? onBulkActionTap;

  // --- Preferences ---
  final bool saveColumnPreferences;
  final String? preferencesKey;

  // --- Cell formatting ---
  final bool enableCellFormatting;
  final Map<String, CellFormatting>? cellFormatting;
  final Map<String, CellFormatting>? columnFormatting;
  final Function(BuildContext, int, String, dynamic)? onCellFormattingChanged;

  // --- Virtual scrolling ---
  final bool enableVirtualScrolling;
  final double estimatedRowHeight;

  // --- Style presets ---
  final List<TableStylePreset> stylePresets;
  final TableStylePreset? defaultStylePreset;

  /// When true, [defaultStylePreset] always wins: a style saved via the
  /// runtime style picker is ignored on load (design-locked screens).
  final bool forceStylePreset;

  /// Total rows across ALL pages — enables "Showing x–y of N" in the footer.
  final int? totalItems;
  final bool enableStylePicker;
  final ValueChanged<TableStylePreset>? onStylePresetChanged;

  // --- Refined chrome (all optional; defaults reproduce the new look) ---

  /// Search renders as an icon button that expands into the input (default).
  /// `false` keeps an always-visible search field.
  final bool collapsibleSearch;

  /// Tooltip of the collapsed search icon. Default `'Search'`.
  final String? searchToggleTooltip;

  /// Builds the tooltip/semantics label of the search icon while a (trimmed,
  /// non-empty) search is active. Default `Search (filtered by "<q>")`.
  final String Function(String query)? searchActiveLabelBuilder;

  /// Tooltip of the search clear button. Default `'Clear search'`.
  final String? searchClearTooltip;

  /// Tooltip of the export button. Default `'Export (N columns)'`.
  final String? exportTooltip;

  /// Show shimmering skeleton rows while [isLoading] and there are no rows
  /// to show yet (first load / empty data). While rows are already shown
  /// (reload, page change, search) the rows stay visible under a dim
  /// overlay with a spinner, as before. A [loadingWidget] always wins;
  /// `false` always uses the dim spinner overlay.
  final bool skeletonLoading;

  /// Accessibility label of a row's selection checkbox. Default
  /// `'Select row'`.
  final String? selectRowLabel;

  /// Accessibility label of the header "select all" checkbox. Default
  /// `'Select all'`.
  final String? selectAllLabel;

  /// Accessibility label of a row's expand chevron. Default `'Row details'`.
  final String Function(int rowIndex, Map<String, dynamic> rowData)?
      expandChevronLabelBuilder;

  /// How an expanded-row panel is laid out. Default: sticky to the left edge
  /// and clamped to the visible width.
  final ExpandedRowLayout expandedRowLayout;

  /// Copy overrides of the built-in empty state (ignored when
  /// [emptyStateWidget] is given).
  final String? emptyStateTitle;
  final String? emptyStateClearLabel;

  // --- Mobile card view (all optional; default keeps the table) ---

  /// How rows render on narrow widths. `null` follows the nearest
  /// [CustomDataTableScope], and without one the classic table.
  final MobileLayout? mobileLayout;

  /// Width (of this table's own available space) below which
  /// [MobileLayout.auto] switches to cards. `null` follows the scope, then 600.
  final double? mobileBreakpoint;

  /// Copy of the card chrome (Sort, Show N more, ...). `null` follows the
  /// scope, then English.
  final CdtCardLabels? cardLabels;

  /// Replaces the built-in card of every row entirely.
  final TableCardBuilder? cardBuilder;

  /// Detail rows always visible on a card before "Show N more".
  final int cardVisibleDetails;

  /// Fired when a card (or any non-interactive part of it) is tapped. Without
  /// it, a tap fires [onCellTap] for the first clickable column.
  final void Function(BuildContext context, int rowIndex, Map<String, dynamic> rowData)?
      onRowTap;

  const CustomDataTable({
    super.key,
    // Legacy
    this.headers,
    this.rows,
    // Primary
    this.columns,
    this.data,
    // Footer
    this.totalRow,
    this.totalRowByColumnKey,
    this.showSumTotals = false,
    // Styles
    this.headerTextStyle,
    this.cellTextStyle,
    this.totalTextStyle,
    // Widths
    this.columnWidths,
    this.defaultColumnWidth = 160,
    // Colors
    this.rowColorBuilder,
    this.rowAccentBuilder,
    // Pagination
    required this.perPage,
    required this.currentPage,
    required this.lastPage,
    this.perPageOptions,
    this.paginationLabels,
    this.showPerPageDropdown = true,
    this.onNext,
    this.onPrev,
    this.onPerPageChanged,
    this.hidePagination = false,
    // Callbacks
    this.onDataSorted,
    this.onCellTap,
    this.onActionTap,
    // Actions
    this.actions,
    this.actionWidgets,
    this.showActions = false,
    this.actionsColumnWidth = 56,
    // Layout
    this.responsive = true,
    this.enableHorizontalScroll = true,
    this.cellPadding = const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
    this.maxHeight = 400,
    this.stickyHeader = true,
    // States
    this.isLoading = false,
    this.loadingWidget,
    this.emptyStateWidget,
    // UX
    this.showTooltipOnTruncate = false,
    this.enableCopyToClipboard = false,
    this.showRowNumbers = false,
    this.rowNumberHeader = '#',
    // Selection
    this.enableRowSelection = false,
    this.showSelectAllCheckbox = true,
    this.onRowsSelected,
    // Visibility
    this.columnVisibility,
    this.showColumnVisibilityMenu = false,
    this.lockedColumns,
    this.initialColumnVisibility,
    this.onColumnVisibilityChanged,
    this.columnVisibilityIcon,
    this.columnVisibilityTooltip,
    // Export control
    this.exportColumns,
    this.exportExceptColumns,
    // Sorting
    this.enableSorting = true,
    this.enableMultiSort = false,
    this.maxSortColumns = 3,
    // Search
    this.showSearch = true,
    this.searchHint = 'Search...',
    this.onSearch,
    this.onSearchChanged,
    this.searchDebounceDuration = const Duration(milliseconds: 300),
    this.isLocalSearch = false,
    this.searchQuery = '',
    // Filtering
    this.filterableColumns,
    this.columnFilterOptions,
    // Column manipulation
    this.enableColumnResizing = true,
    this.enableColumnReordering = false,
    this.onColumnsReordered,
    // Export
    this.showExportButtons = true,
    this.exportFilename,
    this.title,
    this.showTitleToolbar = true,
    this.onExportCsv,
    this.onExportExcel,
    this.onExportPdf,
    this.onPrintPdf,
    // Frozen
    this.frozenColumnsCount,
    this.frozenColumnsFromEnd,
    this.runtimeFrozenColumns,
    this.onFrozenColumnsChanged,
    this.enableRuntimeFreeze = false,
    // Expansion
    this.expandedRowBuilder,
    // Formatting
    this.rowFormattingRules,
    // Inline editing
    this.enableInlineEditing = false,
    this.editableColumns,
    this.onCellValueChanged,
    this.validateCellValue,
    // Bulk actions
    this.showBulkActionsToolbar = false,
    this.bulkActions,
    this.onBulkActionTap,
    // Preferences
    this.saveColumnPreferences = false,
    this.preferencesKey,
    // Cell formatting
    this.enableCellFormatting = false,
    this.cellFormatting,
    this.columnFormatting,
    this.onCellFormattingChanged,
    // Virtual scrolling
    this.enableVirtualScrolling = false,
    this.estimatedRowHeight = 48.0,
    // Style presets
    this.stylePresets = TableStylePresets.builtIn,
    this.defaultStylePreset,
    this.forceStylePreset = false,
    this.totalItems,
    this.enableStylePicker = true,
    this.onStylePresetChanged,
    // Refined chrome
    this.collapsibleSearch = true,
    this.searchToggleTooltip,
    this.searchActiveLabelBuilder,
    this.searchClearTooltip,
    this.exportTooltip,
    this.skeletonLoading = true,
    this.selectRowLabel,
    this.selectAllLabel,
    this.expandChevronLabelBuilder,
    this.expandedRowLayout = ExpandedRowLayout.stickyViewport,
    this.emptyStateTitle,
    this.emptyStateClearLabel,
    // Mobile card view
    this.mobileLayout,
    this.mobileBreakpoint,
    this.cardLabels,
    this.cardBuilder,
    this.cardVisibleDetails = 3,
    this.onRowTap,
  })  : assert((headers != null && rows != null) || (columns != null && data != null),
            'Either provide headers/rows or columns/data'),
        assert(
            columnWidths == null ||
                (headers != null && columnWidths.length == headers.length) ||
                columns != null,
            'columnWidths length must match headers length when using legacy API');

  @override
  State<CustomDataTable> createState() => _CustomDataTableState();
}

class _CustomDataTableState extends State<CustomDataTable> {
  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  late List<double> resolvedWidths;
  late double totalTableWidth;
  late List<TableColumn> _columns;
  late List<Map<String, dynamic>> _data;
  late List<Map<String, dynamic>> _displayData;
  late List<Map<String, dynamic>> _filteredData;

  String _searchQuery = '';
  final Map<String, dynamic> _columnFilters = {};
  final Map<String, List<dynamic>> _generatedFilterOptions = {};
  Map<String, double> _resizedWidths = {};
  /// Expanded rows keyed by [_rowId] so they survive re-sorting / paging.
  final Set<String> _expandedRowIds = {};
  String? _revealRowId;
  final TablePopoverController _popover = TablePopoverController();
  String _lastEmittedSearch = '';
  double? _resizeStartBonus;
  String? _resizingColumnKey;
  String? _draggingColumnKey;
  final ValueNotifier<bool> _bodyScrolled = ValueNotifier<bool>(false);
  double? _resizeStartX;
  double? _resizeStartWidth;

  Timer? _searchDebounceTimer;
  List<int> _columnOrder = [];

  int? _sortColIndex;
  bool _sortAsc = true;
  String? _sortColumnKey;
  final List<SortConfig> _sortConfigs = [];
  Set<int> _selectedRows = {};
  Set<String> _runtimeFrozenColumns = {};
  // ignore: unused_field
  Map<String, dynamic>? _loadedPreferences;

  String? _editingCellKey;
  TextEditingController? _editingController;
  FocusNode? _editingFocusNode;

  late TableStylePreset _stylePreset;
  TableStyleResolved? _resolvedStyle;

  late ScrollController _horizontalScrollController;
  late ScrollController _verticalScrollController;
  // Own controller for the card list so a table <-> cards switch never has
  // two scroll positions on one controller.
  final ScrollController _cardScrollController = ScrollController();
  ScrollController? _headerHorizontalScrollController;
  ScrollController? _footerHorizontalScrollController;
  bool _isSyncingScroll = false;
  late TextEditingController _searchController;

  // Column visibility state
  Map<String, bool> _internalColumnVisibility = {};
  Timer? _columnVisibilitySaveTimer;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    
    // Validate column visibility menu requirements
    if (widget.showColumnVisibilityMenu) {
      assert(
        widget.preferencesKey != null,
        'showColumnVisibilityMenu requires preferencesKey to be set for persistence',
      );
    }
    
    _searchController = TextEditingController(text: widget.searchQuery);
    _lastEmittedSearch = widget.searchQuery.trim();
    _stylePreset = widget.defaultStylePreset ?? TableStylePresets.barioo;
    _initializeData();
    _columnOrder = List.generate(_columns.length, (i) => i);
    resolvedWidths = _columns.map((col) => col.width ?? widget.defaultColumnWidth).toList();
    totalTableWidth = resolvedWidths.fold<double>(0.0, (s, w) => s + w);
    _runtimeFrozenColumns = Set<String>.from(widget.runtimeFrozenColumns ?? {});

    if (widget.saveColumnPreferences && widget.preferencesKey != null) {
      _loadPreferencesFromStorage();
    }
    _loadColumnVisibility();
    _generateFilterOptions();

    _horizontalScrollController = ScrollController();
    _verticalScrollController = ScrollController()..addListener(_onBodyVScroll);
    _headerHorizontalScrollController = ScrollController();
    if (_hasFooterContent) {
      _footerHorizontalScrollController = ScrollController();
    }
    _setupScrollSync();
  }

  @override
  void didUpdateWidget(covariant CustomDataTable oldWidget) {
    super.didUpdateWidget(oldWidget);

    // The parent echoes the trimmed query back; never rewrite what the user
    // typed when only surrounding whitespace differs (blur cleans it up).
    if (oldWidget.searchQuery != widget.searchQuery &&
        _searchController.text.trim() != widget.searchQuery.trim()) {
      _searchController.text = widget.searchQuery;
    }
    if (oldWidget.searchQuery != widget.searchQuery) {
      _lastEmittedSearch = widget.searchQuery.trim();
    }
    if (oldWidget.columnVisibility != widget.columnVisibility) {
      _popover.markDirty();
    }

    // Footer controller management
    final hasFooter = _hasFooterContent;
    final hadFooter = _footerHorizontalScrollController != null;
    if (hasFooter && !hadFooter) {
      _footerHorizontalScrollController = ScrollController();
      _setupScrollSync();
    } else if (!hasFooter && hadFooter) {
      _horizontalScrollController.removeListener(_syncBodyToFooter);
      _footerHorizontalScrollController!.removeListener(_syncFooterToBody);
      _footerHorizontalScrollController!.dispose();
      _footerHorizontalScrollController = null;
    }

    bool dataChanged = false;
    if (widget.columns != oldWidget.columns ||
        !_sameDataPayload(widget.data, oldWidget.data) ||
        !_sameDataPayloadLegacy(widget.rows, oldWidget.rows) ||
        widget.headers != oldWidget.headers ||
        widget.showActions != oldWidget.showActions ||
        widget.actions != oldWidget.actions ||
        widget.actionWidgets != oldWidget.actionWidgets) {
      _initializeData();
      dataChanged = true;
      _columnOrder = List.generate(_columns.length, (i) => i);
      if (widget.enableRowSelection) {
        _selectedRows.clear();
        _notifySelectionChanged();
      }
    }

    if (widget.runtimeFrozenColumns != oldWidget.runtimeFrozenColumns) {
      _runtimeFrozenColumns = Set<String>.from(widget.runtimeFrozenColumns ?? {});
    }

    if (widget.saveColumnPreferences &&
        widget.preferencesKey != null &&
        widget.preferencesKey != oldWidget.preferencesKey) {
      _loadPreferencesFromStorage();
      resolvedWidths = _resolveColumnWidths(context);
      totalTableWidth = resolvedWidths.fold<double>(0.0, (s, w) => s + w);
    }

    if (dataChanged || oldWidget.columnWidths != widget.columnWidths) {
      resolvedWidths = _resolveColumnWidths(context);
      totalTableWidth = resolvedWidths.fold<double>(0.0, (s, w) => s + w);
    }

    if (dataChanged) {
      // Keep expansion of rows that still exist; drop stale ids.
      if (_expandedRowIds.isNotEmpty) {
        final live = _data.map(_rowId).toSet();
        _expandedRowIds.removeWhere((id) => !live.contains(id));
      }
      _generateFilterOptions();
      _applyFilters();
      if (_sortColumnKey != null || _sortConfigs.isNotEmpty) {
        _sortData();
      }
    }
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    if (_headerHorizontalScrollController != null) {
      _horizontalScrollController.removeListener(_syncBodyToHeader);
      _headerHorizontalScrollController!.removeListener(_syncHeaderToBody);
    }
    if (_footerHorizontalScrollController != null) {
      _horizontalScrollController.removeListener(_syncBodyToFooter);
      _footerHorizontalScrollController!.removeListener(_syncFooterToBody);
    }
    _horizontalScrollController.dispose();
    _verticalScrollController.removeListener(_onBodyVScroll);
    _verticalScrollController.dispose();
    _cardScrollController.dispose();
    _bodyScrolled.dispose();
    _headerHorizontalScrollController?.dispose();
    _footerHorizontalScrollController?.dispose();
    _editingController?.dispose();
    _editingFocusNode?.dispose();
    _searchController.dispose();
    _popover.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Data init helpers
  // ---------------------------------------------------------------------------

  bool get _hasFooterContent =>
      widget.totalRow != null ||
      (widget.totalRowByColumnKey != null && widget.totalRowByColumnKey!.isNotEmpty) ||
      widget.showSumTotals;

  void _initializeData() {
    if (widget.columns != null && widget.data != null) {
      _columns = List.from(widget.columns!);
      _data = List.from(widget.data!);
    } else if (widget.headers != null && widget.rows != null) {
      _columns = widget.headers!.asMap().entries.map((entry) {
        final index = entry.key;
        return TableColumn(
          key: 'col_$index',
          header: entry.value,
          width: widget.columnWidths != null && index < widget.columnWidths!.length
              ? widget.columnWidths![index]
              : null,
        );
      }).toList();
      _data = widget.rows!.map((row) {
        final Map<String, dynamic> m = {};
        for (int i = 0; i < row.length && i < _columns.length; i++) {
          m[_columns[i].key] = row[i];
        }
        return m;
      }).toList();
    } else {
      _columns = [];
      _data = [];
    }

    _displayData = List.from(_data);
    _filteredData = List.from(_data);

    if (widget.expandedRowBuilder != null) {
      _columns.insert(0, const TableColumn(key: '_expand', header: '', width: 36, sortable: false));
    }
    if (widget.showRowNumbers) {
      _columns.insert(
          0,
          TableColumn(
              key: '_rowNumber',
              header: widget.rowNumberHeader,
              width: 48,
              sortable: false,
              alignment: TextAlign.center));
    }
    if (widget.enableRowSelection) {
      final insertIndex = widget.showRowNumbers ? 1 : 0;
      _columns.insert(
          insertIndex, const TableColumn(key: '_checkbox', header: '', width: 40, sortable: false));
    }
    if (widget.showActions &&
        ((widget.actions?.isNotEmpty ?? false) || (widget.actionWidgets?.isNotEmpty ?? false))) {
      _columns
          .add(const TableColumn(key: '_actions', header: '', width: null, sortable: false));
    }
  }

  bool _sameDataPayload(List<Map<String, dynamic>>? a, List<Map<String, dynamic>>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return a == null && b == null;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!mapEquals(a[i], b[i])) return false;
    }
    return true;
  }

  bool _sameDataPayloadLegacy(List<List<dynamic>>? a, List<List<dynamic>>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return a == null && b == null;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final ra = a[i];
      final rb = b[i];
      if (ra.length != rb.length) return false;
      for (var j = 0; j < ra.length; j++) {
        if (ra[j] != rb[j]) return false;
      }
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Scroll sync
  // ---------------------------------------------------------------------------

  void _setupScrollSync() {
    _horizontalScrollController.removeListener(_syncBodyToHeader);
    _headerHorizontalScrollController?.removeListener(_syncHeaderToBody);
    _horizontalScrollController.removeListener(_syncBodyToFooter);
    _footerHorizontalScrollController?.removeListener(_syncFooterToBody);

    if (_headerHorizontalScrollController != null) {
      _horizontalScrollController.addListener(_syncBodyToHeader);
      _headerHorizontalScrollController!.addListener(_syncHeaderToBody);
    }
    if (_footerHorizontalScrollController != null) {
      _horizontalScrollController.addListener(_syncBodyToFooter);
      _footerHorizontalScrollController!.addListener(_syncFooterToBody);
    }
  }

  void _onBodyVScroll() {
    if (!_verticalScrollController.hasClients) return;
    final scrolled = _verticalScrollController.offset > 0;
    if (_bodyScrolled.value != scrolled) _bodyScrolled.value = scrolled;
  }

  void _syncBodyToHeader() {
    if (_isSyncingScroll) return;
    final hsc = _headerHorizontalScrollController;
    if (hsc == null || !hsc.hasClients || !_horizontalScrollController.hasClients) return;
    _isSyncingScroll = true;
    final bodyOff = _horizontalScrollController.offset;
    if ((bodyOff - hsc.offset).abs() > 0.5) hsc.jumpTo(bodyOff);
    _isSyncingScroll = false;
  }

  void _syncHeaderToBody() {
    if (_isSyncingScroll) return;
    final hsc = _headerHorizontalScrollController;
    if (hsc == null || !hsc.hasClients || !_horizontalScrollController.hasClients) return;
    _isSyncingScroll = true;
    final headerOff = hsc.offset;
    if ((headerOff - _horizontalScrollController.offset).abs() > 0.5) {
      _horizontalScrollController.jumpTo(headerOff);
    }
    _isSyncingScroll = false;
  }

  void _syncBodyToFooter() {
    if (_isSyncingScroll) return;
    final fsc = _footerHorizontalScrollController;
    if (fsc == null || !fsc.hasClients || !_horizontalScrollController.hasClients) return;
    _isSyncingScroll = true;
    final bodyOff = _horizontalScrollController.offset;
    if ((bodyOff - fsc.offset).abs() > 0.5) fsc.jumpTo(bodyOff);
    _isSyncingScroll = false;
  }

  void _syncFooterToBody() {
    if (_isSyncingScroll) return;
    final fsc = _footerHorizontalScrollController;
    if (fsc == null || !fsc.hasClients || !_horizontalScrollController.hasClients) return;
    _isSyncingScroll = true;
    final footerOff = fsc.offset;
    if ((footerOff - _horizontalScrollController.offset).abs() > 0.5) {
      _horizontalScrollController.jumpTo(footerOff);
    }
    _isSyncingScroll = false;
  }

  // ---------------------------------------------------------------------------
  // Preferences
  // ---------------------------------------------------------------------------

  Future<void> _loadPreferencesFromStorage() async {
    if (!widget.saveColumnPreferences || widget.preferencesKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(widget.preferencesKey!);
      if (json != null) {
        final map = jsonDecode(json) as Map<String, dynamic>;
        _loadedPreferences = map;
        if (mounted) setState(() => _applyLoadedPreferences(map));
      }
    } catch (_) {}
  }

  void _applyLoadedPreferences(Map<String, dynamic> prefs) {
    if (prefs['widths'] is Map) {
      final w = prefs['widths'] as Map<String, dynamic>;
      _resizedWidths = w.map((k, v) => MapEntry(k, (v as num).toDouble().clamp(50.0, 500.0)));
    }
    if (prefs['order'] is List) {
      final order = (prefs['order'] as List).map((e) => (e as num).toInt()).toList();
      final saved = order.toSet();
      _columnOrder = List<int>.from(order);
      for (int i = 0; i < _columns.length; i++) {
        if (!saved.contains(i)) _columnOrder.add(i);
      }
      if (_columnOrder.length != _columns.length) {
        _columnOrder = List.generate(_columns.length, (i) => i);
      }
    }
    if (prefs['frozenColumns'] is List) {
      _runtimeFrozenColumns = (prefs['frozenColumns'] as List).map((e) => e.toString()).toSet();
    }
    if (!widget.forceStylePreset && prefs['style'] is String) {
      final found = TableStylePresets.findById(prefs['style'] as String);
      if (found != null) _stylePreset = found;
    }
  }

  Future<void> _savePreferences() async {
    if (!widget.saveColumnPreferences || widget.preferencesKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = {
        'widths': _resizedWidths,
        'order': _columnOrder,
        'frozenColumns': _runtimeFrozenColumns.toList(),
        'style': _stylePreset.id,
      };
      await prefs.setString(widget.preferencesKey!, jsonEncode(map));
      _loadedPreferences = map;
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Filter / sort
  // ---------------------------------------------------------------------------

  void _generateFilterOptions() {
    _generatedFilterOptions.clear();
    if (widget.filterableColumns == null) return;
    const special = ['_actions', '_checkbox', '_rowNumber', '_expand'];
    for (final key in widget.filterableColumns!) {
      if (special.contains(key)) continue;
      final vals = _data
          .map((r) => r[key])
          .where((v) => v != null && v.toString().isNotEmpty)
          .toSet()
          .toList();
      vals.sort((a, b) {
        if (a is num && b is num) return a.compareTo(b);
        return a.toString().toLowerCase().compareTo(b.toString().toLowerCase());
      });
      _generatedFilterOptions[key] = vals;
    }
  }

  List<dynamic> _filterOptionsForColumn(String key) {
    // ignore: deprecated_member_use_from_same_package
    if (widget.columnFilterOptions?.containsKey(key) ?? false) {
      // ignore: deprecated_member_use_from_same_package
      return widget.columnFilterOptions![key] ?? [];
    }
    return _generatedFilterOptions[key] ?? [];
  }

  void _applyFilters() {
    _filteredData = List.from(_data);
    final trimmedQuery = _searchQuery.trim();
    if (widget.showSearch && trimmedQuery.isNotEmpty) {
      final q = trimmedQuery.toLowerCase();
      _filteredData = _filteredData
          .where((row) => row.values.any((v) => v?.toString().toLowerCase().contains(q) ?? false))
          .toList();
    }
    if (_columnFilters.isNotEmpty) {
      _filteredData = _filteredData.where((row) {
        for (final e in _columnFilters.entries) {
          if (e.value != null && row[e.key]?.toString() != e.value.toString()) {
            return false;
          }
        }
        return true;
      }).toList();
    }
    _displayData = List.from(_filteredData);
  }

  void _onColumnFilterChanged(String key, dynamic value) {
    _searchDebounceTimer?.cancel();
    setState(() {
      if (value == null) {
        _columnFilters.remove(key);
      } else {
        _columnFilters[key] = value;
      }
    });
    _searchDebounceTimer = Timer(widget.searchDebounceDuration, () {
      if (!mounted) return;
      setState(() {
        _applyFilters();
        if (_sortColumnKey != null || _sortConfigs.isNotEmpty) _sortData();
      });
    });
  }

  /// Receives the RAW text from the toolbar on every edit / clear. The text
  /// is trimmed before emission and emissions that do not change the trimmed
  /// query are skipped.
  void _onSearchChanged(String raw) {
    _searchDebounceTimer?.cancel();
    setState(() {
      _searchQuery = raw;
    });
    final query = raw.trim();
    _searchDebounceTimer = Timer(widget.searchDebounceDuration, () {
      if (!mounted) return;
      if (query == _lastEmittedSearch) return;
      _lastEmittedSearch = query;
      if (widget.isLocalSearch) {
        setState(() {
          _applyFilters();
          if (_sortColumnKey != null || _sortConfigs.isNotEmpty) _sortData();
        });
      }
      widget.onSearch?.call(query);
      widget.onSearchChanged?.call(query);
    });
  }

  void _sortData() {
    if (widget.enableMultiSort && _sortConfigs.isNotEmpty) {
      _displayData.sort((a, b) {
        for (final cfg in _sortConfigs) {
          final cmp = _compareValues(a[cfg.columnKey] ?? '', b[cfg.columnKey] ?? '');
          final result = cfg.ascending ? cmp : -cmp;
          if (result != 0) return result;
        }
        return 0;
      });
    } else if (_sortColumnKey != null) {
      _displayData.sort((a, b) {
        final cmp = _compareValues(a[_sortColumnKey!] ?? '', b[_sortColumnKey!] ?? '');
        return _sortAsc ? cmp : -cmp;
      });
    }
  }

  int _compareValues(dynamic a, dynamic b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    if (a.runtimeType == b.runtimeType) {
      if (a is DateTime) return a.compareTo(b as DateTime);
      if (a is num) return a.compareTo(b as num);
      if (a is String) return a.toLowerCase().compareTo((b as String).toLowerCase());
    }
    final na = _tryParseNum(a.toString());
    final nb = _tryParseNum(b.toString());
    if (na != null && nb != null) return na.compareTo(nb);
    final da = _tryParseDate(a.toString());
    final db = _tryParseDate(b.toString());
    if (da != null && db != null) return da.compareTo(db);
    return a.toString().toLowerCase().compareTo(b.toString().toLowerCase());
  }

  double? _tryParseNum(String s) {
    var t = s.trim().replaceAll(RegExp(r'[^\d\-,\.]'), '');
    if (t.contains(',') && t.contains('.'))
      t = t.replaceAll(',', '');
    else if (t.contains(',')) t = t.replaceAll(',', '');
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  DateTime? _tryParseDate(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    final iso = DateTime.tryParse(t);
    if (iso != null) return iso;
    try {
      final parts = t.split(' ');
      final datePart = parts[0];
      if (datePart.contains('/')) {
        final dp = datePart.split('/');
        if (dp.length >= 3) {
          final day = int.tryParse(dp[0]);
          final month = int.tryParse(dp[1]);
          final year = int.tryParse(dp[2]);
          if (day != null && month != null && year != null) {
            return DateTime(year, month, day);
          }
        }
      }
    } catch (_) {}
    return null;
  }

  // ---------------------------------------------------------------------------
  // Header tap / sort
  // ---------------------------------------------------------------------------

  void _onHeaderTap(int colIndex) {
    if (!widget.enableSorting) return;
    final col = _columns[colIndex];
    if (!col.sortable) return;

    setState(() {
      if (widget.enableMultiSort) {
        final existing = _sortConfigs.indexWhere((c) => c.columnKey == col.key);
        if (existing >= 0) {
          final e = _sortConfigs[existing];
          if (e.ascending) {
            _sortConfigs[existing] =
                SortConfig(columnKey: col.key, ascending: false, priority: e.priority);
          } else {
            _sortConfigs.removeAt(existing);
            for (int i = 0; i < _sortConfigs.length; i++) {
              _sortConfigs[i] = SortConfig(
                  columnKey: _sortConfigs[i].columnKey,
                  ascending: _sortConfigs[i].ascending,
                  priority: i);
            }
          }
        } else {
          if (_sortConfigs.length >= widget.maxSortColumns) {
            _sortConfigs.removeAt(0);
            for (int i = 0; i < _sortConfigs.length; i++) {
              _sortConfigs[i] = SortConfig(
                  columnKey: _sortConfigs[i].columnKey,
                  ascending: _sortConfigs[i].ascending,
                  priority: i);
            }
          }
          _sortConfigs
              .add(SortConfig(columnKey: col.key, ascending: true, priority: _sortConfigs.length));
        }
        if (_sortConfigs.isNotEmpty) {
          final primary = _sortConfigs.last;
          _sortColIndex = _columns.indexWhere((c) => c.key == primary.columnKey);
          _sortColumnKey = primary.columnKey;
          _sortAsc = primary.ascending;
        } else {
          _sortColIndex = null;
          _sortColumnKey = null;
        }
      } else {
        if (_sortColIndex == colIndex) {
          _sortAsc = !_sortAsc;
        } else {
          _sortColIndex = colIndex;
          _sortColumnKey = col.key;
          _sortAsc = true;
        }
        _sortConfigs.clear();
      }
      _sortData();
      widget.onDataSorted?.call(List.from(_displayData));
    });
  }

  // ---------------------------------------------------------------------------
  // Row selection
  // ---------------------------------------------------------------------------

  void _onRowSelectionChanged(int index, bool? selected) {
    setState(() {
      if (selected == true) {
        _selectedRows.add(index);
      } else {
        _selectedRows.remove(index);
      }
      _notifySelectionChanged();
    });
  }

  void _onSelectAllChanged(bool? selected) {
    setState(() {
      if (selected == true || selected == null) {
        _selectedRows = Set.from(List.generate(_displayData.length, (i) => i));
      } else {
        _selectedRows.clear();
      }
      _notifySelectionChanged();
    });
  }

  void _notifySelectionChanged() {
    final data = _selectedRows.map((i) => _displayData[i]).toList();
    widget.onRowsSelected?.call(_selectedRows.toList(), data);
  }

  // ---------------------------------------------------------------------------
  // Column freeze
  // ---------------------------------------------------------------------------

  void _onColumnFreezeToggled(String key) {
    if (!widget.enableRuntimeFreeze) return;
    setState(() {
      if (_runtimeFrozenColumns.contains(key)) {
        _runtimeFrozenColumns.remove(key);
      } else {
        _runtimeFrozenColumns.add(key);
      }
      widget.onFrozenColumnsChanged?.call(Set.from(_runtimeFrozenColumns));
      _savePreferences();
    });
  }

  // ---------------------------------------------------------------------------
  // Inline editing
  // ---------------------------------------------------------------------------

  bool _isEditable(String key) {
    if (!widget.enableInlineEditing) return false;
    const special = ['_rowNumber', '_checkbox', '_actions', '_expand'];
    if (special.contains(key)) return false;
    return widget.editableColumns == null || widget.editableColumns!.contains(key);
  }

  void _startEditing(int rowIndex, String key, dynamic current) {
    if (!_isEditable(key)) return;
    setState(() {
      _editingCellKey = '${rowIndex}_$key';
      _editingController = TextEditingController(text: current?.toString() ?? '');
      _editingFocusNode = FocusNode()..requestFocus();
      _editingController!.selection =
          TextSelection(baseOffset: 0, extentOffset: _editingController!.text.length);
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingCellKey = null;
      _editingController?.dispose();
      _editingController = null;
      _editingFocusNode?.dispose();
      _editingFocusNode = null;
    });
  }

  void _saveEdit(int rowIndex, String key, dynamic oldValue) {
    if (_editingController == null) return;
    if (_editingCellKey != '${rowIndex}_$key') {
      _cancelEditing();
      return;
    }
    final newValue = _editingController!.text;
    if (widget.validateCellValue != null) {
      final err = widget.validateCellValue!(context, rowIndex, key, newValue);
      if (err != null) {
        showTableToast(context, err);
        return;
      }
    }
    if (rowIndex < _displayData.length) {
      _displayData[rowIndex][key] = newValue;
      final origIdx = _data.indexWhere((r) => r == _displayData[rowIndex]);
      if (origIdx >= 0) _data[origIdx][key] = newValue;
    }
    widget.onCellValueChanged?.call(context, rowIndex, key, oldValue, newValue);
    _cancelEditing();
  }

  // ---------------------------------------------------------------------------
  // Column reorder
  // ---------------------------------------------------------------------------

  void _onColumnReorder(String dragged, String target) {
    if (!widget.enableColumnReordering) return;
    const special = ['_rowNumber', '_checkbox', '_actions', '_expand'];
    if (special.contains(dragged) || special.contains(target)) return;
    setState(() {
      final draggedCol = _columns.firstWhere((c) => c.key == dragged);
      final targetCol = _columns.firstWhere((c) => c.key == target);
      final fromIdx = _columns.indexOf(draggedCol);
      final toIdx = _columns.indexOf(targetCol);
      if (fromIdx == -1 || toIdx == -1) return;
      _columnOrder.remove(fromIdx);
      _columnOrder.insert(toIdx, fromIdx);
      widget.onColumnsReordered?.call(_columnOrder.map((i) => _columns[i]).toList());
      _savePreferences();
    });
  }

  // ---------------------------------------------------------------------------
  // Bulk actions
  // ---------------------------------------------------------------------------

  void _handleBulkAction(BuildContext context, TableAction action) {
    final indices = _selectedRows.toList();
    final data = indices.map((i) => _displayData[i]).toList();
    const destructive = ['delete', 'remove', 'archive', 'deactivate'];
    if (destructive.contains(action.key.toLowerCase())) {
      showTableConfirmDialog(
        context,
        title: action.tooltip,
        message:
            'Are you sure you want to ${action.tooltip.toLowerCase()} ${indices.length} row(s)?',
        confirmLabel: action.tooltip,
        style: _resolvedStyle,
        onConfirm: () => widget.onBulkActionTap?.call(context, action.key, indices, data),
      );
    } else {
      widget.onBulkActionTap?.call(context, action.key, indices, data);
    }
  }

  // ---------------------------------------------------------------------------
  // Export
  // ---------------------------------------------------------------------------

  List<TableColumn> _exportableColumns() {
    // 1. Start with explicit export override or visible columns
    var cols = widget.exportColumns != null
        ? _columns.where((c) => widget.exportColumns!.contains(c.key))
        : _visibleColumns;

    // 2. Remove system columns
    const skip = ['_rowNumber', '_checkbox', '_actions', '_expand'];
    cols = cols.where((c) => !skip.contains(c.key));

    // 3. Apply exclusions
    if (widget.exportExceptColumns != null) {
      cols = cols.where((c) => !widget.exportExceptColumns!.contains(c.key));
    }

    return cols.toList();
  }

  List<String> _exportHeaders() {
    return _exportableColumns().map((c) => c.header).toList();
  }

  List<List<dynamic>> _exportData() {
    final rows = _selectedRows.isNotEmpty
        ? _selectedRows.map((i) => _displayData[i]).toList()
        : _displayData;
    final cols = _exportableColumns();
    return rows.map((row) {
      return cols.map((c) {
        final v = row[c.key];
        return c.valueFormatter != null ? c.valueFormatter!(v) : v?.toString() ?? '';
      }).toList();
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Column visibility
  // ---------------------------------------------------------------------------

  /// Check if column is locked (system col, alwaysVisible, or in lockedColumns).
  bool _isColumnLocked(String key) {
    const systemCols = ['_rowNumber', '_checkbox', '_actions', '_expand'];
    if (systemCols.contains(key)) return true;

    final col = _columns.firstWhere((c) => c.key == key, orElse: () => _columns.first);
    if (col.alwaysVisible) return true;

    if (widget.lockedColumns?.contains(key) ?? false) return true;

    return false;
  }

  /// Columns that can be toggled in visibility menu (excludes locked columns).
  List<TableColumn> get _toggleableColumns {
    return _columns.where((c) => !_isColumnLocked(c.key)).toList();
  }

  /// Effective column visibility map: external control or internal state.
  Map<String, bool> get _effectiveColumnVisibility {
    return widget.columnVisibility ?? _internalColumnVisibility;
  }

  Future<void> _loadColumnVisibility() async {
    // External mode: parent controls visibility, skip loading
    if (widget.columnVisibility != null) return;
    
    // Internal mode: load from SharedPreferences
    if (!widget.showColumnVisibilityMenu) return;
    
    assert(
      widget.preferencesKey != null,
      'showColumnVisibilityMenu requires preferencesKey to be set',
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '${widget.preferencesKey}_column_visibility';
      final json = prefs.getString(key);
      
      if (json != null && json.isNotEmpty) {
        final decoded = jsonDecode(json) as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _internalColumnVisibility = decoded.cast<String, bool>();
          });
        }
      } else if (widget.initialColumnVisibility != null) {
        // First load, use initial visibility
        if (mounted) {
          setState(() {
            _internalColumnVisibility = Map.from(widget.initialColumnVisibility!);
          });
        }
      }
    } catch (e) {
      debugPrint('Failed to load column visibility: $e');
    }
  }

  void _saveColumnVisibility() {
    // External mode: parent owns state, skip saving
    if (widget.columnVisibility != null) return;
    
    if (!widget.showColumnVisibilityMenu) return;
    
    assert(
      widget.preferencesKey != null,
      'showColumnVisibilityMenu requires preferencesKey to be set',
    );

    // Debounce: cancel previous timer, schedule new save
    _columnVisibilitySaveTimer?.cancel();
    _columnVisibilitySaveTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final key = '${widget.preferencesKey}_column_visibility';
        final json = jsonEncode(_internalColumnVisibility);
        await prefs.setString(key, json);
      } catch (e) {
        debugPrint('Failed to save column visibility: $e');
      }
    });
  }

  void _onColumnVisibilityChanged(Map<String, bool> visibility) {
    if (mounted) {
      setState(() {
        if (widget.columnVisibility == null) {
          // Internal mode: update internal state
          _internalColumnVisibility = Map.from(visibility);
          _saveColumnVisibility();
        }
      });
    }
    
    // Fire callback in both modes
    widget.onColumnVisibilityChanged?.call(visibility);
  }

  // ---------------------------------------------------------------------------
  // Visible columns
  // ---------------------------------------------------------------------------

  List<TableColumn> get _visibleColumns {
    List<TableColumn> cols;
    if (widget.enableColumnReordering && _columnOrder.isNotEmpty) {
      cols = _columnOrder.map((i) => _columns[i]).toList();
    } else {
      cols = List.from(_columns);
    }
    
    // Use effective visibility (external or internal)
    final visibility = _effectiveColumnVisibility;
    if (visibility.isEmpty) return cols;
    
    const alwaysVisible = ['_rowNumber', '_checkbox', '_actions', '_expand'];
    return cols.where((c) {
      if (alwaysVisible.contains(c.key)) return true;
      if (_isColumnLocked(c.key)) return true;
      return visibility[c.key] ?? true;
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Width resolution
  // ---------------------------------------------------------------------------

  /// Section insets were replaced by per-cell padding ([_cellPadH]); kept as a
  /// zero getter so DataTable paths and footers stay in sync.
  double get _horizontalMargin => 0.0;

  static const _systemKeys = ['_checkbox', '_rowNumber', '_actions', '_expand'];

  /// Index of [col] among the caller's own columns (`widget.columns` order),
  /// ignoring the system columns (expand, checkbox, row number, actions).
  int _userColumnIndex(TableColumn col) {
    var i = 0;
    for (final c in _columns) {
      if (_systemKeys.contains(c.key)) continue;
      if (identical(c, col) || c.key == col.key) return i;
      i++;
    }
    return -1;
  }

  /// Horizontal padding inside every data cell/header cell. Honours a
  /// non-default [CustomDataTable.cellPadding], otherwise the preset's value.
  double get _padH {
    const def = EdgeInsets.symmetric(vertical: 8, horizontal: 8);
    final p = widget.cellPadding;
    if (p != def) return (p.left + p.right) / 2;
    return _stylePreset.cellHorizontalPadding;
  }

  /// Cell padding for [col]: system columns are padded 0 and centred.
  double _cellPadH(TableColumn col) => _systemKeys.contains(col.key) ? 0.0 : _padH;

  /// Extra width per data column when the table is narrower than its
  /// viewport — kills the phantom horizontal scrollbar on wide screens.
  double _stretchBonus = 0;

  /// Demo: 14px cell padding (+4px checkbox margin), left aligned.
  static const double _kRowNumberInset = 14;
  static const double _kCheckboxInset = 18;

  static const _stretchSkipKeys = ['_checkbox', '_rowNumber', '_actions', '_expand'];

  double _layoutWidth(TableColumn col) {
    final idx = _columns.indexOf(col);
    final w = idx < resolvedWidths.length ? resolvedWidths[idx] : widget.defaultColumnWidth;
    final bonus = _stretchSkipKeys.contains(col.key) ? 0.0 : _stretchBonus;
    // Declared widths are the content width; the cell shell adds padH on each
    // side so existing layouts do not lose text area (compromise vs. the
    // demo's border-box columns). System columns carry no padding.
    return (w + bonus + 2 * _cellPadH(col)).roundToDouble();
  }

  void _updateStretchBonus(double maxWidth) {
    _stretchBonus = 0;
    if (!maxWidth.isFinite) return;
    final visible = _visibleColumns;
    final base = _totalScrollWidth(visible);
    final dataCols =
        visible.where((c) => !_stretchSkipKeys.contains(c.key)).length;
    if (dataCols == 0 || base >= maxWidth) return;
    _stretchBonus = (maxWidth - base) / dataCols;
  }

  List<double> _resolveColumnWidths(BuildContext context) {
    if (widget.columnWidths != null && widget.headers != null) {
      return List.from(widget.columnWidths!);
    }
    if (widget.columns != null && widget.columnWidths != null && widget.columnWidths!.isNotEmpty) {
      const special = ['_checkbox', '_rowNumber', '_actions', '_expand'];
      int cursor = 0;
      return _columns.map((col) {
        if (special.contains(col.key)) return _specialWidth(col, context);
        if (cursor < widget.columnWidths!.length) {
          return widget.columnWidths![cursor++];
        }
        return col.width ?? widget.defaultColumnWidth;
      }).toList();
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;

    final widths = _columns.map((col) {
      if (col.key == '_actions') return _specialWidth(col, context);
      if (widget.enableColumnResizing && _resizedWidths.containsKey(col.key)) {
        return _resizedWidths[col.key]!.clamp(50.0, 500.0);
      }
      if (col.width != null) return col.width!;
      final base = widget.defaultColumnWidth;
      if (isMobile) return base * 0.75;
      if (isTablet) return base * 0.9;
      return base;
    }).toList();

    final totalWidth = widths.fold<double>(0.0, (s, w) => s + w);
    final available = screenWidth - 100;

    if (!widget.enableHorizontalScroll && totalWidth > available) {
      final scale = available / totalWidth;
      return widths.map((w) => w * scale).toList();
    }
    // Stretch-to-fill for narrower-than-viewport tables is handled by
    // _updateStretchBonus/_layoutWidth using the real LayoutBuilder
    // constraints of this widget's container. Doing it here too (based on
    // MediaQuery's screen width, which can be much wider than the actual
    // container) double-stretches columns — most visible with few columns,
    // where the double-counted leftover space concentrates into just 1-2
    // columns.
    return widths;
  }

  double _specialWidth(TableColumn col, BuildContext context) {
    if (col.key == '_actions') {
      if (widget.actionsColumnWidth > 0) return widget.actionsColumnWidth;
      final w = MediaQuery.of(context).size.width;
      if (w < 768) return 30.0;
      if (w < 1024) return 35.0;
      return 40.0;
    }
    return col.width ?? widget.defaultColumnWidth;
  }

  // ---------------------------------------------------------------------------
  // Frozen split helpers
  // ---------------------------------------------------------------------------

  _ColumnSplit _splitColumns(List<TableColumn> visible) {
    // Display order of system columns: expand, checkbox, row number, actions
    // (the row-action menu stays in the left sticky zone, as in 0.1.x).
    // `_columns` order (and persisted indices) are not touched.
    const specialRank = {'_expand': 0, '_checkbox': 1, '_rowNumber': 2, '_actions': 3};
    final special = <TableColumn>[];
    final data = <TableColumn>[];
    for (final c in visible) {
      if (specialRank.containsKey(c.key)) {
        special.add(c);
      } else {
        data.add(c);
      }
    }
    special.sort((a, b) => specialRank[a.key]!.compareTo(specialRank[b.key]!));

    List<TableColumn> frozen = [];
    List<TableColumn> scrollable = [];

    if (widget.enableRuntimeFreeze && _runtimeFrozenColumns.isNotEmpty) {
      for (final c in data) {
        (_runtimeFrozenColumns.contains(c.key) ? frozen : scrollable).add(c);
      }
      frozen.sort((a, b) => data.indexOf(a).compareTo(data.indexOf(b)));
    } else if (widget.frozenColumnsCount != null && widget.frozenColumnsCount! > 0) {
      final count = widget.frozenColumnsCount!.clamp(0, data.length);
      frozen = data.sublist(0, count);
      scrollable = data.sublist(count);
    } else if (widget.frozenColumnsFromEnd != null && widget.frozenColumnsFromEnd! > 0) {
      final count = widget.frozenColumnsFromEnd!.clamp(0, data.length);
      frozen = data.sublist(data.length - count);
      scrollable = data.sublist(0, data.length - count);
    } else {
      scrollable = data;
    }

    return (special: special, frozen: frozen, scrollable: scrollable);
  }

  double _sumWidths(Iterable<TableColumn> cols) =>
      cols.fold<double>(0.0, (s, c) => s + _layoutWidth(c));

  double _totalScrollWidth(List<TableColumn> visible) {
    // Every region is concatenated without insets, so the total is simply the
    // sum of all visible column widths.
    return _sumWidths(visible);
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    resolvedWidths = _resolveColumnWidths(context);
    totalTableWidth = resolvedWidths.fold<double>(0.0, (s, w) => s + w);

    _resolvedStyle = TableStyleResolved.from(_stylePreset, Theme.of(context).colorScheme);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncBodyToHeader();
      _syncBodyToFooter();
    });

    final preset = _stylePreset;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final baseHeader = tt.titleSmall ?? const TextStyle();
    final baseCell = tt.bodyMedium ?? const TextStyle();

    final headerTextColor = preset.headerSurface == TableSurfaceTone.primary
        ? cs.onPrimary
        : (widget.headerTextStyle?.color ?? cs.onSurface);

    final headerStyle = (widget.headerTextStyle ??
            baseHeader.copyWith(
              fontSize: 13,
              fontWeight: preset.headerFontWeight,
              letterSpacing: preset.headerLetterSpacing,
            ))
        .copyWith(color: headerTextColor);

    final cellStyle = (widget.cellTextStyle ??
            baseCell.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.35,
              letterSpacing: 0,
            ))
        .copyWith(color: widget.cellTextStyle?.color ?? cs.onSurface);

    final totalStyle = CdtFooterStyle.textStyle(
      context,
      callerStyle: widget.totalTextStyle,
      cellFontSize: 13,
    );

    final isMobile = MediaQuery.sizeOf(context).width < 768;
    final resolved = _resolvedStyle!;

    final leftAccentColor =
        preset.containerLeftAccentWidth > 0 ? resolved.containerAccentColor : null;
    // Inner clip radius = outer radius minus the border width, so the clipped
    // content never covers the (uniform, rounded) border stroke.
    final bw = snapHairline(context, preset.outerBorderWidth);
    final r = preset.outerBorderRadius;
    BorderRadius shrink(BorderRadius b) => BorderRadius.only(
          topLeft: _shrinkRadius(b.topLeft, bw),
          topRight: _shrinkRadius(b.topRight, bw),
          bottomLeft: _shrinkRadius(b.bottomLeft, bw),
          bottomRight: _shrinkRadius(b.bottomRight, bw),
        );

    final cardScope = CustomDataTableScope.maybeOf(context);
    return LayoutBuilder(builder: (context, constraints) {
      _updateStretchBonus(constraints.maxWidth - 2 * bw);
      final cards = _cardsActive(cardScope, constraints.maxWidth);
      final parentMaxHeight = constraints.maxHeight.isFinite
          ? constraints.maxHeight
          : MediaQuery.of(context).size.height;
      final reserved = _hasFooterContent ? 140.0 : 80.0;
      final contentHeight = widget.maxHeight != null
          ? math.min(widget.maxHeight!, parentMaxHeight - reserved)
          : math.max(200.0, parentMaxHeight - reserved);

      return DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: r,
          border: Border.all(color: cs.outlineVariant, width: bw),
        ),
        child: Padding(
         padding: EdgeInsets.all(bw),
         child: ClipRRect(
          borderRadius: shrink(r),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ---- Toolbar ----
                  _buildToolbar(context, isMobile),

                  // ---- Bulk actions toolbar ----
                  if (widget.showBulkActionsToolbar &&
                      _selectedRows.isNotEmpty &&
                      (widget.bulkActions?.isNotEmpty ?? false))
                    _buildBulkActionsToolbar(context),

                  // ---- Compact search row (always-visible search on phones) ----
                  if (TableToolbar.searchRowBelowToolbar(
                    showTitleToolbar: widget.showTitleToolbar,
                    showSearch: widget.showSearch,
                    collapsibleSearch: widget.collapsibleSearch,
                    isCompact: isMobile,
                  ))
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TableInlineSearchField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        hintText: widget.searchHint ?? 'Search...',
                        width: null,
                        clearTooltip: widget.searchClearTooltip ?? 'Clear search',
                        hoverTint: _resolvedStyle!.hoverTint,
                      ),
                    ),

                  // ---- Card body (mobile card view) ----
                  if (cards)
                    Expanded(
                      child: ClipRect(
                        child: _buildCardBody(context, cellStyle, cardScope),
                      ),
                    )
                  else
                  // ---- Table body ----
                  Expanded(
                    child: ClipRect(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          LayoutBuilder(
                            builder: (context, box) => _buildScrollableTable(
                              context,
                              box.maxHeight.isFinite
                                  ? math.min(contentHeight, box.maxHeight)
                                  : contentHeight,
                              headerStyle,
                              cellStyle,
                            ),
                          ),
                          if (widget.isLoading &&
                              widget.loadingWidget == null &&
                              widget.skeletonLoading &&
                              _displayData.isEmpty)
                            Positioned(
                              top: preset.headerHeight,
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: _buildSkeleton(context),
                            )
                          else if (widget.isLoading)
                            Positioned.fill(
                              child: _buildOverlay(
                                context,
                                dim: true,
                                child: widget.loadingWidget ?? const CircularProgressIndicator(),
                              ),
                            )
                          else if (_displayData.isEmpty)
                            Positioned(
                              top: preset.headerHeight,
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: _buildOverlay(
                                context,
                                dim: false,
                                alignment: widget.emptyStateWidget != null
                                    ? Alignment.center
                                    : Alignment.topLeft,
                                child: widget.emptyStateWidget ?? _buildDefaultEmpty(context),
                                absorb: widget.emptyStateWidget != null,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // ---- Footer row ----
                  if (cards)
                    _buildCardTotals(context, totalStyle, cardScope)
                  else if (widget.totalRow != null ||
                      (widget.totalRowByColumnKey != null &&
                          widget.totalRowByColumnKey!.isNotEmpty)) ...[
                    _buildTotalRow(context, totalStyle),
                  ] else if (widget.showSumTotals) ...[
                    _buildSumTotalsRow(context, totalStyle),
                  ],

                  // ---- Pagination ----
                  if (widget.perPage > 0 && !widget.hidePagination) _buildPagination(context),
                ],
              ),
              // Optional left accent: overlay inside the clip (no layout shift).
              if (leftAccentColor != null)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: preset.containerLeftAccentWidth,
                  child: IgnorePointer(child: ColoredBox(color: leftAccentColor)),
                ),
            ],
          ),
         ),
        ),
      );
    });
  }

  Radius _shrinkRadius(Radius r, double by) =>
      Radius.elliptical(math.max(0.0, r.x - by), math.max(0.0, r.y - by));

  // ---------------------------------------------------------------------------
  // Toolbar
  // ---------------------------------------------------------------------------

  bool get _hasExport =>
      widget.showExportButtons &&
      (widget.onExportCsv != null ||
          widget.onExportExcel != null ||
          widget.onExportPdf != null ||
          widget.onPrintPdf != null);

  bool get _hasColumnMenu => widget.showColumnVisibilityMenu && _toggleableColumns.isNotEmpty;

  Widget _buildToolbar(BuildContext context, bool isCompact) {
    final hasStyle = widget.enableStylePicker;
    if (!TableToolbar.hasToolbar(
      showTitleToolbar: widget.showTitleToolbar,
      hasTitle: widget.title != null,
      hasStylePicker: hasStyle,
      hasColumnMenu: _hasColumnMenu,
      hasExport: _hasExport,
      showSearch: widget.showSearch,
      collapsibleSearch: widget.collapsibleSearch,
      isCompact: isCompact,
    )) {
      return const SizedBox.shrink();
    }
    final resolved = _resolvedStyle!;
    return TableToolbar(
      title: widget.title,
      showSearch: widget.showSearch,
      searchController: _searchController,
      onSearchChanged: _onSearchChanged,
      searchHint: widget.searchHint ?? 'Search...',
      collapsibleSearch: widget.collapsibleSearch,
      isCompact: isCompact,
      hoverTint: resolved.hoverTint,
      searchToggleTooltip: widget.searchToggleTooltip,
      searchActiveLabelBuilder: widget.searchActiveLabelBuilder,
      searchClearTooltip: widget.searchClearTooltip,
      leadingActions: [
        if (hasStyle)
          TableStylePicker(
            selected: _stylePreset,
            presets: widget.stylePresets,
            onChanged: (p) {
              setState(() => _stylePreset = p);
              widget.onStylePresetChanged?.call(p);
              _savePreferences();
            },
          ),
      ],
      trailingActions: [
        if (_hasColumnMenu) _buildColumnVisibilityMenu(context),
        if (_hasExport) _buildExportMenu(context),
      ],
    );
  }

  Widget _buildColumnVisibilityMenu(BuildContext context) {
    if (!widget.showColumnVisibilityMenu) return const SizedBox.shrink();

    final toggleable = _toggleableColumns;
    if (toggleable.isEmpty) return const SizedBox.shrink();

    // Check if there are any locked data columns
    final lockedDataCols = _columns.where((c) =>
      _isColumnLocked(c.key) &&
      !['_rowNumber', '_checkbox', '_actions', '_expand'].contains(c.key)
    ).toList();
    final hasLockedDataCols = lockedDataCols.isNotEmpty;
    final resolved = _resolvedStyle!;
    final tooltip = widget.columnVisibilityTooltip ?? 'Columns';

    return TablePopoverTrigger(
      controller: _popover,
      id: 'colvis',
      semanticLabel: 'Column visibility',
      popoverBuilder: (_) => ColumnVisibilityPopoverContent(
        columns: [
          for (final c in _toggleableColumns)
            TableColumnVisibilityEntry(key: c.key, header: c.header),
        ],
        // Read fresh state on each (re)build of the popover.
        visibility: _effectiveColumnVisibility,
        hasLockedDataColumns: hasLockedDataCols,
        initialVisibility: widget.initialColumnVisibility,
        style: resolved,
        onChanged: (v) {
          _onColumnVisibilityChanged(v);
          _popover.markDirty();
        },
      ),
      builder: (ctx, isOpen, toggle, focusNode) => TableIconButton(
        icon: widget.columnVisibilityIcon ?? Icons.view_column,
        glyph:
            widget.columnVisibilityIcon == null ? TableGlyph.columns : null,
        tooltip: tooltip,
        expanded: isOpen,
        hoverTint: resolved.hoverTint,
        focusNode: focusNode,
        onPressed: (_) => toggle(),
      ),
    );
  }

  Widget _buildExportMenu(BuildContext context) {
    final kinds = <TableExportKind>[
      if (widget.onExportCsv != null) TableExportKind.csv,
      if (widget.onExportExcel != null) TableExportKind.excel,
      if (widget.onExportPdf != null) TableExportKind.pdf,
      if (widget.onPrintPdf != null) TableExportKind.print,
    ];
    if (kinds.isEmpty) return const SizedBox.shrink();
    final resolved = _resolvedStyle!;

    return TablePopoverTrigger(
      controller: _popover,
      id: 'export',
      semanticLabel: 'Export',
      popoverBuilder: (_) => ExportPopoverContent(
        available: kinds,
        style: resolved,
        onSelected: (kind) {
          final headers = _exportHeaders();
          final data = _exportData();
          final title = widget.exportFilename ?? widget.title ?? 'Export';
          switch (kind) {
            case TableExportKind.csv:
              widget.onExportCsv!(data, headers);
            case TableExportKind.excel:
              widget.onExportExcel!(data, headers);
            case TableExportKind.pdf:
              widget.onExportPdf!(data, headers, title);
            case TableExportKind.print:
              widget.onPrintPdf!(data, headers, title);
          }
        },
      ),
      builder: (ctx, isOpen, toggle, focusNode) => TableIconButton(
        icon: Icons.file_download_outlined,
        glyph: TableGlyph.download,
        tooltip: widget.exportTooltip ?? 'Export (${_exportableColumns().length} columns)',
        semanticLabel: 'Export',
        expanded: isOpen,
        hoverTint: resolved.hoverTint,
        focusNode: focusNode,
        onPressed: (_) => toggle(),
      ),
    );
  }

  Widget _buildBulkActionsToolbar(BuildContext context) {
    final actions = <CdtBulkBarAction>[];
    for (final action in widget.bulkActions!) {
      final show = action.shouldShow == null ||
          _selectedRows.any((i) =>
              i < _displayData.length && (action.shouldShow?.call(_displayData[i]) ?? true));
      if (!show) continue;
      final key = action.key.toLowerCase();
      actions.add(CdtBulkBarAction(
        icon: action.icon,
        label: action.tooltip,
        color: action.color,
        danger: key == 'delete' || key == 'remove',
        onPressed: () => _handleBulkAction(context, action),
      ));
    }
    return CdtBulkBar(
      selectedCount: _selectedRows.length,
      actions: actions,
      resolved: _resolvedStyle!,
      onClear: () {
        setState(() {
          _selectedRows.clear();
          _notifySelectionChanged();
        });
      },
    );
  }

  /// Shimmering placeholder rows (default loading state).
  Widget _buildSkeleton(BuildContext context) {
    final split = _splitColumns(_visibleColumns);
    final cols = <TableColumn>[
      ...split.special,
      ...split.frozen,
      ...split.scrollable,
    ];
    final width = _sumWidths(cols);
    return Semantics(
      label: 'Loading',
      child: AbsorbPointer(
        child: ColoredBox(
          color: _resolvedStyle!.surfaceColor,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: width,
              maxWidth: width,
              minHeight: 0,
              maxHeight: double.infinity,
              child: CdtSkeletonRows(
                resolved: _resolvedStyle!,
                horizontalPadding: _padH,
                rowCount: CdtSkeletonRows.countFor(
                    rows: _displayData.length, perPage: widget.perPage),
                columns: [
                  for (final c in cols)
                    CdtSkeletonColumn(
                      key: c.key,
                      width: _layoutWidth(c),
                      isSystem: _systemKeys.contains(c.key),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlay(BuildContext context,
      {required bool dim,
      required Widget child,
      bool absorb = true,
      Alignment alignment = Alignment.center}) {
    return AbsorbPointer(
      absorbing: absorb,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dim
              ? Theme.of(context).colorScheme.scrim.withValues(alpha: 0.08)
              : Colors.transparent,
        ),
        child: Align(alignment: alignment, child: child),
      ),
    );
  }

  bool get _hasActiveColumnFilters => _columnFilters.values.any((v) => v != null);

  /// Clears the search text and every column filter ("Clear search & filters").
  void _clearSearchAndFilters() {
    _searchDebounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _columnFilters.clear();
      _applyFilters();
      if (_sortColumnKey != null || _sortConfigs.isNotEmpty) _sortData();
    });
    if (_lastEmittedSearch.isNotEmpty) {
      _lastEmittedSearch = '';
      widget.onSearch?.call('');
      widget.onSearchChanged?.call('');
    }
  }

  Widget _buildDefaultEmpty(BuildContext context) {
    final base = CdtEmptyStateLabels(
      noData: widget.emptyStateTitle ?? 'No data',
      clearAction: widget.emptyStateClearLabel ?? 'Clear search & filters',
    );
    return CdtEmptyState(
      hasData: _data.isNotEmpty,
      searchQuery: widget.showSearch ? _searchQuery : '',
      hasFilters: _hasActiveColumnFilters,
      iconColor: _resolvedStyle?.iconFaint,
      labels: base,
      onClear: _clearSearchAndFilters,
    );
  }

  Widget _buildPagination(BuildContext context) {
    return CustomPaginationControlWidget(
      currentPerPage: widget.perPage,
      currentPage: widget.currentPage,
      lastPage: widget.lastPage,
      perPageOptions: widget.perPageOptions ?? PaginationPerPageOption.defaults,
      labels: widget.paginationLabels ?? PaginationControlLabels.defaults,
      showPerPageDropdown: widget.showPerPageDropdown,
      onPerPageChanged: widget.onPerPageChanged,
      onNext: widget.onNext,
      onPrev: widget.onPrev,
      totalItems: widget.totalItems,
      rowsOnPage: _displayData.length,
      style: _resolvedStyle,
    );
  }

  // ---------------------------------------------------------------------------
  // Scrollable table routing
  // ---------------------------------------------------------------------------

  Widget _buildScrollableTable(
      BuildContext context, double contentHeight, TextStyle headerStyle, TextStyle cellStyle) {
    final visible = _visibleColumns;
    final totalWidth = _totalScrollWidth(visible);
    final showScrollbars = _shouldShowScrollbars(context);
    final split = _splitColumns(visible);
    final hasFrozen = split.frozen.isNotEmpty;
    final hasSpecial = split.special.isNotEmpty;

    // The sticky-header path now renders through the same row renderer as the
    // frozen path (a single scrollable strip when nothing is frozen) so rows
    // get hover / selection / critical states and the unified cell shell.
    if (hasFrozen || hasSpecial || widget.stickyHeader) {
      return _buildFrozenTable(
          context, contentHeight, headerStyle, cellStyle, visible, showScrollbars, totalWidth);
    }
    final dt = _buildDataTable(context, headerStyle, cellStyle, visible, false);
    return _wrapWithScrollbars(dt, contentHeight, showScrollbars, totalWidth);
  }

  bool _shouldShowScrollbars(BuildContext context) {
    return kIsWeb ||
        Theme.of(context).platform == TargetPlatform.macOS ||
        Theme.of(context).platform == TargetPlatform.windows ||
        Theme.of(context).platform == TargetPlatform.linux;
  }

  // ---------------------------------------------------------------------------
  // Frozen / sticky table: special + frozen columns pinned left (sticky zone),
  // then scrollable columns. The actions column is part of the zone.
  // ---------------------------------------------------------------------------

  /// Lays out the regions of a row (header, body row, footer) in one Row.
  /// Visually: zone | scrollable. The regions are laid out in paint order
  /// (scrollable, zone) and moved to their visual place with a transform, so
  /// the left zone stays sticky above the scrolling strip and keeps correct
  /// hit testing. Semantics are ordered zone, scrollable.
  Widget _composeRow({
    required ScrollController? controller,
    Widget? zone,
    double zoneW = 0,
    Widget? scrollable,
    double scrollW = 0,
  }) {
    Widget ordered(int rank, Widget w) => Semantics(
          sortKey: OrdinalSortKey(rank.toDouble()),
          explicitChildNodes: true,
          child: w,
        );
    return Row(
      textDirection: TextDirection.ltr,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scrollable != null)
          _StickyRegion(
            controller: null,
            width: scrollW,
            baseDx: zoneW,
            side: _StickySide.none,
            child: ordered(1, scrollable),
          ),
        if (zone != null)
          _StickyRegion(
            controller: controller,
            width: zoneW,
            baseDx: -scrollW,
            side: _StickySide.start,
            child: ordered(0, zone),
          ),
      ],
    );
  }

  /// 1px right edge on the sticky zone (demo `.is-frozen-edge`).
  Widget _withZoneEdge(Widget strip, bool show) {
    if (!show) return strip;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        strip,
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: 1,
          child: IgnorePointer(
            child: ColoredBox(color: Theme.of(context).colorScheme.outlineVariant),
          ),
        ),
      ],
    );
  }

  Widget _buildFrozenTable(
    BuildContext context,
    double contentHeight,
    TextStyle headerStyle,
    TextStyle cellStyle,
    List<TableColumn> visible,
    bool showScrollbars,
    double totalWidth,
  ) {
    return LayoutBuilder(
      builder: (context, box) => _buildFrozenTableIn(context, box.maxWidth, contentHeight,
          headerStyle, cellStyle, visible, showScrollbars, totalWidth),
    );
  }

  Widget _buildFrozenTableIn(
    BuildContext context,
    double viewportWidth,
    double contentHeight,
    TextStyle headerStyle,
    TextStyle cellStyle,
    List<TableColumn> visible,
    bool showScrollbars,
    double totalWidth,
  ) {
    final split = _splitColumns(visible);
    final zoneCols = <TableColumn>[...split.special, ...split.frozen];
    final zoneW = _sumWidths(zoneCols);
    final scrollW = _sumWidths(split.scrollable);
    final innerTotalWidth = zoneW + scrollW;
    final hasRightOfZone = split.scrollable.isNotEmpty;

    final preset = _stylePreset;
    final resolved = _resolvedStyle!;
    final cs = Theme.of(context).colorScheme;
    final headerHeight = preset.headerHeight;
    final headerSide = preset.showHeaderBottomBorder
        ? BorderSide(color: resolved.headerBottomBorderColor, width: preset.headerBottomBorderWidth)
        : BorderSide.none;

    Widget headerStrip(List<TableColumn> cols, double w) {
      return Container(
        width: w,
        height: headerHeight,
        color: resolved.headerOpaque,
        foregroundDecoration: BoxDecoration(border: Border(bottom: headerSide)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final c in cols) _buildHeaderCell(context, c, headerStyle)],
        ),
      );
    }

    final headerRow = _composeRow(
      controller: _headerHorizontalScrollController,
      zone: zoneCols.isEmpty
          ? null
          : _withZoneEdge(headerStrip(zoneCols, zoneW), hasRightOfZone),
      zoneW: zoneW,
      scrollable:
          split.scrollable.isEmpty ? null : headerStrip(split.scrollable, scrollW),
      scrollW: scrollW,
    );

    final body = _buildSyncedBody(
        context, cellStyle, split, zoneW, scrollW, innerTotalWidth, viewportWidth);

    final table = Column(children: [
      // Pinned header
      _suppressScrollbar(
        context,
        SingleChildScrollView(
          controller: _headerHorizontalScrollController,
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: innerTotalWidth, height: headerHeight, child: headerRow),
        ),
      ),
      // Body
      Expanded(
        child: showScrollbars
            ? _themedScrollbar(
                context,
                controller: _horizontalScrollController,
                axis: Axis.horizontal,
                child: _suppressScrollbar(
                  context,
                  SingleChildScrollView(
                    controller: _horizontalScrollController,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: innerTotalWidth,
                      child: _themedScrollbar(
                        context,
                        controller: _verticalScrollController,
                        axis: Axis.vertical,
                        child: SizedBox(height: contentHeight - headerHeight, child: body),
                      ),
                    ),
                  ),
                ),
              )
            : _suppressScrollbar(
                context,
                SingleChildScrollView(
                  controller: _horizontalScrollController,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: innerTotalWidth,
                    child: SizedBox(height: contentHeight - headerHeight, child: body),
                  ),
                ),
              ),
      ),
    ]);

    return Stack(
      fit: StackFit.expand,
      children: [
        table,
        // Header shadow while the body is scrolled (demo `.is-scrolled`).
        Positioned(
          top: headerHeight,
          left: 0,
          right: 0,
          height: 7,
          child: IgnorePointer(
            child: ValueListenableBuilder<bool>(
              valueListenable: _bodyScrolled,
              builder: (_, scrolled, __) => AnimatedOpacity(
                opacity: scrolled ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.ease,
                // Demo: 1px outlineVariant line, then a faint (~5%) falloff.
                child: Column(children: [
                  SizedBox(height: 1, child: ColoredBox(color: cs.outlineVariant)),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            cs.shadow.withValues(alpha: 0.05),
                            cs.shadow.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSyncedBody(
    BuildContext context,
    TextStyle cellStyle,
    _ColumnSplit split,
    double zoneW,
    double scrollW,
    double totalRowWidth,
    double viewportWidth,
  ) {
    final preset = _stylePreset;
    final resolved = _resolvedStyle!;
    final zoneCols = <TableColumn>[...split.special, ...split.frozen];
    final hasRightOfZone = split.scrollable.isNotEmpty;

    return ListView.builder(
      controller: _verticalScrollController,
      itemCount: _displayData.length,
      itemBuilder: (context, index) {
        if (index >= _displayData.length) return const SizedBox.shrink();
        final rowData = _displayData[index];
        final rule = _matchFormattingRule(rowData, index);
        final style = _effectiveCellStyle(cellStyle, rule);
        final accent = widget.rowAccentBuilder?.call(context, index, rowData);
        final selected = _selectedRows.contains(index);
        final rowId = _rowId(rowData);

        // Separator is painted as a foreground overlay so row height math
        // stays exactly `rowHeight`.
        final foreground = preset.showRowSeparators
            ? BoxDecoration(
                border: Border(
                  top: (index == 0 && preset.separatorOnFirstRow)
                      ? BorderSide(
                          color: resolved.separatorColor, width: snapHairline(context, preset.rowSeparatorWidth))
                      : BorderSide.none,
                  bottom: BorderSide(
                      color: resolved.separatorColor, width: snapHairline(context, preset.rowSeparatorWidth)),
                ),
              )
            : null;

        Widget buildMain(bool hovered) {
          final bg = _rowBackground(context, index, rule,
              selected: selected, hovered: hovered, accent: accent);

          Widget strip(List<TableColumn> cols, double w) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.ease,
              width: w,
              color: bg,
              foregroundDecoration: foreground,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (final col in cols)
                    _buildCellChild(context, col, rowData, index, style,
                        rule: rule, rowHovered: hovered),
                ],
              ),
            );
          }

          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: preset.rowHeight),
            child: IntrinsicHeight(
              child: _composeRow(
                controller: _horizontalScrollController,
                zone: zoneCols.isEmpty
                    ? null
                    : _withZoneEdge(strip(zoneCols, zoneW), hasRightOfZone),
                zoneW: zoneW,
                scrollable:
                    split.scrollable.isEmpty ? null : strip(split.scrollable, scrollW),
                scrollW: scrollW,
              ),
            ),
          );
        }

        Widget? expandedPanel;
        if (widget.expandedRowBuilder != null && _expandedRowIds.contains(rowId)) {
          expandedPanel = CdtExpandedRowShell(
            key: ValueKey('exp_$rowId'),
            rowId: rowId,
            horizontalController: _horizontalScrollController,
            totalRowWidth: totalRowWidth,
            viewportWidth: viewportWidth,
            frozenZoneWidth: zoneW,
            horizontalInset: _padH,
            resolved: resolved,
            layout: widget.expandedRowLayout,
            accent: accent,
            isMobile: MediaQuery.sizeOf(context).width < 768,
            revealOnMount: _revealRowId == rowId,
            verticalController: _verticalScrollController,
            onRevealed: () => _revealRowId = null,
            child: widget.expandedRowBuilder!(context, index, rowData),
          );
        }

        final group = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              selected: selected,
              child: _HoverBuilder(builder: (ctx, hovered) => buildMain(hovered)),
            ),
            if (expandedPanel != null) expandedPanel,
          ],
        );

        if (accent == null) return group;
        // 3px severity bar: overlay (no layout shift), pinned with the sticky
        // zone and spanning the expanded panel as well.
        return Stack(
          clipBehavior: Clip.none,
          children: [
            group,
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3,
              child: IgnorePointer(
                child: _StickyZone(
                  controller: _horizontalScrollController,
                  zoneWidth: zoneW,
                  child: ColoredBox(color: accent),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Opaque row background. Precedence (demo `rowBgVar` + hover): selected >
  /// critical (accent) > consumer colour > hover > stripe > surface.
  Color _rowBackground(
    BuildContext context,
    int index,
    RowFormattingRule? rule, {
    required bool selected,
    required bool hovered,
    Color? accent,
  }) {
    final r = _resolvedStyle!;
    final surface = r.surfaceColor;
    Color? base = rule?.backgroundColor;
    base ??= widget.rowColorBuilder?.call(context, index);
    final flatBase = base == null ? null : Color.alphaBlend(base, surface);

    if (selected) {
      if (hovered) return r.hoverOnSelectionOpaque;
      final tint = r.selectionBackgroundColor;
      if (flatBase != null && tint != null) return Color.alphaBlend(tint, flatBase);
      return r.selectionOpaque;
    }
    if (accent != null) {
      return hovered ? r.criticalHoverFlat(accent) : r.criticalFlat(accent);
    }
    if (flatBase != null) {
      return hovered ? Color.alphaBlend(r.hoverTint, flatBase) : flatBase;
    }
    if (hovered) return r.hoverOpaque;
    if (_stylePreset.stripedRows && index.isOdd) return r.stripeOpaque;
    return surface;
  }

  // ---------------------------------------------------------------------------
  // DataTable helpers
  // ---------------------------------------------------------------------------

  Widget _wrapWithScrollbars(DataTable dt, double contentHeight, bool showScrollbars,
      [double? width]) {
    final w = width ?? totalTableWidth;
    if (!showScrollbars) {
      return SingleChildScrollView(
        controller: _horizontalScrollController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: w, child: dt),
      );
    }
    return _themedScrollbar(
      context,
      controller: _horizontalScrollController,
      axis: Axis.horizontal,
      child: _suppressScrollbar(
        context,
        SingleChildScrollView(
          controller: _horizontalScrollController,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: w,
            child: _themedScrollbar(
              context,
              controller: _verticalScrollController,
              axis: Axis.vertical,
              child: SizedBox(
                height: contentHeight,
                child: _suppressScrollbar(
                  context,
                  SingleChildScrollView(
                    controller: _verticalScrollController,
                    scrollDirection: Axis.vertical,
                    child: SizedBox(width: w, child: dt),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  DataTable _buildDataTable(
    BuildContext context,
    TextStyle headerStyle,
    TextStyle cellStyle,
    List<TableColumn> cols,
    bool isFrozen,
  ) {
    final preset = _stylePreset;
    final resolved = _resolvedStyle!;
    final headerBg = resolved.headerOpaque;

    return DataTable(
      headingRowHeight: preset.headerHeight,
      dataRowMinHeight: preset.rowHeight,
      dataRowMaxHeight: double.infinity,
      headingRowColor: WidgetStateProperty.all(headerBg),
      dataRowColor: WidgetStateProperty.resolveWith((_) => null),
      border: TableBorder(
        bottom: preset.showHeaderBottomBorder
            ? BorderSide(
                color: resolved.headerBottomBorderColor, width: preset.headerBottomBorderWidth)
            : BorderSide.none,
        right: isFrozen
            ? BorderSide(color: resolved.separatorColor, width: snapHairline(context, preset.rowSeparatorWidth))
            : BorderSide.none,
      ),
      columnSpacing: 0,
      horizontalMargin: _horizontalMargin,
      columns: cols.map((c) => _buildDataColumn(context, c, headerStyle)).toList(),
      rows: _buildRows(context, cols, cellStyle, isFrozen, paintLeadingAccent: true),
    );
  }

  DataColumn _buildDataColumn(
    BuildContext context,
    TableColumn col,
    TextStyle headerStyle, {
    bool bodyOnly = false,
  }) {
    final width = _layoutWidth(col);
    if (bodyOnly) {
      final onSort = col.sortable && !_systemKeys.contains(col.key)
          ? (int _, bool __) => _onHeaderTap(_columns.indexOf(col))
          : null;
      return DataColumn(
        label: SizedBox(width: width, child: const SizedBox.shrink()),
        onSort: onSort,
      );
    }
    return DataColumn(
      label: _buildHeaderCell(context, col, headerStyle),
      onSort: col.sortable && !_systemKeys.contains(col.key)
          ? (int _, bool __) => _onHeaderTap(_columns.indexOf(col))
          : null,
    );
  }

  /// One header cell: fixed width (declared width + padding), padded content,
  /// resize handle and reorder drop indicators. Shared by every render path.
  Widget _buildHeaderCell(BuildContext context, TableColumn col, TextStyle headerStyle) {
    final width = _layoutWidth(col);
    final height = _stylePreset.headerHeight;
    final padH = _cellPadH(col);

    if (_systemKeys.contains(col.key)) {
      return SizedBox(
        width: width,
        height: height,
        child: _buildHeaderLabel(context, col, headerStyle),
      );
    }

    final cs = Theme.of(context).colorScheme;
    final canReorder = widget.enableColumnReordering;

    Widget frame(bool hovered, List<String> candidates) {
      Widget cell = Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: padH),
              child: _buildHeaderLabel(context, col, headerStyle, hovered: hovered),
            ),
          ),
          if (candidates.isNotEmpty)
            Positioned(
              top: 0,
              bottom: 0,
              left: _dropBefore(candidates.first, col.key) ? 0 : null,
              right: _dropBefore(candidates.first, col.key) ? null : 0,
              width: 3,
              child: IgnorePointer(child: ColoredBox(color: cs.primary)),
            ),
          if (widget.enableColumnResizing) _buildResizeHandle(context, col, padH),
        ],
      );
      if (_draggingColumnKey == col.key) cell = Opacity(opacity: 0.4, child: cell);
      return SizedBox(width: width, height: height, child: cell);
    }

    return _HoverBuilder(
      builder: (ctx, hovered) {
        if (!canReorder) return frame(hovered, const []);
        return DragTarget<String>(
          onWillAcceptWithDetails: (d) => d.data != col.key,
          onAcceptWithDetails: (details) {
            if (details.data != col.key) _onColumnReorder(details.data, col.key);
          },
          builder: (ctx, candidate, _) =>
              frame(hovered, [for (final c in candidate) if (c != null) c]),
        );
      },
    );
  }

  /// True when dropping [dragged] onto [target] moves it before the target.
  bool _dropBefore(String dragged, String target) {
    final di = _columnOrder.indexOf(_columns.indexWhere((c) => c.key == dragged));
    final ti = _columnOrder.indexOf(_columns.indexWhere((c) => c.key == target));
    return di > ti;
  }

  /// Declared width for a drag of [delta] px so that the column edge follows
  /// the pointer 1:1 even while the stretch bonus (which shrinks as the
  /// columns grow) is active.
  double _resizedWidthFor(double delta) {
    final start = _resizeStartWidth!;
    final bonus = _resizeStartBonus ?? 0.0;
    if (bonus <= 0) return start + delta;
    final n = _visibleColumns.where((c) => !_stretchSkipKeys.contains(c.key)).length;
    if (n > 1 && delta < bonus * (n - 1)) return start + delta * n / (n - 1);
    return start + bonus + delta;
  }

  Widget _buildResizeHandle(BuildContext context, TableColumn col, double padH) {
    final cs = Theme.of(context).colorScheme;
    // Demo geometry: the 8px hit area is centred on the padded content edge,
    // i.e. padH px left of the column border.
    return Positioned(
      right: math.max(0.0, padH - 4),
      top: 0,
      bottom: 0,
      width: 8,
      child: _HoverBuilder(
        cursor: SystemMouseCursors.resizeColumn,
        builder: (ctx, hovered) => GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: (d) {
            setState(() {
              _resizingColumnKey = col.key;
              _resizeStartX = d.globalPosition.dx;
              // Declared (content) width, without the cell padding and
              // without the stretch bonus (re-derived on every frame).
              _resizeStartBonus = _stretchSkipKeys.contains(col.key) ? 0.0 : _stretchBonus;
              _resizeStartWidth =
                  _layoutWidth(col) - 2 * _cellPadH(col) - _resizeStartBonus!;
            });
          },
          onHorizontalDragUpdate: (d) {
            if (_resizingColumnKey == col.key && _resizeStartX != null) {
              final delta = d.globalPosition.dx - _resizeStartX!;
              setState(() {
                _resizedWidths[col.key] = _resizedWidthFor(delta).clamp(50.0, 500.0);
                resolvedWidths = _resolveColumnWidths(context);
                totalTableWidth = resolvedWidths.fold<double>(0.0, (s, w) => s + w);
              });
            }
          },
          onHorizontalDragEnd: (_) {
            setState(() {
              _resizingColumnKey = null;
              _resizeStartX = null;
              _resizeStartWidth = null;
              _resizeStartBonus = null;
              _savePreferences();
            });
          },
          child: Stack(
            children: [
              Positioned(
                right: 3,
                top: 4,
                bottom: 4,
                width: 2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  decoration: BoxDecoration(
                    color: (hovered || _resizingColumnKey == col.key)
                        ? cs.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 14px tri-state checkbox (header + rows).
  Widget _cdtCheckbox({
    required bool? value,
    required bool tristate,
    required ValueChanged<bool?> onChanged,
    required String semanticLabel,
  }) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 14,
      height: 14,
      child: OverflowBox(
        minWidth: 18,
        maxWidth: 18,
        minHeight: 18,
        maxHeight: 18,
        child: Transform.scale(
        scale: 14 / 18,
        child: Semantics(
          label: semanticLabel,
          child: Checkbox(
          value: value,
          tristate: tristate,
          onChanged: onChanged,
          activeColor: cs.primary,
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
          side: WidgetStateBorderSide.resolveWith((states) => BorderSide(
              color: states.contains(WidgetState.selected) ? cs.primary : cs.onSurfaceVariant,
              width: 1.5)),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildHeaderLabel(
    BuildContext context,
    TableColumn col,
    TextStyle headerStyle, {
    bool hovered = false,
  }) {
    if (col.key == '_checkbox') {
      bool? val;
      if (_displayData.isEmpty) {
        val = false;
      } else if (_selectedRows.length == _displayData.length) {
        val = true;
      } else if (_selectedRows.isEmpty) {
        val = false;
      } else {
        val = null;
      }
      return widget.showSelectAllCheckbox
          ? Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: _kCheckboxInset),
                child: _cdtCheckbox(
                    value: val,
                    tristate: true,
                    onChanged: _onSelectAllChanged,
                    semanticLabel: widget.selectAllLabel ?? 'Select all'),
              ),
            )
          : const SizedBox.shrink();
    }

    final cs = Theme.of(context).colorScheme;
    final preset = _stylePreset;
    final resolved = _resolvedStyle!;

    if (_systemKeys.contains(col.key)) {
      // _actions / _rowNumber / _expand headers: single centred line.
      final sysText = _formatHeader(col.header);
      final sysLabel = Text(
        sysText,
        style: headerStyle,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: col.key == '_rowNumber' ? TextAlign.left : TextAlign.center,
      );
      final sysChild = sysText.isEmpty ? sysLabel : Tooltip(message: sysText, child: sysLabel);
      if (col.key == '_rowNumber') {
        return Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: _kRowNumberInset),
            child: sysChild,
          ),
        );
      }
      return Center(child: sysChild);
    }

    SortConfig? sortCfg;
    if (widget.enableMultiSort) {
      try {
        sortCfg = _sortConfigs.firstWhere((c) => c.columnKey == col.key);
      } catch (_) {}
    }
    final isSorted =
        widget.enableMultiSort ? sortCfg != null : _sortColIndex == _columns.indexOf(col);
    final ascending = widget.enableMultiSort ? (sortCfg?.ascending ?? true) : _sortAsc;

    final filterOptions = _filterOptionsForColumn(col.key);
    final hasFilter = filterOptions.isNotEmpty;
    final isFiltered = _columnFilters.containsKey(col.key) && _columnFilters[col.key] != null;
    final canFreeze = widget.enableRuntimeFreeze;
    final canReorder = widget.enableColumnReordering;
    final isFrozenCol = _runtimeFrozenColumns.contains(col.key);
    final canSort = col.sortable && widget.enableSorting;
    final headerText = _formatHeader(col.header);
    final dim = preset.dimHeaderIconsUntilHover && !hovered;

    Widget dimmed(bool active, Widget w) => AnimatedOpacity(
          opacity: (dim && !active) ? 0.45 : 1,
          duration: const Duration(milliseconds: 120),
          child: w,
        );

    Widget label = Tooltip(
      message: headerText,
      child: Text(
        headerText,
        style: headerStyle,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: col.alignment ?? TextAlign.left,
      ),
    );

    Widget? sortIcon;
    if (col.sortable && isSorted) {
      final showPriority = widget.enableMultiSort && _sortConfigs.length > 1 && sortCfg != null;
      sortIcon = Row(mainAxisSize: MainAxisSize.min, children: [
        TableSortGlyph.sorted(ascending: ascending, color: cs.primary),
        if (showPriority)
          Text('${sortCfg.priority + 1}',
              style: TextStyle(
                  fontSize: 11, height: 1, fontWeight: FontWeight.w700, color: cs.primary)),
      ]);
    } else if (canSort) {
      sortIcon = dimmed(
          false,
          TableSortGlyph.unsorted(color: resolved.iconFaint));
    }

    Widget labelAndSort = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: label),
        if (sortIcon != null) ...[const SizedBox(width: 5), sortIcon],
        if (isFrozenCol) ...[
          const SizedBox(width: 5),
          Icon(Icons.lock, size: 14, color: cs.primary),
        ],
      ],
    );
    if (canSort) {
      labelAndSort = Semantics(
        button: true,
        label: headerText,
        value: isSorted ? (ascending ? 'sorted ascending' : 'sorted descending') : null,
        onTap: () => _onHeaderTap(_columns.indexOf(col)),
        excludeSemantics: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _onHeaderTap(_columns.indexOf(col)),
            child: labelAndSort,
          ),
        ),
      );
    }

    final parts = <Widget>[
      if (canReorder)
        Draggable<String>(
          data: col.key,
          onDragStarted: () => setState(() => _draggingColumnKey = col.key),
          onDragEnd: (_) {
            if (mounted) setState(() => _draggingColumnKey = null);
          },
          feedback: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(headerText, style: headerStyle),
            ),
          ),
          child: Tooltip(
            message: 'Drag to reorder',
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: dimmed(
                false,
                SizedBox(
                  width: 16,
                  height: 16,
                  child: Icon(Icons.drag_indicator, size: 16, color: resolved.iconFaint),
                ),
              ),
            ),
          ),
        ),
      Flexible(child: labelAndSort),
      if (hasFilter || canFreeze)
        TablePopoverTrigger(
          controller: _popover,
          id: 'col:${col.key}',
          minWidth: hasFilter ? 220 : 0,
          semanticLabel: 'Column Options',
          popoverBuilder: (_) => ColumnFilterPopoverContent(
            options: _filterOptionsForColumn(col.key),
            activeValue: _columnFilters[col.key],
            canFreeze: canFreeze,
            frozen: _runtimeFrozenColumns.contains(col.key),
            style: resolved,
            onSelectOption: (opt) => _onColumnFilterChanged(col.key, opt),
            onClear: () => _onColumnFilterChanged(col.key, null),
            onToggleFreeze: () {
              _onColumnFreezeToggled(col.key);
              _popover.markDirty();
            },
          ),
          builder: (btnCtx, isOpen, toggle, focusNode) => Tooltip(
            message: 'Column Options',
            child: Semantics(
              button: true,
              expanded: isOpen,
              label: 'Column Options',
              excludeSemantics: true,
              onTap: toggle,
              child: InkWell(
                focusNode: focusNode,
                onTap: toggle,
                borderRadius: BorderRadius.circular(6),
                hoverColor: resolved.hoverTint,
                highlightColor: Colors.transparent,
                splashColor: Colors.transparent,
                splashFactory: NoSplash.splashFactory,
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: Center(
                    child: dimmed(
                      isFiltered,
                      Icon(
                        hasFilter
                            ? (isFiltered ? Icons.filter_alt : Icons.filter_alt_outlined)
                            : Icons.lock_open,
                        size: 16,
                        color: isFiltered ? cs.primary : resolved.iconFaint,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];

    final spaced = <Widget>[];
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) spaced.add(const SizedBox(width: 5));
      spaced.add(parts[i]);
    }

    final alignment = col.alignment;
    final boxAlign = (alignment == TextAlign.right || alignment == TextAlign.end)
        ? Alignment.centerRight
        : (alignment == TextAlign.center ? Alignment.center : Alignment.centerLeft);

    return Align(
      alignment: boxAlign,
      child: Row(mainAxisSize: MainAxisSize.min, children: spaced),
    );
  }

  List<DataRow> _buildRows(
    BuildContext context,
    List<TableColumn> cols,
    TextStyle cellStyle,
    bool isFrozen, {
    bool paintLeadingAccent = false,
  }) {
    final rows = <DataRow>[];

    for (int i = 0; i < _displayData.length; i++) {
      final rowData = _displayData[i];
      final rule = _matchFormattingRule(rowData, i);
      final style = _effectiveCellStyle(cellStyle, rule);
      final accent = paintLeadingAccent
          ? widget.rowAccentBuilder?.call(context, i, rowData)
          : null;
      final bg = _rowBackground(context, i, rule,
          selected: _selectedRows.contains(i), hovered: false, accent: accent);

      rows.add(DataRow(
        key: ValueKey('row_${_rowId(rowData)}'),
        color: WidgetStateProperty.all(bg),
        cells: [
          for (var c = 0; c < cols.length; c++)
            DataCell(
              _wrapAccent(
                accent: c == 0 ? accent : null,
                child: _buildCellChild(context, cols[c], rowData, i, style,
                    rule: rule, wireTap: false),
              ),
              onTap: cols[c].clickable
                  ? () => widget.onCellTap
                      ?.call(context, i, _userColumnIndex(cols[c]), rowData[cols[c].key])
                  : null,
            ),
        ],
      ));

      if (widget.expandedRowBuilder != null && _expandedRowIds.contains(_rowId(rowData))) {
        final expanded = widget.expandedRowBuilder!(context, i, rowData);
        final rid = _rowId(rowData);
        rows.add(DataRow(
          key: ValueKey('row_${rid}_exp'),
          color: WidgetStateProperty.all(_resolvedStyle!.surfaceHighOpaque),
          cells: [
            DataCell(SizedBox(
              width: _sumWidths(cols),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: _padH, vertical: 14),
                child: expanded,
              ),
            )),
            ...cols.skip(1).map((_) => const DataCell(SizedBox.shrink())),
          ],
        ));
      }
    }
    return rows;
  }

  /// DataTable-path severity bar: 3px overlay on the first cell (no layout
  /// shift). The frozen/sticky path draws its own pinned bar.
  Widget _wrapAccent({required Color? accent, required Widget child}) {
    if (accent == null) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 3,
          child: IgnorePointer(child: ColoredBox(color: accent)),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Cell building
  // ---------------------------------------------------------------------------

  Widget _buildExpandChevron(BuildContext context, int index, bool expanded) {
    final resolved = _resolvedStyle!;
    final rowId = _rowId(_displayData[index]);
    return Center(
      child: CdtExpandChevron(
        open: expanded,
        hoverColor: resolved.hoverTint,
        iconColor: resolved.iconMuted,
        semanticLabel: widget.expandChevronLabelBuilder
                ?.call(index, _displayData[index]) ??
            'Row details',
        onPressed: () => setState(() {
          if (expanded) {
            _expandedRowIds.remove(rowId);
          } else {
            _expandedRowIds.add(rowId);
            _revealRowId = rowId;
          }
        }),
      ),
    );
  }

  Widget _buildCellChild(
    BuildContext context,
    TableColumn col,
    Map<String, dynamic> rowData,
    int index,
    TextStyle cellStyle, {
    RowFormattingRule? rule,
    bool wireTap = true,
    bool rowHovered = false,
  }) {
    final rowId = _rowId(rowData);
    final cs = Theme.of(context).colorScheme;
    final resolved = _resolvedStyle!;
    final isSystem = _systemKeys.contains(col.key);
    final align = col.alignment;
    final isRight = align == TextAlign.right || align == TextAlign.end;
    final leftSystem = col.key == '_checkbox' || col.key == '_rowNumber';
    final boxAlign = leftSystem
        ? Alignment.centerLeft
        : isSystem
        ? Alignment.center
        : (isRight
            ? Alignment.centerRight
            : (align == TextAlign.center ? Alignment.center : Alignment.centerLeft));

    Widget shell(String keySuffix, Widget content, {bool wrap = false}) {
      Widget cell = SizedBox(
        width: _layoutWidth(col),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _cellPadH(col),
            vertical: wrap ? _stylePreset.cellVerticalPadding / 2 : 0,
          ),
          child: Align(
            alignment: boxAlign,
            child: leftSystem
                ? Padding(
                    padding: EdgeInsets.only(
                        left: col.key == '_checkbox' ? _kCheckboxInset : _kRowNumberInset),
                    child: content,
                  )
                : content,
          ),
        ),
      );
      if (wireTap && !isSystem && col.clickable) {
        cell = MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onCellTap
                ?.call(context, index, _userColumnIndex(col), rowData[col.key]),
            child: cell,
          ),
        );
      }
      return KeyedSubtree(key: ValueKey('cell_${rowId}_$keySuffix'), child: cell);
    }

    if (col.key == '_actions') {
      return shell('actions', _buildActionsCell(context, rowData, index, rowHovered));
    }

    if (col.key == '_expand') {
      return shell('expand', _buildExpandChevron(context, index, _expandedRowIds.contains(rowId)));
    }

    if (col.key == '_rowNumber') {
      final num = (widget.currentPage - 1) * widget.perPage + index + 1;
      return shell(
        'rn',
        Text('$num',
            style: cellStyle.copyWith(color: resolved.iconFaint),
            textAlign: TextAlign.left),
      );
    }

    if (col.key == '_checkbox') {
      return shell(
        'cb',
        _cdtCheckbox(
          value: _selectedRows.contains(index),
          tristate: false,
          onChanged: (v) => _onRowSelectionChanged(index, v),
          semanticLabel: widget.selectRowLabel ?? 'Select row',
        ),
      );
    }

    final value = rowData[col.key];
    final display =
        col.valueFormatter != null ? col.valueFormatter!(value) : value?.toString() ?? '';
    final cellKey = '${index}_${col.key}';
    final isEditing = _editingCellKey == cellKey;

    Widget content;

    if (isEditing && _editingController != null && _editingFocusNode != null) {
      final editBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(5),
        borderSide: BorderSide(color: cs.primary, width: 1),
      );
      content = Focus(
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.escape) {
              _cancelEditing();
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.enter &&
                !HardwareKeyboard.instance.isShiftPressed) {
              _saveEdit(index, col.key, value);
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 26),
          child: TextField(
            controller: _editingController,
            focusNode: _editingFocusNode,
            style: cellStyle,
            textAlign: col.alignment ?? TextAlign.left,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              enabledBorder: editBorder,
              focusedBorder: editBorder,
              border: editBorder,
            ),
            onSubmitted: (_) => _saveEdit(index, col.key, value),
          ),
        ),
      );
    } else {
      // Apply cell formatting
      CellFormatting? fmt;
      if (widget.enableCellFormatting) {
        final cellFmt = widget.cellFormatting?[cellKey];
        final colFmt = widget.columnFormatting?[col.key];
        final ruleFmt = rule?.cellFormatting;
        fmt = const CellFormatting().merge(ruleFmt).merge(colFmt).merge(cellFmt);
      }

      TextStyle finalStyle = cellStyle;
      if (isRight) {
        finalStyle = finalStyle.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
      }
      if (fmt != null) {
        finalStyle = finalStyle.copyWith(
          fontWeight: fmt.fontWeight,
          fontStyle: fmt.fontStyle,
          decoration: fmt.textDecoration,
          color: fmt.textColor,
          fontSize: fmt.fontSize,
        );
      }
      final textAlign = fmt?.alignment ?? col.alignment ?? TextAlign.left;

      TextOverflow overflow;
      int? maxLines;
      bool? softWrap;
      switch (col.textOverflow) {
        case TableTextOverflow.wrap:
          overflow = TextOverflow.visible;
          softWrap = true;
          maxLines = null;
        case TableTextOverflow.clip:
          overflow = TextOverflow.clip;
          softWrap = false;
          maxLines = 1;
        case TableTextOverflow.ellipsis:
          overflow = TextOverflow.ellipsis;
          softWrap = false;
          maxLines = 1;
      }

      Widget cellText = Text(display,
          style: finalStyle,
          overflow: overflow,
          softWrap: softWrap,
          maxLines: maxLines,
          textAlign: textAlign);

      if (fmt?.backgroundColor != null) {
        cellText = Container(
          color: fmt!.backgroundColor,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: cellText,
        );
      }

      content = col.customCellBuilder != null
          ? col.customCellBuilder!(context, value, rowData, index, _columns.indexOf(col))
          : (widget.showTooltipOnTruncate && display.isNotEmpty
              ? Tooltip(message: display, child: cellText)
              : cellText);

      if (widget.enableCopyToClipboard && display.isNotEmpty) {
        content = GestureDetector(
          onLongPress: () {
            Clipboard.setData(ClipboardData(text: display));
            showTableToast(context, 'Copied to clipboard');
          },
          child: content,
        );
      }

      if (_isEditable(col.key)) {
        content = GestureDetector(
          onTap: () {
            if (!isEditing) _startEditing(index, col.key, value);
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.text,
            child: CustomPaint(
              foregroundPainter: _DashedUnderlinePainter(cs.primary),
              child: Padding(padding: const EdgeInsets.only(bottom: 1), child: content),
            ),
          ),
        );
      }
    }

    return shell(col.key, content, wrap: col.textOverflow == TableTextOverflow.wrap);
  }

  Widget _buildActionsCell(
      BuildContext context, Map<String, dynamic> rowData, int rowIndex, bool rowHovered) {
    final resolved = _resolvedStyle!;
    if (widget.actionWidgets != null && widget.actionWidgets!.isNotEmpty) {
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: widget.actionWidgets!
              .map((w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: w))
              .toList(),
        ),
      );
    }

    if (widget.actions == null || widget.actions!.isEmpty) {
      return const SizedBox.shrink();
    }

    final visible = widget.actions!.where((a) => a.shouldShow?.call(rowData) ?? true).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final reveal = !_stylePreset.revealRowActionsOnHover ||
        rowHovered ||
        !RendererBinding.instance.mouseTracker.mouseIsConnected;

    return Center(
      child: TableRowActionsButton(
        controller: _popover,
        id: 'row:$rowIndex',
        actions: visible,
        style: resolved,
        revealed: reveal,
        onActionSelected: (a) => widget.onActionTap?.call(context, rowIndex, a.key, rowData),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Footer rows
  // ---------------------------------------------------------------------------

  String? get _firstFooterDataKey {
    for (final c in _visibleColumns) {
      if (!_footerSkipKeys.contains(c.key)) return c.key;
    }
    return null;
  }

  static const _footerSkipKeys = ['_actions', '_checkbox', '_rowNumber', '_expand'];

  Map<String, String> _footerCellsByColumnKey() {
    if (widget.totalRowByColumnKey != null && widget.totalRowByColumnKey!.isNotEmpty) {
      return Map<String, String>.from(widget.totalRowByColumnKey!);
    }
    if (widget.totalRow == null) return {};
    final map = <String, String>{};
    final dataCols = _columns.where((c) => !_footerSkipKeys.contains(c.key)).toList();
    for (var i = 0; i < dataCols.length && i < widget.totalRow!.length; i++) {
      map[dataCols[i].key] = widget.totalRow![i].toString();
    }
    return map;
  }

  Widget _buildFooterSectionCells(
    BuildContext context,
    List<TableColumn> cols,
    TextStyle tStyle,
    Map<String, String> footerByKey,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: cols.map((col) {
        final text = footerByKey[col.key] ?? '';
        // Demo: the first data cell's label ("Total (N items)") is muted,
        // weight 400. A caller `totalTextStyle` and numeric cells keep tStyle.
        final isLabel = widget.totalTextStyle == null &&
            text.isNotEmpty &&
            col.key == _firstFooterDataKey &&
            RegExp(r'\p{L}{2,}', unicode: true).hasMatch(text);
        final cellStyle = isLabel
            ? tStyle.copyWith(
                color: _resolvedStyle?.iconMuted, fontWeight: FontWeight.w400)
            : tStyle;
        return SizedBox(
          width: _layoutWidth(col),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: _cellPadH(col)),
            child: Text(
              text,
              style: cellStyle,
              textAlign: col.alignment,
              softWrap: false,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Footer row uses the same zone / scrollable regions as the body
  /// so cells line up under body columns; the zone is sticky and opaque.
  Widget _buildAlignedFooterRow(BuildContext context, TextStyle tStyle, Map<String, String> footerByKey) {
    final visible = _visibleColumns;
    final split = _splitColumns(visible);
    final resolved = _resolvedStyle!;
    final zoneCols = <TableColumn>[...split.special, ...split.frozen];
    final zoneW = _sumWidths(zoneCols);
    final scrollW = _sumWidths(split.scrollable);

    Widget strip(List<TableColumn> cols, double w) {
      return CdtFooterStrip(
        resolved: resolved,
        width: w,
        child: _buildFooterSectionCells(context, cols, tStyle, footerByKey),
      );
    }

    return SizedBox(
      width: zoneW + scrollW,
      child: IntrinsicHeight(
        child: _composeRow(
          controller: _footerHorizontalScrollController ?? _horizontalScrollController,
          zone: zoneCols.isEmpty
              ? null
              : _withZoneEdge(strip(zoneCols, zoneW),
                  split.scrollable.isNotEmpty),
          zoneW: zoneW,
          scrollable: split.scrollable.isEmpty ? null : strip(split.scrollable, scrollW),
          scrollW: scrollW,
        ),
      ),
    );
  }

  Widget _buildFooterScrollable(BuildContext context, TextStyle tStyle, Map<String, String> footerByKey) {
    return SingleChildScrollView(
      controller: _footerHorizontalScrollController ?? _horizontalScrollController,
      scrollDirection: Axis.horizontal,
      child: _buildAlignedFooterRow(context, tStyle, footerByKey),
    );
  }

  Widget _buildTotalRow(BuildContext context, TextStyle tStyle) {
    if (widget.totalRow == null &&
        (widget.totalRowByColumnKey == null || widget.totalRowByColumnKey!.isEmpty)) {
      return const SizedBox.shrink();
    }
    return _buildFooterScrollable(context, tStyle, _footerCellsByColumnKey());
  }

  Widget _buildSumTotalsRow(BuildContext context, TextStyle tStyle) {
    final footerByKey = _sumFooterByKey();
    if (footerByKey.isEmpty) return const SizedBox.shrink();
    return _buildFooterScrollable(context, tStyle, footerByKey);
  }

  /// Column sums for `showSumTotals` (empty when off, no rows or no numbers).
  Map<String, String> _sumFooterByKey() {
    if (!widget.showSumTotals || _displayData.isEmpty) return const {};

    final totals = <String, double>{};
    for (final col in _visibleColumns) {
      if (_footerSkipKeys.contains(col.key)) continue;
      final nums = _displayData
          .map((r) => _parseNum(r[col.key]))
          .where((v) => v != null)
          .map((v) => v!)
          .toList();
      if (nums.isNotEmpty) totals[col.key] = nums.fold(0.0, (a, b) => a + b);
    }
    return {
      for (final entry in totals.entries) entry.key: CdtFooterStyle.formatSum(entry.value),
    };
  }

  double? _parseNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) {
      final cleaned = v.trim().replaceAll(RegExp(r'[^\d\-\.]'), '');
      return double.tryParse(cleaned);
    }
    return null;
  }

  RowFormattingRule? _matchFormattingRule(Map<String, dynamic> rowData, int i) {
    if (widget.rowFormattingRules == null) return null;
    for (final rule in widget.rowFormattingRules!) {
      if (rule.condition(rowData, i)) return rule;
    }
    return null;
  }

  TextStyle _effectiveCellStyle(TextStyle base, RowFormattingRule? rule) {
    if (rule == null) return base;
    if (rule.textColor != null || rule.fontWeight != null || rule.textStyle != null) {
      return base
          .copyWith(color: rule.textColor, fontWeight: rule.fontWeight)
          .merge(rule.textStyle);
    }
    return base;
  }

  String _rowId(Map<String, dynamic> row) {
    final id = row['id'] ?? row['uuid'] ?? row['key'];
    if (id != null) return id.toString();
    return row.toString().hashCode.toString();
  }

  String _formatHeader(String h) => _stylePreset.headerUppercase ? h.toUpperCase() : h;

  // ---------------------------------------------------------------------------
  // Mobile card view
  // ---------------------------------------------------------------------------

  /// Cards replace the table when the mode (widget, else scope, else table)
  /// is `cards`, or `auto` and this table's own width is below the breakpoint.
  bool _cardsActive(CustomDataTableScope? scope, double maxWidth) {
    final mode = widget.mobileLayout ?? scope?.mobileLayout ?? MobileLayout.table;
    switch (mode) {
      case MobileLayout.table:
        return false;
      case MobileLayout.cards:
        return true;
      case MobileLayout.auto:
        final bp = widget.mobileBreakpoint ?? scope?.mobileBreakpoint ?? 600;
        return maxWidth.isFinite && maxWidth < bp;
    }
  }

  List<TableColumn> _cardDataColumns() =>
      _visibleColumns.where((c) => !_systemKeys.contains(c.key)).toList();

  /// Same effect as tapping a sortable header, from the card Sort dropdown.
  /// `key == null` restores the original (unsorted) order. Selection follows
  /// the rows (by id) through the re-order.
  void _applyCardSort(String? key, bool asc) {
    if (!widget.enableSorting) return;
    final selectedIds = <String>{
      for (final i in _selectedRows)
        if (i < _displayData.length) _rowId(_displayData[i]),
    };
    setState(() {
      if (key == null) {
        _sortColIndex = null;
        _sortColumnKey = null;
        _sortAsc = true;
        _sortConfigs.clear();
        _applyFilters();
      } else {
        _sortColIndex = _columns.indexWhere((c) => c.key == key);
        _sortColumnKey = key;
        _sortAsc = asc;
        _sortConfigs.clear();
        if (widget.enableMultiSort) {
          _sortConfigs.add(SortConfig(columnKey: key, ascending: asc, priority: 0));
        }
        _sortData();
      }
      if (_selectedRows.isNotEmpty) {
        _selectedRows = {
          for (var i = 0; i < _displayData.length; i++)
            if (selectedIds.contains(_rowId(_displayData[i]))) i,
        };
      }
      widget.onDataSorted?.call(List.from(_displayData));
    });
    if (selectedIds.isNotEmpty) _notifySelectionChanged();
  }

  Widget _cardCheckbox({
    required bool? value,
    required bool tristate,
    required ValueChanged<bool?> onChanged,
    required String semanticLabel,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticLabel,
      child: Checkbox(
        value: value,
        tristate: tristate,
        onChanged: onChanged,
        activeColor: cs.primary,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
        side: WidgetStateBorderSide.resolveWith((states) => BorderSide(
            color: states.contains(WidgetState.selected) ? cs.primary : cs.onSurfaceVariant,
            width: 1.5)),
      ),
    );
  }

  Widget _buildCardBody(
      BuildContext context, TextStyle cellStyle, CustomDataTableScope? scope) {
    final resolved = _resolvedStyle!;
    final labels = widget.cardLabels ?? scope?.cardLabels ?? const CdtCardLabels();
    final cols = _cardDataColumns();
    final roles = resolveCardRoles(cols, visibleDetailCount: widget.cardVisibleDetails);

    final sortCols =
        widget.enableSorting ? cols.where((c) => c.sortable).toList() : <TableColumn>[];
    final options = <CdtSortOption>[
      CdtSortOption(key: null, ascending: true, label: labels.sortDefault),
      for (final c in sortCols) ...[
        CdtSortOption(key: c.key, ascending: true, label: c.header),
        CdtSortOption(key: c.key, ascending: false, label: c.header),
      ],
    ];
    bool isCurrent(CdtSortOption o) => o.key == null
        ? _sortColumnKey == null
        : (_sortColumnKey == o.key && _sortAsc == o.ascending);
    final current = options.firstWhere(isCurrent, orElse: () => options.first);

    final showSelectAll = widget.enableRowSelection && widget.showSelectAllCheckbox;
    final hasSortBar = sortCols.isNotEmpty || showSelectAll;
    final lead = hasSortBar ? 1 : 0;

    final skeleton = widget.isLoading &&
        widget.loadingWidget == null &&
        widget.skeletonLoading &&
        _displayData.isEmpty;
    final empty = !widget.isLoading && _displayData.isEmpty;
    final rowCount = (skeleton || empty) ? 1 : _displayData.length;

    Widget sortBar() {
      bool? all;
      if (_displayData.isEmpty || _selectedRows.isEmpty) {
        all = false;
      } else if (_selectedRows.length == _displayData.length) {
        all = true;
      }
      return CdtCardSortBar(
        resolved: resolved,
        controller: _popover,
        sortLabel: labels.sort,
        options: sortCols.isEmpty ? const [] : options,
        current: current,
        isCurrent: isCurrent,
        onSelected: (o) => _applyCardSort(o.key, o.ascending),
        selectAll: showSelectAll
            ? _cardCheckbox(
                value: all,
                tristate: true,
                // Partial -> select all, all -> clear (the tristate tap cycle
                // would otherwise re-select on the last step).
                onChanged: (_) => _onSelectAllChanged(all != true),
                semanticLabel: widget.selectAllLabel ?? 'Select all')
            : null,
      );
    }

    final list = NotificationListener<ScrollStartNotification>(
      onNotification: (_) {
        // Popovers are anchored at open time: drop them when the list moves.
        if (_popover.isOpen) _popover.close(restoreFocus: false);
        return false;
      },
      child: ListView.builder(
        controller: _cardScrollController,
        padding: const EdgeInsets.all(10),
        addAutomaticKeepAlives: false,
        itemCount: lead + rowCount,
        itemBuilder: (context, i) {
          if (i < lead) {
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: sortBar());
          }
          final r = i - lead;
          if (skeleton) return CdtCardSkeleton(resolved: resolved);
          if (empty) {
            return widget.emptyStateWidget != null
                ? Center(child: widget.emptyStateWidget)
                : Align(alignment: Alignment.topLeft, child: _buildDefaultEmpty(context));
          }
          if (r >= _displayData.length) return const SizedBox.shrink();
          return Padding(
            padding: EdgeInsets.only(bottom: r == _displayData.length - 1 ? 0 : 10),
            child: _buildCard(context, r, cellStyle, roles, cols, labels),
          );
        },
      ),
    );

    return ColoredBox(
      color: resolved.hoverOpaque,
      child: Stack(
        fit: StackFit.expand,
        children: [
          list,
          if (widget.isLoading && !skeleton)
            Positioned.fill(
              child: _buildOverlay(
                context,
                dim: true,
                child: widget.loadingWidget ?? const CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  /// Value of [col] for a card: the column's own builder when present (pills,
  /// amounts, images keep their look), else formatted text.
  Widget _cardCell(
    BuildContext context,
    TableColumn col,
    Map<String, dynamic> rowData,
    int index,
    TextStyle style, {
    TextAlign textAlign = TextAlign.left,
    int maxLines = 2,
  }) {
    final value = rowData[col.key];
    final display =
        col.valueFormatter != null ? col.valueFormatter!(value) : value?.toString() ?? '';
    Widget content;
    if (col.customCellBuilder != null) {
      content = col.customCellBuilder!(context, value, rowData, index, _columns.indexOf(col));
    } else if (display.isEmpty) {
      content = Text('\u2014',
          style: style.copyWith(color: _resolvedStyle!.iconFaint), textAlign: textAlign);
    } else {
      content = Text(display,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis);
    }
    if (widget.enableCopyToClipboard && display.isNotEmpty) {
      content = GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: display));
          showTableToast(context, 'Copied to clipboard');
        },
        child: content,
      );
    }
    return content;
  }

  Widget? _cardActionsMenu(BuildContext context, Map<String, dynamic> rowData, int index) {
    if (!_columns.any((c) => c.key == '_actions')) return null;
    if (widget.actionWidgets != null && widget.actionWidgets!.isNotEmpty) {
      return Row(mainAxisSize: MainAxisSize.min, children: widget.actionWidgets!);
    }
    final visible =
        (widget.actions ?? const <TableAction>[]).where((a) => a.shouldShow?.call(rowData) ?? true).toList();
    if (visible.isEmpty) return null;
    return TableRowActionsButton(
      controller: _popover,
      id: 'row:$index',
      actions: visible,
      style: _resolvedStyle,
      size: 36,
      onActionSelected: (a) => widget.onActionTap?.call(context, index, a.key, rowData),
    );
  }

  Widget _buildCard(
    BuildContext context,
    int index,
    TextStyle cellStyle,
    CardRoles roles,
    List<TableColumn> cols,
    CdtCardLabels labels,
  ) {
    final resolved = _resolvedStyle!;
    final cs = Theme.of(context).colorScheme;
    final rowData = _displayData[index];
    final rule = _matchFormattingRule(rowData, index);
    final style = _effectiveCellStyle(cellStyle, rule);
    final accent = widget.rowAccentBuilder?.call(context, index, rowData);
    final selected = _selectedRows.contains(index);
    final rowId = _rowId(rowData);
    final expanded = _expandedRowIds.contains(rowId);
    final menu = _cardActionsMenu(context, rowData, index);
    final onSelected =
        widget.enableRowSelection ? (bool? v) => _onRowSelectionChanged(index, v) : null;
    void toggle() => setState(() {
          if (!_expandedRowIds.remove(rowId)) _expandedRowIds.add(rowId);
        });

    if (widget.cardBuilder != null) {
      return KeyedSubtree(
        key: ValueKey('card_$rowId'),
        child: widget.cardBuilder!(
          context,
          TableCardInfo(
            rowIndex: index,
            rowData: rowData,
            selected: selected,
            onSelectedChanged: onSelected,
            expanded: expanded,
            onToggleExpanded: toggle,
            accent: accent,
            actionsMenu: menu,
            columns: cols,
          ),
        ),
      );
    }

    final titleCol = roles.title;
    final subtitleCol = roles.subtitle;
    final chipCol = roles.chip;
    final hasMore = roles.moreDetails.isNotEmpty;
    final hasExpansion = widget.expandedRowBuilder != null;

    Widget? chip;
    if (chipCol != null) {
      final raw = rowData[chipCol.key];
      final text = chipCol.valueFormatter != null
          ? chipCol.valueFormatter!(raw)
          : raw?.toString() ?? '';
      if (chipCol.customCellBuilder != null) {
        chip = _cardCell(context, chipCol, rowData, index, style);
      } else if (text.isNotEmpty) {
        chip = DecoratedBox(
          decoration: BoxDecoration(
            color: resolved.surfaceHighOpaque,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(fontSize: 11.5, color: cs.onSurface)),
          ),
        );
      }
    }

    // Row tap: explicit onRowTap, else onCellTap of the first clickable column.
    VoidCallback? onTap;
    if (widget.onRowTap != null) {
      onTap = () => widget.onRowTap!(context, index, rowData);
    } else if (widget.onCellTap != null) {
      final ordered = <TableColumn>[
        if (titleCol != null) titleCol,
        if (subtitleCol != null) subtitleCol,
        ...roles.visibleDetails,
        ...roles.moreDetails,
        if (chipCol != null) chipCol,
      ];
      final tapCol = ordered.where((c) => c.clickable).firstOrNull;
      if (tapCol != null) {
        onTap = () =>
            widget.onCellTap!(context, index, _userColumnIndex(tapCol), rowData[tapCol.key]);
      }
    }

    CdtCardDetail detail(TableColumn c) => CdtCardDetail(
          label: c.header,
          value: _cardCell(context, c, rowData, index, style.copyWith(height: 1.3),
              textAlign: TextAlign.right),
        );

    final String? toggleLabel = (hasMore || hasExpansion)
        ? (expanded
            ? labels.showLess
            : (hasMore ? labels.showMoreLabel(roles.moreDetails.length) : labels.showDetails))
        : null;

    return KeyedSubtree(
      key: ValueKey('card_$rowId'),
      child: CdtRowCard(
        resolved: resolved,
        background: _rowBackground(context, index, rule,
            selected: selected, hovered: false, accent: accent),
        selected: selected,
        expanded: expanded,
        accent: accent,
        onTap: onTap,
        checkbox: onSelected == null
            ? null
            : _cardCheckbox(
                value: selected,
                tristate: false,
                onChanged: onSelected,
                semanticLabel: widget.selectRowLabel ?? 'Select row'),
        title: titleCol == null
            ? null
            : _cardCell(context, titleCol, rowData, index,
                style.copyWith(fontSize: 14, fontWeight: FontWeight.w600, height: 1.25)),
        subtitle: subtitleCol == null
            ? null
            : _cardCell(context, subtitleCol, rowData, index,
                style.copyWith(fontSize: 11.5, height: 1.25, color: resolved.onSurfaceMuted),
                maxLines: 1),
        actionsMenu: menu,
        chip: chip,
        details: [for (final c in roles.visibleDetails) detail(c)],
        moreDetails: expanded ? [for (final c in roles.moreDetails) detail(c)] : const [],
        expansion: (expanded && hasExpansion)
            ? widget.expandedRowBuilder!(context, index, rowData)
            : null,
        onToggleExpanded: toggleLabel == null ? null : toggle,
        toggleLabel: toggleLabel,
      ),
    );
  }

  /// Compact "Totals" panel (cards have no column-aligned footer row).
  Widget _buildCardTotals(
      BuildContext context, TextStyle totalStyle, CustomDataTableScope? scope) {
    if (!_hasFooterContent) return const SizedBox.shrink();
    final byKey = (widget.totalRow != null ||
            (widget.totalRowByColumnKey != null && widget.totalRowByColumnKey!.isNotEmpty))
        ? _footerCellsByColumnKey()
        : _sumFooterByKey();
    final entries = <MapEntry<String, String>>[];
    final labelKey = _firstFooterDataKey;
    for (final c in _cardDataColumns()) {
      final text = byKey[c.key] ?? '';
      if (text.isEmpty) continue;
      final isLabel = c.key == labelKey && RegExp(r'\p{L}{2,}', unicode: true).hasMatch(text);
      entries.add(MapEntry(isLabel ? '' : c.header, text));
    }
    if (entries.isEmpty) return const SizedBox.shrink();
    final labels = widget.cardLabels ?? scope?.cardLabels ?? const CdtCardLabels();
    return CdtCardTotals(
      resolved: _resolvedStyle!,
      label: labels.totals,
      entries: entries,
      valueStyle: totalStyle,
    );
  }

  // ---------------------------------------------------------------------------
  // Scrollbar helpers
  // ---------------------------------------------------------------------------

  Widget _suppressScrollbar(BuildContext context, Widget child) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: child,
    );
  }

  Widget _themedScrollbar(
    BuildContext context, {
    required ScrollController controller,
    required Axis axis,
    required Widget child,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isVertical = axis == Axis.vertical;
    return ScrollbarTheme(
      data: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(true),
        trackVisibility: const WidgetStatePropertyAll(true),
        interactive: true,
        radius: Radius.circular(isVertical ? 9 : 10),
        thickness: WidgetStateProperty.resolveWith<double?>((states) =>
            states.contains(WidgetState.hovered) ? (isVertical ? 12 : 11) : (isVertical ? 10 : 9)),
        thumbColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.dragged)) {
            return cs.primary.withValues(alpha: 0.95);
          }
          if (states.contains(WidgetState.hovered)) {
            return cs.primary.withValues(alpha: 0.82);
          }
          return cs.primary.withValues(alpha: 0.48);
        }),
      ),
      child: Scrollbar(
        controller: controller,
        thumbVisibility: true,
        trackVisibility: true,
        interactive: true,
        child: child,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Private helpers for the surface (rows / headers / sticky zone)
// -----------------------------------------------------------------------------

/// Reports pointer hover to [builder] without rebuilding the whole table.
class _HoverBuilder extends StatefulWidget {
  const _HoverBuilder({required this.builder, this.cursor = MouseCursor.defer});

  final Widget Function(BuildContext context, bool hovered) builder;
  final MouseCursor cursor;

  @override
  State<_HoverBuilder> createState() => _HoverBuilderState();
}

class _HoverBuilderState extends State<_HoverBuilder> {
  bool _hovered = false;

  void _set(bool v) {
    if (_hovered != v && mounted) setState(() => _hovered = v);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.cursor,
      onEnter: (_) => _set(true),
      onExit: (_) => _set(false),
      child: widget.builder(context, _hovered),
    );
  }
}

/// Keeps [child] pinned to the left edge of the horizontal viewport by
/// translating it with the scroll offset (demo `position: sticky; left: 0`).
/// Pinning is disabled when the zone would leave under 120px for scrolling
/// content.
class _StickyZone extends StatelessWidget {
  const _StickyZone({
    required this.controller,
    required this.zoneWidth,
    required this.child,
  });

  final ScrollController? controller;
  final double zoneWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c == null) return child;
    return AnimatedBuilder(
      animation: c,
      child: child,
      builder: (context, child) {
        var dx = 0.0;
        if (c.hasClients && c.positions.length == 1) {
          final pos = c.position;
          if (pos.hasContentDimensions && zoneWidth <= pos.viewportDimension - 120) {
            dx = pos.pixels.clamp(0.0, pos.maxScrollExtent);
          }
        }
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

enum _StickySide { none, start }

/// A fixed-width region of a table row that is laid out at [baseDx] away from
/// its visual place and, when [side] is start, stays stuck to the left
/// edge of the horizontal viewport while the row scrolls under it.
class _StickyRegion extends StatefulWidget {
  const _StickyRegion({
    required this.controller,
    required this.width,
    required this.baseDx,
    required this.side,
    required this.child,
  });

  final ScrollController? controller;
  final double width;
  final double baseDx;
  final _StickySide side;
  final Widget child;

  @override
  State<_StickyRegion> createState() => _StickyRegionState();
}

class _StickyRegionState extends State<_StickyRegion> {
  double _shownDx = 0;

  /// Sticky offset for the current scroll position (0 when not sticky).
  double _stickyDx() {
    final c = widget.controller;
    if (c == null || widget.side == _StickySide.none) return 0;
    if (!c.hasClients || c.positions.length != 1) return 0;
    final pos = c.position;
    if (!pos.hasContentDimensions) return 0;
    // A too-wide frozen zone stops sticking.
    if (widget.width > pos.viewportDimension - 120) return 0;
    return pos.pixels.clamp(0.0, pos.maxScrollExtent);
  }

  @override
  Widget build(BuildContext context) {
    final inner = SizedBox(width: widget.width, child: widget.child);
    final c = widget.controller;
    if (c == null || widget.side == _StickySide.none) {
      return widget.baseDx == 0
          ? inner
          : Transform.translate(offset: Offset(widget.baseDx, 0), child: inner);
    }
    // Scroll extents are only known after layout and do not notify the
    // controller: re-check once the frame is done.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (_stickyDx() - _shownDx).abs() > 0.01) setState(() {});
    });
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final dx = _stickyDx();
        _shownDx = dx;
        return Transform.translate(offset: Offset(widget.baseDx + dx, 0), child: inner);
      },
    );
  }
}

/// 26x26 rounded icon button (chevron, kebab-like controls).
class _CdtIconButton extends StatefulWidget {
  const _CdtIconButton({
    required this.resolved,
    required this.onPressed,
    required this.builder,
  });

  final TableStyleResolved resolved;
  final VoidCallback onPressed;
  final Widget Function(Color color) builder;

  @override
  State<_CdtIconButton> createState() => _CdtIconButtonState();
}

class _CdtIconButtonState extends State<_CdtIconButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = widget.resolved;
    final ring = _focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final radius = BorderRadius.circular(6);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: 26,
          height: 26,
          child: Material(
            type: MaterialType.transparency,
            child: InkResponse(
              onTap: widget.onPressed,
              onHover: (h) => setState(() => _hovered = h),
              onFocusChange: (f) => setState(() => _focused = f),
              customBorder: RoundedRectangleBorder(borderRadius: radius),
              hoverColor: r.hoverTint,
              highlightColor: Colors.transparent,
              focusColor: Colors.transparent,
              splashFactory: NoSplash.splashFactory,
              child: Center(
                child: widget.builder(_hovered || _focused ? cs.onSurface : r.iconMuted),
              ),
            ),
          ),
        ),
        if (ring)
          Positioned(
            left: -3,
            top: -3,
            right: -3,
            bottom: -3,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: r.focusRingOuter, width: 2),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DashedUnderlinePainter extends CustomPainter {
  _DashedUnderlinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    final y = size.height - 0.5;
    for (var x = 0.0; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedUnderlinePainter old) => old.color != color;
}
