import 'package:custom_data_table/custom_data_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

const _cols = [
  TableColumn(key: 'name', header: 'Name', width: 200, clickable: true),
  TableColumn(key: 'sku', header: 'SKU', width: 200),
  TableColumn(key: 'status', header: 'Status', width: 200),
  TableColumn(key: 'price', header: 'Price', width: 200),
  TableColumn(key: 'extra', header: 'Extra', width: 200),
  TableColumn(key: 'more', header: 'More', width: 200),
];

List<Map<String, dynamic>> _rows([int n = 3]) => List.generate(
      n,
      (i) => {
        'id': i + 1,
        'name': 'Product ${i + 1}',
        'sku': 'SKU-${100 + i}',
        'status': i.isEven ? 'Active' : 'Draft',
        'price': (i + 1) * 10,
        'extra': 'e$i',
        'more': 'm$i',
      },
    );

void _size(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

Widget _app(Widget table, {double width = 700, double height = 700, double textScale = 1}) =>
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(body: SizedBox(width: width, height: height, child: table)),
    );

void main() {
  group('actions column (left sticky zone)', () {
    CustomDataTable table() => CustomDataTable(
          columns: _cols,
          data: _rows(),
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          showActions: true,
          actions: const [TableActionEdit()],
          enableRowSelection: true,
        );

    testWidgets('kebab is at the left, after the checkbox, and stays there while scrolling',
        (tester) async {
      _size(tester, const Size(700, 700));
      await tester.pumpWidget(_app(table()));
      await tester.pumpAndSettle();
      final kebab = find.byTooltip('Actions').first;
      expect(kebab, findsOneWidget);
      expect(tester.getRect(kebab).left, lessThan(150));
      final left0 = tester.getRect(kebab).left;

      final scrollables = find.byType(SingleChildScrollView);
      final body = tester.state<ScrollableState>(
          find.descendant(of: scrollables.at(1), matching: find.byType(Scrollable)).first);
      body.position.jumpTo(body.position.maxScrollExtent / 2);
      await tester.pump();
      expect(tester.getRect(find.byTooltip('Actions').first).left, closeTo(left0, 0.5));
      body.position.jumpTo(body.position.maxScrollExtent);
      await tester.pump();
      expect(tester.getRect(find.byTooltip('Actions').first).left, closeTo(left0, 0.5));
    });

    testWidgets('the kebab is hit-testable and opens the row menu', (tester) async {
      _size(tester, const Size(700, 700));
      String? tapped;
      await tester.pumpWidget(_app(CustomDataTable(
        columns: _cols,
        data: _rows(),
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        showActions: true,
        actions: const [TableActionEdit()],
        onActionTap: (_, __, key, ___) => tapped = key,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Actions').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(tapped, 'edit');
    });

    testWidgets('320px with a frozen column: kebab visible at the left and tappable',
        (tester) async {
      _size(tester, const Size(320, 700));
      String? tapped;
      await tester.pumpWidget(_app(
        CustomDataTable(
          columns: _cols,
          data: _rows(),
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          showActions: true,
          actions: const [TableActionEdit()],
          enableRowSelection: true,
          frozenColumnsCount: 1,
          onActionTap: (_, __, key, ___) => tapped = key,
        ),
        width: 320,
      ));
      await tester.pumpAndSettle();
      final kebab = find.byTooltip('Actions').first;
      expect(kebab, findsOneWidget);
      final r = tester.getRect(kebab);
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(320));
      expect(kebab.hitTestable(), findsOneWidget);
      await tester.tap(kebab);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(tapped, 'edit');
    });

    testWidgets('wide viewport: actions column stays in the left zone', (tester) async {
      _size(tester, const Size(1400, 700));
      await tester.pumpWidget(_app(table(), width: 1400));
      await tester.pumpAndSettle();
      final r = tester.getRect(find.byTooltip('Actions').first);
      expect(r.left, lessThan(150));
    });
  });

  group('showSumTotals formatting', () {
    testWidgets('prints two decimals for whole sums', (tester) async {
      _size(tester, const Size(1400, 700));
      await tester.pumpWidget(_app(
        CustomDataTable(
          columns: const [
            TableColumn(key: 'price', header: 'Price', width: 120),
          ],
          data: const [
            {'price': 100},
            {'price': 50},
          ],
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          showSumTotals: true,
        ),
        width: 1400,
      ));
      await tester.pumpAndSettle();
      expect(find.text('150.00'), findsOneWidget);
    });
  });

  group('loading', () {
    Widget loading({required bool rows, bool skeleton = true, Widget? loadingWidget}) =>
        _app(CustomDataTable(
          columns: _cols,
          data: rows ? _rows() : const [],
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          isLoading: true,
          skeletonLoading: skeleton,
          loadingWidget: loadingWidget,
        ));

    testWidgets('no rows: skeleton, no spinner', (tester) async {
      await tester.pumpWidget(loading(rows: false));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('rows present: exactly one spinner and rows stay', (tester) async {
      await tester.pumpWidget(loading(rows: true));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Product 1'), findsOneWidget);
    });

    testWidgets('skeletonLoading:false uses the spinner even without rows', (tester) async {
      await tester.pumpWidget(loading(rows: false, skeleton: false));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('loadingWidget always wins', (tester) async {
      await tester.pumpWidget(loading(rows: false, loadingWidget: const Text('Wait')));
      await tester.pump();
      expect(find.text('Wait'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('onCellTap column index', () {
    testWidgets('indexes into the caller columns even with selection and row numbers',
        (tester) async {
      _size(tester, const Size(1200, 700));
      final taps = <List<dynamic>>[];
      await tester.pumpWidget(_app(
        CustomDataTable(
          columns: _cols,
          data: _rows(),
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          enableRowSelection: true,
          showRowNumbers: true,
          onCellTap: (_, row, col, value) => taps.add([row, col, value]),
        ),
        width: 1200,
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Product 2'));
      await tester.pump();
      expect(taps, [
        [1, 0, 'Product 2']
      ]);
    });
  });

  group('screen reader order', () {
    testWidgets('first data column is read before the others in each row', (tester) async {
      _size(tester, const Size(700, 700));
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(CustomDataTable(
        columns: _cols,
        data: _rows(2),
        perPage: 10,
        currentPage: 1,
        lastPage: 1,
        enableRowSelection: true,
        frozenColumnsCount: 1,
        showActions: true,
        actions: const [TableActionEdit()],
      )));
      await tester.pumpAndSettle();
      final labels = <String>[];
      void walk(SemanticsNode n) {
        if (n.label.isNotEmpty) labels.add(n.label);
        for (final c in n.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)) {
          walk(c);
        }
      }

      walk(tester.getSemantics(find.byType(CustomDataTable)));
      final iName = labels.indexWhere((l) => l.contains('Product 1'));
      final iSku = labels.indexWhere((l) => l.contains('SKU-100'));
      final iActions = labels.indexOf('Row actions');
      expect(iName, isNonNegative);
      expect(iSku, isNonNegative);
      expect(iName, lessThan(iSku));
      // The actions column lives in the left zone, read before scrollable cells.
      expect(iActions, lessThan(iSku));
      handle.dispose();
    });
  });

  group('pagination overflow', () {
    for (final cfg in const [
      [320.0, 1.0],
      [375.0, 1.5],
      [360.0, 2.0],
      [768.0, 2.0],
    ]) {
      testWidgets('no overflow at ${cfg[0]}px, text scale ${cfg[1]}', (tester) async {
        _size(tester, Size(cfg[0], 900));
        await tester.pumpWidget(_app(
          CustomDataTable(
            columns: const [TableColumn(key: 'name', header: 'Name', width: 120)],
            data: _rows(5),
            perPage: 10,
            currentPage: 2,
            lastPage: 7,
            totalItems: 64,
            onPerPageChanged: (_) {},
            onNext: (_) {},
            onPrev: (_) {},
          ),
          width: cfg[0],
          height: 900,
          textScale: cfg[1],
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets("shows 'Showing 0 of 0' when no rows", (tester) async {
      _size(tester, const Size(900, 700));
      await tester.pumpWidget(_app(
        CustomDataTable(
          columns: const [TableColumn(key: 'name', header: 'Name', width: 120)],
          data: const [],
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          totalItems: 12,
        ),
        width: 900,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Showing 0 of 0'), findsOneWidget);
    });
  });

  group('bulk bar', () {
    testWidgets('no overflow at text scale 2 on a phone width', (tester) async {
      _size(tester, const Size(375, 900));
      await tester.pumpWidget(_app(
        CustomDataTable(
          columns: const [TableColumn(key: 'name', header: 'Name', width: 120)],
          data: _rows(4),
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          enableRowSelection: true,
          showBulkActionsToolbar: true,
          bulkActions: const [
            TableAction(key: 'archive', icon: Icons.archive, tooltip: 'Archive selected'),
            TableAction(key: 'export', icon: Icons.download, tooltip: 'Export selected'),
            TableAction(key: 'tag', icon: Icons.label, tooltip: 'Tag selected'),
          ],
        ),
        width: 375,
        height: 900,
        textScale: 2,
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pumpAndSettle();
      expect(find.textContaining('selected'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('resize handle', () {
    testWidgets('edge follows the pointer 1:1 while the stretch bonus is active',
        (tester) async {
      _size(tester, const Size(1200, 700));
      await tester.pumpWidget(_app(
        CustomDataTable(
          columns: const [
            TableColumn(key: 'name', header: 'Name', width: 150),
            TableColumn(key: 'sku', header: 'SKU', width: 150),
            TableColumn(key: 'status', header: 'Status', width: 150),
          ],
          data: _rows(),
          perPage: 10,
          currentPage: 1,
          lastPage: 1,
          enableColumnResizing: true,
        ),
        width: 1200,
      ));
      await tester.pumpAndSettle();
      double edge() => tester.getRect(find.text('SKU').first).left;
      final before = edge();
      final handle = find.byWidgetPredicate(
          (w) => w is GestureDetector && w.onHorizontalDragUpdate != null);
      expect(handle, findsWidgets);
      // Drag the first column's handle (first match is the first column).
      final start = tester.getCenter(handle.first);
      final g = await tester.startGesture(start);
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(edge() - before, closeTo(80, 1.5));
    });
  });
}
