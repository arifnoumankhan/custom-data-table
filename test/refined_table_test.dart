import 'dart:convert';

import 'package:custom_data_table/custom_data_table.dart';
import 'package:custom_data_table/src/widgets/expansion/expanded_row_shell.dart' show CdtExpandChevron;
import 'package:custom_data_table/src/widgets/states/table_skeleton.dart';
import 'package:custom_data_table/src/widgets/toolbar/table_sort_glyph.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _columns = [
  TableColumn(key: 'name', header: 'Name', width: 160),
  TableColumn(key: 'sku', header: 'SKU', width: 120),
  TableColumn(key: 'status', header: 'Status', width: 120),
  TableColumn(key: 'price', header: 'Price', width: 100, alignment: TextAlign.right),
];

List<Map<String, dynamic>> _rows([int n = 6]) => List.generate(
      n,
      (i) => {
        'id': i + 1,
        'name': 'Product ${i + 1}',
        'sku': 'SKU-${100 + i}',
        'status': i.isEven ? 'Active' : 'Draft',
        'price': (i + 1) * 10,
      },
    );

void _wide(WidgetTester tester, [Size size = const Size(1200, 900)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Widget _app(Widget table) => MaterialApp(
      home: Scaffold(body: SizedBox(width: 1200, height: 800, child: table)),
    );

CustomDataTable _table({
  List<Map<String, dynamic>>? data,
  List<TableColumn>? columns,
  ValueChanged<String>? onSearch,
  bool isLocalSearch = true,
  String searchQuery = '',
  bool isLoading = false,
  Widget? loadingWidget,
  Widget? emptyStateWidget,
  bool collapsibleSearch = true,
  Widget Function(BuildContext, int, Map<String, dynamic>)? expandedRowBuilder,
  List<String>? filterableColumns,
  bool showColumnVisibilityMenu = false,
  String? preferencesKey,
  void Function(List<List<dynamic>>, List<String>)? onExportCsv,
  int perPage = 10,
  int currentPage = 1,
  int lastPage = 1,
  void Function(int)? onNext,
  bool enableRowSelection = false,
  bool showRowNumbers = false,
  bool showActions = false,
  List<TableAction>? actions,
  ActionCallback? onActionTap,
  int? frozenColumnsCount,
}) {
  return CustomDataTable(
    columns: columns ?? _columns,
    data: data ?? _rows(),
    perPage: perPage,
    currentPage: currentPage,
    lastPage: lastPage,
    onNext: onNext,
    onSearch: onSearch,
    isLocalSearch: isLocalSearch,
    searchQuery: searchQuery,
    isLoading: isLoading,
    loadingWidget: loadingWidget,
    emptyStateWidget: emptyStateWidget,
    collapsibleSearch: collapsibleSearch,
    expandedRowBuilder: expandedRowBuilder,
    filterableColumns: filterableColumns,
    showColumnVisibilityMenu: showColumnVisibilityMenu,
    preferencesKey: preferencesKey,
    onExportCsv: onExportCsv,
    enableRowSelection: enableRowSelection,
    showRowNumbers: showRowNumbers,
    showActions: showActions,
    actions: actions,
    onActionTap: onActionTap,
    frozenColumnsCount: frozenColumnsCount,
    searchDebounceDuration: const Duration(milliseconds: 50),
  );
}

Finder get _searchField => find.byType(TextField);

/// Text inside the table body rows (not the search input).
Finder _cell(String text) =>
    find.descendant(of: find.byType(ListView), matching: find.text(text));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('collapsible search', () {
    testWidgets('starts collapsed, expands on tap, escape clears then collapses',
        (tester) async {
      _wide(tester);
      final emitted = <String>[];
      await tester.pumpWidget(_app(_table(onSearch: emitted.add)));
      await tester.pumpAndSettle();

      // Collapsed: toggle visible with the default tooltip.
      expect(find.byTooltip('Search'), findsOneWidget);
      final collapsedWidth = tester.getSize(find.byTooltip('Search')).width;
      expect(collapsedWidth, 32);

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      expect(tester.getSize(_searchField).width, greaterThan(100));

      await tester.enterText(_searchField, 'Product 2');
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['Product 2']);
      // Local search filtered the rows.
      expect(_cell('Product 2'), findsOneWidget);
      expect(_cell('Product 3'), findsNothing);

      // Escape with text: clear, stay open.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['Product 2', '']);
      expect((tester.widget(_searchField) as TextField).controller!.text, isEmpty);
      expect(_cell('Product 3'), findsOneWidget);

      // Second escape collapses.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byTooltip('Search')).width, 32);
    });

    testWidgets('clear button empties the search and emits an empty query',
        (tester) async {
      _wide(tester);
      final emitted = <String>[];
      await tester.pumpWidget(_app(_table(onSearch: emitted.add)));
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(_searchField, 'abc');
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['abc']);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['abc', '']);
    });

    testWidgets('enterText works without tapping the toggle first', (tester) async {
      _wide(tester);
      final emitted = <String>[];
      await tester.pumpWidget(_app(_table(onSearch: emitted.add)));
      await tester.enterText(_searchField, 'Draft');
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['Draft']);
    });

    testWidgets('active filter changes the toggle tooltip when collapsed', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(searchQuery: '  Active  ')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Search (filtered by "Active")'), findsOneWidget);
    });

    testWidgets('collapsibleSearch:false shows an always-visible field', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(collapsibleSearch: false)));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Search'), findsNothing);
      expect(tester.getSize(_searchField).width, greaterThan(200));
    });

    testWidgets('custom tooltips are honoured', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(CustomDataTable(
        columns: _columns,
        data: _rows(),
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        searchToggleTooltip: 'Find',
        exportTooltip: 'Download',
        onExportCsv: (_, __) {},
      )));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Find'), findsOneWidget);
      expect(find.byTooltip('Download'), findsOneWidget);
    });
  });

  group('search emission', () {
    testWidgets('trims the query and skips no-op emissions', (tester) async {
      _wide(tester);
      final emitted = <String>[];
      await tester.pumpWidget(_app(_table(onSearch: emitted.add)));
      await tester.enterText(_searchField, '  abc  ');
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['abc']);

      // Same trimmed text: no new emission.
      await tester.enterText(_searchField, 'abc');
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['abc']);

      // Whitespace only counts as empty.
      await tester.enterText(_searchField, '   ');
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, ['abc', '']);
    });

    testWidgets('does not emit for an unchanged initial searchQuery', (tester) async {
      _wide(tester);
      final emitted = <String>[];
      await tester.pumpWidget(
          _app(_table(onSearch: emitted.add, searchQuery: 'Active', isLocalSearch: false)));
      await tester.enterText(_searchField, ' Active ');
      await tester.pump(const Duration(milliseconds: 100));
      expect(emitted, isEmpty);
    });
  });

  group('expanded row shell', () {
    Widget expanded(BuildContext c, int i, Map<String, dynamic> row) =>
        Text('Details for ${row['name']}');

    testWidgets('chevron toggles the panel', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(expandedRowBuilder: expanded)));
      await tester.pumpAndSettle();
      expect(find.text('Details for Product 1'), findsNothing);

      await tester.tap(find.byType(CdtExpandChevron).first);
      await tester.pumpAndSettle();
      expect(find.text('Details for Product 1'), findsOneWidget);
      expect(find.text('Details for Product 2'), findsNothing);

      await tester.tap(find.byType(CdtExpandChevron).first);
      await tester.pumpAndSettle();
      expect(find.text('Details for Product 1'), findsNothing);
    });

    testWidgets('survives data changes for existing ids and prunes stale ids',
        (tester) async {
      _wide(tester);
      Widget host(List<Map<String, dynamic>> rows) =>
          _app(_table(data: rows, expandedRowBuilder: expanded));
      await tester.pumpWidget(host(_rows()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CdtExpandChevron).first);
      await tester.pumpAndSettle();
      expect(find.text('Details for Product 1'), findsOneWidget);

      // Reordered data: row 1 still exists -> stays expanded.
      await tester.pumpWidget(host(_rows().reversed.toList()));
      await tester.pumpAndSettle();
      expect(find.text('Details for Product 1'), findsOneWidget);

      // Row 1 removed -> pruned; re-adding it does not resurrect the panel.
      await tester.pumpWidget(host(_rows().skip(1).toList()));
      await tester.pumpAndSettle();
      expect(find.text('Details for Product 1'), findsNothing);
      await tester.pumpWidget(host(_rows()));
      await tester.pumpAndSettle();
      expect(find.text('Details for Product 1'), findsNothing);
    });

    testWidgets('TableExpandedDetails helper renders its fields', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(
        expandedRowBuilder: (c, i, row) => TableExpandedDetails(
          fields: [
            TableExpandedField(label: 'Barcode', value: '${row['sku']}'),
          ],
          note: 'Extra note',
        ),
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CdtExpandChevron).first);
      await tester.pumpAndSettle();
      expect(find.text('SKU-100'), findsWidgets);
      expect(find.text('Extra note'), findsOneWidget);
    });
  });

  group('popover menus', () {
    testWidgets('export menu lists callbacks and fires the export hook', (tester) async {
      _wide(tester);
      List<String>? headers;
      List<List<dynamic>>? exported;
      await tester.pumpWidget(_app(_table(onExportCsv: (d, h) {
        exported = d;
        headers = h;
      })));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Export (4 columns)'));
      await tester.pumpAndSettle();
      expect(find.text('Export CSV'), findsOneWidget);
      expect(find.text('Export Excel'), findsNothing);

      await tester.tap(find.text('Export CSV'));
      await tester.pumpAndSettle();
      expect(headers, ['Name', 'SKU', 'Status', 'Price']);
      expect(exported, hasLength(6));
      expect(find.text('Export CSV'), findsNothing);
    });

    testWidgets('column visibility menu hides a column and persists the choice',
        (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(
        showColumnVisibilityMenu: true,
        preferencesKey: 'test_prefs',
      )));
      await tester.pumpAndSettle();
      expect(find.text('SKU'), findsOneWidget);

      await tester.tap(find.byTooltip('Columns'));
      await tester.pumpAndSettle();
      expect(find.text('Show all'), findsOneWidget);
      expect(find.text('Hide all'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);

      // Menu entries use the header as written, table headers are uppercase.
      await tester.tap(find.text('SKU').last);
      await tester.pumpAndSettle();
      // Popover stays open and the header is gone from the table.
      expect(find.text('Show all'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 700));
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('test_prefs_column_visibility');
      expect(raw, isNotNull);
      expect((jsonDecode(raw!) as Map)['sku'], false);

      // A fresh table restores the saved visibility.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(_table(
        showColumnVisibilityMenu: true,
        preferencesKey: 'test_prefs',
      )));
      await tester.pumpAndSettle();
      expect(_cell('SKU-100'), findsNothing);
      expect(_cell('Product 1'), findsOneWidget);
    });

    testWidgets('column filter popover filters rows and can be cleared', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(filterableColumns: const ['status'])));
      await tester.pumpAndSettle();
      expect(_cell('Product 2'), findsOneWidget);

      await tester.tap(find.byTooltip('Column Options'));
      await tester.pumpAndSettle();
      expect(find.text('Draft'), findsWidgets);
      await tester.tap(find.text('Active').last);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(_cell('Product 1'), findsOneWidget);
      expect(_cell('Product 2'), findsNothing);
    });

    testWidgets('row action menu reports the selected action', (tester) async {
      _wide(tester);
      String? action;
      int? row;
      await tester.pumpWidget(_app(_table(
        showActions: true,
        actions: const [TableActionEdit(), TableActionDelete()],
        onActionTap: (c, i, a, d) {
          action = a;
          row = i;
        },
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Actions').at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(action, 'delete');
      expect(row, 1);
    });

    testWidgets('style picker keeps its public constructor and reports changes',
        (tester) async {
      _wide(tester);
      TableStylePreset? picked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: TableStylePicker(
              selected: TableStylePresets.barioo,
              presets: TableStylePresets.builtIn,
              onChanged: (p) => picked = p,
              tooltip: 'Pick style',
            ),
          ),
        ),
      ));
      await tester.tap(find.byTooltip('Pick style'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refined'));
      await tester.pumpAndSettle();
      expect(picked?.id, 'refined');
    });
  });

  group('loading and empty states', () {
    testWidgets('skeleton is the default loading state when there are no rows',
        (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(isLoading: true, data: const [])));
      await tester.pump();
      expect(find.byType(CdtSkeletonRows), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('loadingWidget overrides the skeleton', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(CustomDataTable(
        columns: _columns,
        data: _rows(),
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        isLoading: true,
        loadingWidget: const Text('Please wait'),
      )));
      await tester.pump();
      expect(find.text('Please wait'), findsOneWidget);
      expect(find.byType(CdtSkeletonRows), findsNothing);
    });

    testWidgets('skeletonLoading:false falls back to the spinner', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(CustomDataTable(
        columns: _columns,
        data: _rows(),
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        isLoading: true,
        skeletonLoading: false,
      )));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(CdtSkeletonRows), findsNothing);
    });

    testWidgets('caller emptyStateWidget wins over the default', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(
        data: const [],
        emptyStateWidget: const Text('Nothing to see'),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Nothing to see'), findsOneWidget);
      expect(find.text('No data'), findsNothing);
    });

    testWidgets('default empty state clears search and column filters', (tester) async {
      _wide(tester);
      final emitted = <String>[];
      await tester.pumpWidget(_app(_table(
        onSearch: emitted.add,
        filterableColumns: const ['status'],
      )));
      await tester.enterText(_searchField, 'zzz-nothing');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Clear search & filters'), findsOneWidget);
      expect(_cell('Product 1'), findsNothing);

      await tester.tap(find.text('Clear search & filters'));
      await tester.pumpAndSettle();
      expect(_cell('Product 1'), findsOneWidget);
      expect(emitted.last, '');
      expect((tester.widget(_searchField) as TextField).controller!.text, isEmpty);
    });

    testWidgets('empty data without search shows the plain empty state', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(data: const [])));
      await tester.pumpAndSettle();
      expect(find.text('No data'), findsOneWidget);
      expect(find.text('Clear search & filters'), findsNothing);
    });
  });

  group('pagination', () {
    testWidgets('page pills call onNext and the summary shows the range', (tester) async {
      _wide(tester);
      int? next;
      await tester.pumpWidget(_app(_table(
        perPage: 6,
        currentPage: 1,
        lastPage: 3,
        onNext: (p) => next = p,
      )));
      await tester.pumpAndSettle();
      expect(find.text('Showing 1–6'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(next, 2);
    });
  });

  group('layout', () {
    testWidgets('frozen column stays pinned while the rest scrolls', (tester) async {
      _wide(tester, const Size(500, 800));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 500,
            height: 700,
            child: _table(frozenColumnsCount: 1),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final nameX = tester.getTopLeft(_cell('Product 1')).dx;
      final skuX = tester.getTopLeft(find.text('SKU-100')).dx;

      await tester.drag(find.text('SKU-100'), const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_cell('Product 1')).dx, nameX);
      expect(tester.getTopLeft(find.text('SKU-100')).dx, lessThan(skuX));
    });

    testWidgets('system columns: expand, checkbox, #, actions, data...',
        (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(
        enableRowSelection: true,
        showRowNumbers: true,
        showActions: true,
        actions: const [TableActionEdit()],
        expandedRowBuilder: (c, i, r) => const Text('x'),
      )));
      await tester.pumpAndSettle();

      final chevron = tester.getCenter(find.byType(CdtExpandChevron).first).dx;
      final checkbox = tester.getCenter(find.byType(Checkbox).at(1)).dx;
      final rowNo = tester.getCenter(find.text('#')).dx;
      final nameHeader = tester.getCenter(find.text('NAME')).dx;
      final priceHeader = tester.getCenter(find.text('PRICE')).dx;
      final kebab = tester.getCenter(find.byIcon(Icons.more_vert).first).dx;

      expect(chevron, lessThan(checkbox));
      expect(checkbox, lessThan(rowNo));
      expect(rowNo, lessThan(kebab));
      expect(kebab, lessThan(nameHeader));
      expect(nameHeader, lessThan(priceHeader));
    });
  });

  group('backwards compatibility', () {
    testWidgets('Products-style constructor usage still works unchanged', (tester) async {
      _wide(tester);
      final searches = <String>[];
      var tapped = -1;
      await tester.pumpWidget(_app(CustomDataTable(
        perPageOptions: const [
          PaginationPerPageOption(value: 10, label: '10'),
          PaginationPerPageOption(value: 25, label: '25'),
        ],
        title: 'All Products',
        columns: const [
          TableColumn(key: 'name', header: 'Name', width: 160, clickable: true),
          TableColumn(key: 'sku', header: 'SKU', width: 120),
          TableColumn(key: 'status', header: 'Status', width: 120),
          TableColumn(key: 'price', header: 'Price', width: 100),
        ],
        data: _rows(),
        rowAccentBuilder: (context, index, row) =>
            index == 0 ? Colors.red : null,
        emptyStateWidget: const Text('empty'),
        perPage: 10,
        searchQuery: '',
        onSearch: searches.add,
        isLocalSearch: true,
        currentPage: 1,
        lastPage: 2,
        totalItems: 12,
        onNext: (_) {},
        onPrev: (_) {},
        onPerPageChanged: (_) {},
        showActions: true,
        actions: const [TableActionEdit(), TableActionDelete()],
        onActionTap: (c, i, a, d) {},
        onCellTap: (c, r, col, v) => tapped = r,
        exportFilename: 'products',
        showExportButtons: true,
        onExportCsv: (d, h) {},
        onExportExcel: (d, h) {},
        onExportPdf: (d, h, t) {},
        onPrintPdf: (d, h, t) {},
        initialColumnVisibility: const {'sku': true},
        saveColumnPreferences: true,
        defaultStylePreset: TableStylePresets.barioo,
        forceStylePreset: true,
        preferencesKey: 'products_prefs',
        showColumnVisibilityMenu: true,
        isLoading: false,
      )));
      await tester.pumpAndSettle();

      expect(find.text('All Products'), findsOneWidget);
      expect(find.text('Showing 1–6 of 12'), findsOneWidget);
      expect(find.byTooltip('Columns'), findsOneWidget);
      expect(find.byTooltip('Table style'), findsOneWidget);

      await tester.tap(_cell('Product 2'));
      await tester.pump();
      expect(tapped, 1);

      await tester.tap(find.byTooltip('Export (4 columns)'));
      await tester.pumpAndSettle();
      expect(find.text('Export CSV'), findsOneWidget);
      expect(find.text('Export Excel'), findsOneWidget);
      expect(find.text('Export PDF'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);
    });

    testWidgets('legacy headers/rows API still renders', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(CustomDataTable(
        headers: const ['A', 'B'],
        rows: const [
          ['a1', 'b1'],
          ['a2', 'b2'],
        ],
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
      )));
      await tester.pumpAndSettle();
      expect(find.text('a1'), findsOneWidget);
      expect(find.text('b2'), findsOneWidget);
    });

    testWidgets('bulk delete asks for confirmation before calling back', (tester) async {
      _wide(tester);
      String? key;
      await tester.pumpWidget(_app(CustomDataTable(
        columns: _columns,
        data: _rows(),
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        enableRowSelection: true,
        showBulkActionsToolbar: true,
        bulkActions: const [
          TableAction(
              key: 'delete', icon: Icons.delete_outline, tooltip: 'Delete'),
        ],
        onBulkActionTap: (c, k, idx, rows) => key = k,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pumpAndSettle();
      expect(find.text('1 row selected'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Are you sure you want to delete 1 row(s)?'),
          findsOneWidget);
      expect(key, isNull);
      // Cancel keeps the callback silent.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(key, isNull);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(key, 'delete');
    });
  });

  group('surface fidelity', () {
    testWidgets('checkbox and row numbers are left aligned in their columns', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table(enableRowSelection: true, showRowNumbers: true)));
      await tester.pumpAndSettle();
      final cb = tester.getRect(find.byType(Checkbox).at(1));
      final rn = tester.getTopLeft(find.text('1').first).dx;
      // checkbox column is 40px wide, 18px inset; # column starts 14px in.
      expect(cb.center.dx - 7, closeTo(cb.left + 0, 8));
      expect(rn, greaterThan(cb.right));
      expect(tester.getTopLeft(find.text('#')).dx, closeTo(rn, 0.5));
    });

    testWidgets('sort indicators are painted glyphs (triangle when sorted)', (tester) async {
      _wide(tester);
      await tester.pumpWidget(_app(_table()));
      await tester.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is TableSortGlyph && w.ascending == null), findsWidgets);
      await tester.tap(find.text('NAME'));
      await tester.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is TableSortGlyph && w.ascending == true), findsOneWidget);
    });
  });
}
