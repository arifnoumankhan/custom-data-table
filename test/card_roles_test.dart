import 'package:custom_data_table/custom_data_table.dart';
import 'package:custom_data_table/src/utils/card_roles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TableColumn _c(String key, {CardColumnRole role = CardColumnRole.auto, bool builder = false}) =>
    TableColumn(
      key: key,
      header: key,
      cardRole: role,
      customCellBuilder: builder ? (c, v, r, i, ci) => const SizedBox() : null,
    );

List<String> _keys(List<TableColumn> l) => [for (final c in l) c.key];

void main() {
  test('auto: first title, second subtitle, next 3 details, rest under more', () {
    final r = resolveCardRoles([for (final k in 'abcdefgh'.split('')) _c(k)]);
    expect(r.title!.key, 'a');
    expect(r.subtitle!.key, 'b');
    expect(r.chip, isNull);
    expect(_keys(r.visibleDetails), ['c', 'd', 'e']);
    expect(_keys(r.moreDetails), ['f', 'g', 'h']);
  });

  test('status-like key becomes the chip (builder preferred)', () {
    final r = resolveCardRoles(
        [_c('name'), _c('sku'), _c('payment_status'), _c('state', builder: true), _c('qty')]);
    expect(r.chip!.key, 'state');
    expect(r.title!.key, 'name');
    expect(r.subtitle!.key, 'sku');
    expect(_keys(r.visibleDetails), ['payment_status', 'qty']);
  });

  test('camelCase and kebab status keys are recognised', () {
    expect(isStatusLikeKey('paymentStatus'), isTrue);
    expect(isStatusLikeKey('payment-status'), isTrue);
    expect(isStatusLikeKey('is_paid'), isTrue);
    expect(isStatusLikeKey('total_paid'), isFalse);
    expect(isStatusLikeKey('statusbar_x'), isFalse);
    expect(isStatusLikeKey('name'), isFalse);
  });

  test('explicit roles win; hidden columns disappear everywhere', () {
    final r = resolveCardRoles([
      _c('a'),
      _c('b', role: CardColumnRole.title),
      _c('c', role: CardColumnRole.hidden),
      _c('d', role: CardColumnRole.chip),
      _c('e', role: CardColumnRole.subtitle),
      _c('f'),
    ]);
    expect(r.title!.key, 'b');
    expect(r.subtitle!.key, 'e');
    expect(r.chip!.key, 'd');
    expect(_keys(r.visibleDetails), ['a', 'f']);
    expect(r.moreDetails, isEmpty);
  });

  test('fewer than 3 columns: no subtitle, second stays a detail', () {
    final r = resolveCardRoles([_c('a'), _c('b')]);
    expect(r.title!.key, 'a');
    expect(r.subtitle, isNull);
    expect(_keys(r.visibleDetails), ['b']);
  });

  test('a second explicit title becomes a detail, visible count is honoured', () {
    final r = resolveCardRoles([
      _c('a', role: CardColumnRole.title),
      _c('b', role: CardColumnRole.title),
      _c('c'),
      _c('d'),
    ], visibleDetailCount: 1);
    expect(r.title!.key, 'a');
    expect(_keys(r.visibleDetails), ['b']);
    expect(_keys(r.moreDetails), ['c', 'd']);
  });

  test('no columns / only hidden columns', () {
    final r = resolveCardRoles([_c('a', role: CardColumnRole.hidden)]);
    expect(r.title, isNull);
    expect(r.visibleDetails, isEmpty);
  });
}
