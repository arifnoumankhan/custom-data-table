import 'package:custom_data_table/custom_data_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _cols = [
  TableColumn(key: 'name', header: 'Name', clickable: true),
  TableColumn(key: 'sku', header: 'SKU'),
  TableColumn(key: 'qty', header: 'Qty'),
  TableColumn(key: 'price', header: 'Price'),
  TableColumn(key: 'city', header: 'City'),
  TableColumn(key: 'owner', header: 'Owner'),
  TableColumn(key: 'status', header: 'Status'),
];

List<Map<String, dynamic>> _rows([int n = 5]) => [
      for (var i = 0; i < n; i++)
        {
          'id': i + 1,
          'name': 'Item ${i + 1}',
          'sku': 'SKU-${i + 1}',
          'qty': 10 * (n - i),
          'price': 5 + i,
          'city': 'City ${i + 1}',
          'owner': 'Owner ${i + 1}',
          'status': i.isEven ? 'Active' : 'Paused',
        },
    ];

Widget _table({
  List<Map<String, dynamic>>? data,
  List<TableColumn> cols = _cols,
  MobileLayout? layout,
  double? breakpoint,
  bool selection = false,
  bool isLoading = false,
  List<TableAction>? actions,
  void Function(BuildContext, int, String, dynamic)? onAction,
  void Function(BuildContext, int, int, dynamic)? onCellTap,
  void Function(BuildContext, int, Map<String, dynamic>)? onRowTap,
  Widget Function(BuildContext, int, Map<String, dynamic>)? expanded,
  TableCardBuilder? cardBuilder,
  Map<String, String>? totals,
  bool sums = false,
  Color? Function(BuildContext, int, Map<String, dynamic>)? accent,
  void Function(List<int>, List<Map<String, dynamic>>)? onRows,
  Function(List<Map<String, dynamic>>)? onSorted,
  bool columnMenu = false,
}) =>
    CustomDataTable(
      columns: cols,
      data: data ?? _rows(),
      perPage: 10,
      currentPage: 1,
      lastPage: 1,
      mobileLayout: layout,
      mobileBreakpoint: breakpoint,
      enableRowSelection: selection,
      isLoading: isLoading,
      showActions: actions != null,
      actions: actions,
      onActionTap: onAction,
      onCellTap: onCellTap,
      onRowTap: onRowTap,
      expandedRowBuilder: expanded,
      cardBuilder: cardBuilder,
      totalRowByColumnKey: totals,
      showSumTotals: sums,
      rowAccentBuilder: accent,
      onRowsSelected: onRows,
      onDataSorted: onSorted,
      showColumnVisibilityMenu: columnMenu,
      preferencesKey: columnMenu ? 'cards_test' : null,
      showExportButtons: false,
      enableStylePicker: false,
    );

Widget _app(
  Widget child, {
  double width = 390,
  double height = 1600,
  Brightness b = Brightness.light,
  CustomDataTableScope? scope,
  double textScale = 1.0,
}) {
  Widget body = Scaffold(body: SizedBox(width: width, height: height, child: child));
  if (scope != null) {
    body = CustomDataTableScope(
      mobileLayout: scope.mobileLayout,
      mobileBreakpoint: scope.mobileBreakpoint,
      cardLabels: scope.cardLabels,
      child: body,
    );
  }
  return MaterialApp(
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: b)),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: c!,
    ),
    home: Align(alignment: Alignment.topLeft, child: body),
  );
}

CustomDataTableScope _scope(MobileLayout m, {double bp = 600}) =>
    CustomDataTableScope(mobileLayout: m, mobileBreakpoint: bp, child: const SizedBox());

void main() {
  void phone(WidgetTester t, {double w = 400, double h = 1700}) {
    t.view.physicalSize = Size(w, h);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
  }

  group('mode resolution', () {
    testWidgets('default stays a table, even on a phone width', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table()));
      await t.pump();
      expect(find.text('Sort'), findsNothing);
      expect(find.text('Show 3 more'), findsNothing);
      expect(find.textContaining(RegExp('^name\$', caseSensitive: false)), findsWidgets); // table header
    });

    testWidgets('scope auto + widget table opt-out keeps the table', (t) async {
      phone(t);
      await t.pumpWidget(
          _app(_table(layout: MobileLayout.table), scope: _scope(MobileLayout.auto)));
      await t.pump();
      expect(find.text('Sort'), findsNothing);
    });

    testWidgets('scope auto -> cards below breakpoint, table at/above', (t) async {
      phone(t, w: 700);
      for (final c in [(599.0, true), (600.0, false), (601.0, false)]) {
        await t.pumpWidget(
            _app(_table(), width: c.$1, scope: _scope(MobileLayout.auto)));
        await t.pump();
        expect(find.text('Sort').evaluate().isNotEmpty, c.$2, reason: 'width ${c.$1}');
      }
    });

    testWidgets('custom breakpoint and widget param over scope', (t) async {
      phone(t, w: 900);
      await t.pumpWidget(_app(_table(layout: MobileLayout.auto, breakpoint: 800), width: 790));
      await t.pump();
      expect(find.text('Sort'), findsOneWidget);
      await t.pumpWidget(
          _app(_table(breakpoint: 500), width: 590, scope: _scope(MobileLayout.auto)));
      await t.pump();
      expect(find.text('Sort'), findsNothing);
    });

    testWidgets('cards forced on a wide table', (t) async {
      phone(t, w: 1300);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards), width: 1200));
      await t.pump();
      expect(find.text('Sort'), findsOneWidget);
    });
  });

  group('card content', () {
    testWidgets('title, subtitle, 3 details, chip and Show N more', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards)));
      await t.pump();
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('SKU-1'), findsOneWidget);
      // details: Qty, Price, City visible; Owner under more (status is the chip)
      expect(find.text('Qty'), findsWidgets);
      expect(find.text('Owner'), findsNothing);
      expect(find.text('Active'), findsWidgets);
      expect(find.text('Show 1 more'), findsWidgets);
    });

    testWidgets('Show more / less expands in place and survives a sort', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards)));
      await t.pump();
      await t.tap(find.text('Show 1 more').first);
      await t.pumpAndSettle();
      expect(find.text('Owner 1'), findsOneWidget);
      expect(find.text('Show less'), findsOneWidget);
      // sort by name desc, expansion follows the row by id
      await t.tap(find.text('Default'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('cdt_sort_name_false')));
      await t.pumpAndSettle();
      expect(find.text('Owner 1'), findsOneWidget);
      await t.tap(find.text('Show less'));
      await t.pumpAndSettle();
      expect(find.text('Owner 1'), findsNothing);
    });

    testWidgets('column chooser hiding columns changes N', (t) async {
      phone(t);
      await t.pumpWidget(_app(CustomDataTable(
        columns: _cols,
        data: _rows(),
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        mobileLayout: MobileLayout.cards,
        initialColumnVisibility: const {'owner': false, 'city': false},
        columnVisibility: const {'owner': false, 'city': false},
        showExportButtons: false,
        enableStylePicker: false,
      )));
      await t.pump();
      expect(find.text('Show 1 more'), findsNothing);
      expect(find.text('Owner'), findsNothing);
    });

    testWidgets('explicit roles and hidden columns', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards, cols: const [
        TableColumn(key: 'sku', header: 'SKU', cardRole: CardColumnRole.hidden),
        TableColumn(key: 'name', header: 'Name', cardRole: CardColumnRole.title),
        TableColumn(key: 'qty', header: 'Qty'),
      ])));
      await t.pump();
      expect(find.text('SKU-1'), findsNothing);
      expect(find.text('Item 1'), findsOneWidget);
    });

    testWidgets('customCellBuilder output is used (status pill)', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards, cols: [
        ..._cols.take(6),
        TableColumn(
          key: 'status',
          header: 'Status',
          customCellBuilder: (c, v, r, i, ci) => Text('PILL $v', key: ValueKey('pill_$i')),
        ),
      ])));
      await t.pump();
      expect(find.byKey(const ValueKey('pill_0')), findsOneWidget);
    });

    testWidgets('cardBuilder escape hatch gets selection + menu info', (t) async {
      phone(t);
      TableCardInfo? first;
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        selection: true,
        actions: const [TableAction(key: 'edit', icon: Icons.edit, tooltip: 'Edit')],
        cardBuilder: (c, info) {
          first ??= info;
          return SizedBox(height: 40, child: Text('custom ${info.rowData['name']}'));
        },
      )));
      await t.pump();
      expect(find.text('custom Item 1'), findsOneWidget);
      expect(first!.rowIndex, 0);
      expect(first!.actionsMenu, isNotNull);
      expect(first!.onSelectedChanged, isNotNull);
      expect(first!.columns.length, 7);
    });
  });

  group('interaction', () {
    testWidgets('selection, select all and bulk bar', (t) async {
      phone(t);
      List<int>? sel;
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        selection: true,
        onRows: (i, d) => sel = i,
      )));
      await t.pump();
      // select-all + 5 cards
      expect(find.byType(Checkbox), findsNWidgets(6));
      await t.tap(find.byType(Checkbox).at(1));
      await t.pump();
      expect(sel, [0]);
      await t.tap(find.byType(Checkbox).first); // partial -> all
      await t.pump();
      expect(sel!.length, 5);
      await t.tap(find.byType(Checkbox).first); // all -> none
      await t.pump();
      expect(sel, isEmpty);
    });

    testWidgets('selection follows rows (by id) through a card sort', (t) async {
      phone(t);
      List<Map<String, dynamic>>? picked;
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        selection: true,
        onRows: (i, d) => picked = d,
      )));
      await t.pump();
      await t.tap(find.byType(Checkbox).at(1)); // Item 1
      await t.pump();
      await t.tap(find.text('Default'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('cdt_sort_name_false')));
      await t.pumpAndSettle();
      expect(picked!.single['name'], 'Item 1');
      // Item 1 is now last; its checkbox is the selected one
      final boxes = t.widgetList<Checkbox>(find.byType(Checkbox)).toList();
      expect(boxes.where((c) => c.value == true).length, 1);
    });

    testWidgets('row tap: onRowTap, and clickable-column onCellTap fallback', (t) async {
      phone(t);
      int? tapped;
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        onCellTap: (c, r, ci, v) => tapped = r * 100 + ci,
      )));
      await t.pump();
      await t.tap(find.text('Item 2'));
      await t.pump();
      expect(tapped, 100); // row 1, first user column 0

      Map<String, dynamic>? row;
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        onRowTap: (c, i, r) => row = r,
        onCellTap: (c, r, ci, v) => tapped = -1,
      )));
      await t.pump();
      await t.tap(find.text('Item 3'));
      await t.pump();
      expect(row!['name'], 'Item 3');
      expect(tapped, 100);
    });

    testWidgets('three dots menu opens and reports row index + action', (t) async {
      phone(t);
      (int, String)? got;
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        actions: const [
          TableAction(key: 'edit', icon: Icons.edit, tooltip: 'Edit'),
          TableAction(key: 'del', icon: Icons.delete, tooltip: 'Remove it'),
        ],
        onAction: (c, i, k, d) => got = (i, k),
      )));
      await t.pump();
      expect(find.byIcon(Icons.more_vert), findsNWidgets(5));
      await t.tap(find.byIcon(Icons.more_vert).at(2));
      await t.pumpAndSettle();
      expect(find.text('Remove it'), findsOneWidget);
      await t.tap(find.text('Remove it'));
      await t.pumpAndSettle();
      expect(got, (2, 'del'));
    });

    testWidgets('no actions -> no three dots; shouldShow hides per row', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards)));
      await t.pump();
      expect(find.byIcon(Icons.more_vert), findsNothing);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards, actions: [
        TableAction(
            key: 'a',
            icon: Icons.edit,
            tooltip: 'A',
            shouldShow: (r) => r['id'] == 1),
      ])));
      await t.pump();
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
    });

    testWidgets('sort dropdown lists sortable columns only, Default restores', (t) async {
      phone(t);
      List<Map<String, dynamic>>? sorted;
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        cols: const [
          TableColumn(key: 'name', header: 'Name'),
          TableColumn(key: 'qty', header: 'Qty'),
          TableColumn(key: 'price', header: 'Price', sortable: false),
          TableColumn(key: 'city', header: 'City'),
        ],
        onSorted: (d) => sorted = d,
      )));
      await t.pump();
      await t.tap(find.text('Default'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('cdt_sort_name_true')), findsOneWidget);
      expect(find.byKey(const ValueKey('cdt_sort_price_true')), findsNothing);
      await t.tap(find.byKey(const ValueKey('cdt_sort_qty_true')));
      await t.pumpAndSettle();
      expect(sorted!.first['qty'], 10);
      expect(t.getTopLeft(find.text('Item 5')).dy, lessThan(t.getTopLeft(find.text('Item 1')).dy));
      await t.tap(find.text('Qty').first); // reopen via the field
      await t.pumpAndSettle();
      await t.tap(find.text('Default').last);
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('Item 1')).dy, lessThan(t.getTopLeft(find.text('Item 5')).dy));
    });

    testWidgets('expandedRowBuilder content appears in the card', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        cols: const [TableColumn(key: 'name', header: 'Name'), TableColumn(key: 'qty', header: 'Qty')],
        expanded: (c, i, r) => Text('EXP ${r['name']}'),
      )));
      await t.pump();
      expect(find.text('Show details'), findsWidgets);
      await t.tap(find.text('Show details').first);
      await t.pumpAndSettle();
      expect(find.text('EXP Item 1'), findsOneWidget);
    });
  });

  group('states and extras', () {
    testWidgets('skeleton on first load, spinner over rows on reload', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards, data: const [], isLoading: true)));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards, isLoading: true)));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Item 1'), findsOneWidget);
    });

    testWidgets('empty state and loadingWidget wins', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards, data: const [])));
      await t.pump();
      expect(find.text('No data'), findsOneWidget);
      await t.pumpWidget(_app(CustomDataTable(
        columns: _cols,
        data: const [],
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        mobileLayout: MobileLayout.cards,
        isLoading: true,
        loadingWidget: const Text('LOADING!'),
      )));
      await t.pump();
      expect(find.text('LOADING!'), findsOneWidget);
    });

    testWidgets('totals panel (by key and sums)', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(
          layout: MobileLayout.cards, totals: const {'name': 'Total (5 items)', 'qty': '150'})));
      await t.pump();
      expect(find.text('Totals'), findsOneWidget);
      expect(find.text('Total (5 items)'), findsOneWidget);
      expect(find.textContaining('150', findRichText: true), findsOneWidget);
      await t.pumpWidget(_app(_table(layout: MobileLayout.cards, sums: true)));
      await t.pump();
      expect(find.text('Totals'), findsOneWidget);
      expect(find.textContaining('150.00', findRichText: true), findsOneWidget);
    });

    testWidgets('critical accent paints a 3px left bar', (t) async {
      phone(t);
      await t.pumpWidget(_app(_table(
        layout: MobileLayout.cards,
        accent: (c, i, r) => i == 0 ? Colors.red : null,
      )));
      await t.pump();
      final bars = t.widgetList<ColoredBox>(find.byType(ColoredBox)).where((b) => b.color == Colors.red);
      expect(bars.length, 1);
    });

    testWidgets('custom labels from scope', (t) async {
      phone(t);
      await t.pumpWidget(_app(
        _table(layout: MobileLayout.cards),
        scope: const CustomDataTableScope(
          cardLabels: CdtCardLabels(sort: 'Ordenar', showMore: _es),
          child: SizedBox(),
        ),
      ));
      await t.pump();
      expect(find.text('Ordenar'), findsOneWidget);
      expect(find.text('Mostrar 1 mas'), findsWidgets);
    });

    for (final b in Brightness.values) {
      testWidgets('renders without errors in $b with text scale 1.3', (t) async {
        phone(t, w: 320);
        await t.pumpWidget(_app(
          _table(
            layout: MobileLayout.cards,
            selection: true,
            actions: const [TableAction(key: 'a', icon: Icons.edit, tooltip: 'Edit')],
            data: [
              for (var i = 0; i < 3; i++)
                {
                  'id': i,
                  'name': 'A very long product name that must ellipsize on a narrow phone $i ' * 3,
                  'sku': 'SKU-LONG-LONG-LONG-LONG-LONG-LONG-LONG $i',
                  'qty': 12345678,
                  'price': 'USD 1,234,567,890.00 incl. VAT and other long text',
                  'city': 'Some city with a really long name indeed',
                  'owner': 'Owner with a long name that wraps around twice maybe',
                  'status': 'Awaiting approval from the regional manager',
                },
            ],
          ),
          width: 320,
          b: b,
          textScale: 1.3,
        ));
        await t.pump();
        await t.tap(find.textContaining('Show').first);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }

    test('CdtCardLabels compares by value (scope does not re-notify)', () {
      CdtCardLabels mk() => CdtCardLabels(sort: 'S', showMore: (n) => 'more $n');
      expect(mk(), mk());
      expect(mk().hashCode, mk().hashCode);
      expect(mk() == const CdtCardLabels(), isFalse);
    });

    testWidgets('tiny 280 wide card with several actionWidgets does not overflow', (t) async {
      phone(t, w: 280);
      await t.pumpWidget(_app(
        CustomDataTable(
          columns: _cols,
          data: _rows(),
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          mobileLayout: MobileLayout.cards,
          enableRowSelection: true,
          showActions: true,
          actionWidgets: const [
            Icon(Icons.edit),
            Icon(Icons.delete),
            Icon(Icons.share),
          ],
          showExportButtons: false,
          enableStylePicker: false,
        ),
        width: 280,
        textScale: 1.3,
      ));
      await t.pump();
      expect(t.takeException(), isNull);
    });

    testWidgets('1000 rows build lazily', (t) async {
      phone(t);
      await t.pumpWidget(_app(CustomDataTable(
        columns: _cols,
        data: _rows(1000),
        perPage: 1000,
        currentPage: 1,
        lastPage: 1,
        mobileLayout: MobileLayout.cards,
        showExportButtons: false,
        enableStylePicker: false,
      )));
      await t.pump();
      expect(find.textContaining('Item '), findsAtLeastNWidgets(1));
      expect(find.textContaining('Item ').evaluate().length, lessThan(40));
    });

    testWidgets('crossing the breakpoint keeps sort and expansion', (t) async {
      phone(t, w: 800);
      await t.pumpWidget(_app(_table(layout: MobileLayout.auto), width: 500));
      await t.pump();
      await t.tap(find.text('Default'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('cdt_sort_name_false')));
      await t.pumpAndSettle();
      await t.tap(find.text('Show 1 more').first);
      await t.pumpAndSettle();
      await t.pumpWidget(_app(_table(layout: MobileLayout.auto), width: 790));
      await t.pump();
      expect(find.text('Sort'), findsNothing);
      await t.pumpWidget(_app(_table(layout: MobileLayout.auto), width: 500));
      await t.pump();
      expect(find.text('Name'), findsOneWidget); // sort field kept "Name desc"
      expect(find.text('Show less'), findsOneWidget);
    });
  });
}

String _es(int n) => 'Mostrar $n mas';
