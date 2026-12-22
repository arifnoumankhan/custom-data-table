import 'package:custom_data_table/src/widgets/popover/table_confirm_toast.dart';
import 'package:custom_data_table/src/widgets/popover/table_popover.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets(
      'popover button borders paint above the surface (Material inside)',
      (t) async {
    await t.pumpWidget(_host(TablePopoverSurface(
      body: TablePopoverButton(label: 'Clear filter', onPressed: () {}),
    )));
    final material = find.descendant(
        of: find.byType(TablePopoverSurface), matching: find.byType(Material));
    final deco =
        find.ancestor(of: material.first, matching: find.byType(DecoratedBox));
    // The opaque surface DecoratedBox is an ancestor of the Material.
    expect(deco, findsWidgets);
    expect(
      find.descendant(
          of: find.byType(Ink), matching: find.text('Clear filter')),
      findsOneWidget,
    );
  });

  testWidgets('confirm dialog ignores Escape and barrier taps', (t) async {
    bool? result;
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => TextButton(
          onPressed: () async => result = await showTableConfirmDialog(ctx,
              title: 'T', message: 'Sure?', confirmLabel: 'Delete'),
          child: const Text('open'),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Sure?'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('Sure?'), findsOneWidget);
    await t.tapAt(const Offset(2, 2));
    await t.pumpAndSettle();
    expect(find.text('Sure?'), findsOneWidget);
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('toast hugs its text (max 420) and disappears', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => TextButton(
          onPressed: () => showTableToast(ctx, 'Copied'),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pump(const Duration(milliseconds: 400));
    final box = find.ancestor(
        of: find.text('Copied'), matching: find.byType(DecoratedBox));
    expect(t.getSize(box.first).width, lessThan(120));
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Copied'), findsNothing);
  });
}
