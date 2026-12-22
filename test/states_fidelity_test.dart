import 'package:custom_data_table/custom_data_table.dart';
import 'package:custom_data_table/src/widgets/states/table_bulk_bar.dart';
import 'package:custom_data_table/src/widgets/states/table_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _cols = [
  TableColumn(key: 'name', header: 'Name', width: 160),
  TableColumn(key: 'price', header: 'Price', width: 100),
];

List<Map<String, dynamic>> _rows([int n = 4]) => [
      for (var i = 0; i < n; i++) {'id': i + 1, 'name': 'Item ${i + 1}', 'price': 10 * (i + 1)},
    ];

Widget _app(Widget child, {Brightness b = Brightness.light}) => MaterialApp(
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: b)),
      home: Scaffold(body: SizedBox(width: 1000, height: 600, child: child)),
    );

void main() {
  void wide(WidgetTester t) {
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
  }

  test('skeleton bar widths vary by ROW index (demo formula)', () {
    const col = CdtSkeletonColumn(key: 'name', width: 160);
    final w = [for (var r = 0; r < 5; r++) CdtSkeletonRows.barWidth(r, col)];
    expect(w.toSet().length, greaterThan(1));
    // row 0, key.length 4: f = 0.4 + 4*0.1 = 0.8 -> round(128) - 24
    expect(w[0], 104);
    expect(CdtSkeletonRows.barWidth(0, const CdtSkeletonColumn(key: 'x', width: 20)), 24);
  });

  testWidgets('skeleton: reduced motion renders a flat bar, 0.55 opacity',
      (t) async {
    wide(t);
    await t.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: _app(CustomDataTable(
        columns: _cols,
        data: const [],
        isLoading: true,
        perPage: 3,
        currentPage: 1,
        lastPage: 1,
      )),
    ));
    await t.pump();
    final ops = t.widgetList<Opacity>(find.descendant(
        of: find.byType(CdtSkeletonRows), matching: find.byType(Opacity)));
    expect(ops, isNotEmpty);
    expect(ops.every((o) => o.opacity == 0.55), isTrue);
    final boxes = t.widgetList<Container>(find.descendant(
        of: find.byType(CdtSkeletonRows), matching: find.byType(Container)));
    final bars = boxes.where((c) =>
        c.decoration is BoxDecoration &&
        (c.decoration as BoxDecoration).borderRadius != null);
    expect(bars, isNotEmpty);
    expect(bars.every((c) => (c.decoration as BoxDecoration).gradient == null),
        isTrue);
  });

  testWidgets('bulk bar: no tooltips, weight 400 labels, tokenised danger',
      (t) async {
    wide(t);
    await t.pumpWidget(_app(CustomDataTable(
      columns: _cols,
      data: _rows(),
      perPage: 10,
      currentPage: 1,
      lastPage: 1,
      enableRowSelection: true,
      showBulkActionsToolbar: true,
      bulkActions: const [
        TableAction(key: 'export', icon: Icons.download, tooltip: 'Export'),
        TableAction(key: 'delete', icon: Icons.delete_outline, tooltip: 'Delete'),
      ],
    )));
    await t.pumpAndSettle();
    await t.tap(find.byType(Checkbox).at(1));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byType(CdtBulkBar), matching: find.byType(Tooltip)),
        findsNothing);
    final label = t.widget<Text>(find.descendant(
        of: find.byType(CdtBulkBar), matching: find.text('Export')));
    final style = DefaultTextStyle.of(t.element(find.text('Export').last));
    expect(style.style.fontWeight ?? FontWeight.w400, FontWeight.w400);
    expect(label.data, 'Export');
    final del = t.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Delete'));
    final fg = del.style!.foregroundColor!.resolve({});
    expect(fg, const Color(0xFFA3281F));
  });

  testWidgets('pagination: content-sized select and 28px prev/next',
      (t) async {
    wide(t);
    await t.pumpWidget(_app(CustomPaginationControlWidget(
      currentPerPage: 10,
      currentPage: 2,
      lastPage: 5,
      totalItems: 50,
      onPerPageChanged: (_) {},
      onNext: (_) {},
      onPrev: (_) {},
    )));
    await t.pumpAndSettle();
    final sel = t.getSize(
        find.byType(DropdownButtonFormField<PaginationPerPageOption>));
    expect(sel.height, 30);
    expect(sel.width, inInclusiveRange(59, 110));
    final prev = find.bySemanticsLabel('Previous page');
    if (prev.evaluate().isNotEmpty) {
      expect(t.getSize(prev.first).width, closeTo(28, 1)); // Ahem glyph is 1em
    }
    expect(find.text('\u2039'), findsOneWidget);
    expect(find.text('\u203A'), findsOneWidget);
  });

  testWidgets('empty state is pinned top-left under the header', (t) async {
    wide(t);
    await t.pumpWidget(_app(CustomDataTable(
      columns: _cols,
      data: const [],
      perPage: 10,
      currentPage: 1,
      lastPage: 1,
    )));
    await t.pumpAndSettle();
    final tl = t.getTopLeft(find.text('No data'));
    expect(tl.dx, lessThan(400));
  });

  testWidgets('totals label is muted weight 400, numbers keep 500', (t) async {
    wide(t);
    await t.pumpWidget(_app(CustomDataTable(
      columns: _cols,
      data: _rows(),
      perPage: 10,
      currentPage: 1,
      lastPage: 1,
      totalRowByColumnKey: const {'name': 'Total (4 items)', 'price': '100'},
    )));
    await t.pumpAndSettle();
    final label = t.widget<Text>(find.text('Total (4 items)'));
    expect(label.style!.fontWeight, FontWeight.w400);
    final num = t.widget<Text>(find.text('100'));
    expect(num.style!.fontWeight, FontWeight.w500);
  });
}
