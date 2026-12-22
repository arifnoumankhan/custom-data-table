import 'package:flutter/material.dart';

/// Stroke glyphs drawn on the demo's 20x20 viewBox (1.6 stroke, round caps
/// and joins), so toolbar / menu artwork matches the HTML reference instead
/// of the heavier Material icons.
enum TableGlyph {
  search,
  columns,
  download,
  close,
  tag,
  edit,
  copy,
  archive,
  power,
  trash,
  lock,
  unlock,
  check,
  inbox,
}

/// Paints a [TableGlyph] at [size] in [color] (defaults to the ambient
/// [IconTheme] colour, like [Icon]).
class TableGlyphIcon extends StatelessWidget {
  const TableGlyphIcon(this.glyph, {super.key, this.size = 18, this.color});

  final TableGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? const Color(0xFF000000);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _GlyphPainter(glyph, c)),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);

  final TableGlyph glyph;
  final Color color;

  static Path _rrect(double x, double y, double w, double h, double r) =>
      Path()..addRRect(RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(r)));

  static Path _circle(double cx, double cy, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));

  /// Quarter-ish arc to the absolute point (x, y) with radius [r].
  static void _arc(Path p, double r, double x, double y,
          {bool large = false, bool cw = true}) =>
      p.arcToPoint(Offset(x, y),
          radius: Radius.circular(r), largeArc: large, clockwise: cw);

  static List<Path> pathsFor(TableGlyph g) {
    switch (g) {
      case TableGlyph.search:
        return [
          _circle(9, 9, 6),
          Path()
            ..moveTo(13.2, 13.2)
            ..lineTo(17.5, 17.5),
        ];
      case TableGlyph.columns:
        return [
          _rrect(3, 4, 4, 12, 1),
          _rrect(8, 4, 4, 12, 1),
          _rrect(13, 4, 4, 12, 1),
        ];
      case TableGlyph.download:
        return [
          Path()
            ..moveTo(10, 3)
            ..lineTo(10, 13)
            ..moveTo(6.5, 9.5)
            ..lineTo(10, 13)
            ..lineTo(13.5, 9.5),
          Path()
            ..moveTo(4, 16.5)
            ..lineTo(16, 16.5),
        ];
      case TableGlyph.close:
        return [
          Path()
            ..moveTo(5.5, 5.5)
            ..lineTo(14.5, 14.5)
            ..moveTo(14.5, 5.5)
            ..lineTo(5.5, 14.5),
        ];
      case TableGlyph.tag:
        return [
          Path()
            ..moveTo(4, 4)
            ..lineTo(10, 4)
            ..lineTo(17, 11)
            ..lineTo(10, 18)
            ..lineTo(3, 11)
            ..close(),
          _circle(7.5, 7.5, 1.2),
        ];
      case TableGlyph.edit:
        return [
          Path()
            ..moveTo(12.5, 4.5)
            ..lineTo(15.5, 7.5)
            ..lineTo(6.5, 16.5)
            ..lineTo(3.5, 16.5)
            ..lineTo(3.5, 13.5)
            ..close(),
        ];
      case TableGlyph.copy:
        final p = Path()..moveTo(4.5, 13);
        p.lineTo(3.5, 13);
        _arc(p, 1, 2.5, 12);
        p.lineTo(2.5, 4);
        _arc(p, 1, 3.5, 3);
        p.lineTo(11.5, 3);
        _arc(p, 1, 12.5, 4);
        p.lineTo(12.5, 5);
        return [_rrect(7, 7, 9, 9, 1.5), p];
      case TableGlyph.archive:
        final p = Path()
          ..moveTo(4.5, 8)
          ..lineTo(4.5, 14.5);
        _arc(p, 1.2, 5.7, 15.7, cw: false);
        p.lineTo(14.3, 15.7);
        _arc(p, 1.2, 15.5, 14.5, cw: false);
        p.lineTo(15.5, 8);
        return [
          _rrect(3, 4, 14, 4, 1),
          p,
          Path()
            ..moveTo(8, 11)
            ..lineTo(12, 11),
        ];
      case TableGlyph.power:
        final p = Path()..moveTo(6, 5.3);
        _arc(p, 6, 14, 5.3, large: true, cw: false);
        return [
          Path()
            ..moveTo(10, 3.5)
            ..lineTo(10, 9.5),
          p,
        ];
      case TableGlyph.trash:
        final lid = Path()
          ..moveTo(4, 6)
          ..lineTo(16, 6)
          ..moveTo(8, 6)
          ..lineTo(8, 4.5);
        _arc(lid, 1, 9, 3.5);
        lid.lineTo(11, 3.5);
        _arc(lid, 1, 12, 4.5);
        lid.lineTo(12, 6);
        final body = Path()
          ..moveTo(6, 6)
          ..lineTo(6.7, 16);
        _arc(body, 1, 7.7, 16.9, cw: false);
        body.lineTo(12.3, 16.9);
        _arc(body, 1, 13.3, 16, cw: false);
        body.lineTo(14, 6);
        return [lid, body];
      case TableGlyph.lock:
        final p = Path()
          ..moveTo(7, 9)
          ..lineTo(7, 6.5);
        _arc(p, 3, 13, 6.5);
        p.lineTo(13, 9);
        return [_rrect(5, 9, 10, 7, 1.5), p];
      case TableGlyph.unlock:
        final p = Path()
          ..moveTo(7, 9)
          ..lineTo(7, 6.5);
        _arc(p, 3, 12.6, 5);
        return [_rrect(5, 9, 10, 7, 1.5), p];
      case TableGlyph.inbox:
        final tray = Path()
          ..moveTo(3, 11)
          ..lineTo(3, 15.5);
        _arc(tray, 1, 4, 16.5, cw: false);
        tray.lineTo(16, 16.5);
        _arc(tray, 1, 17, 15.5, cw: false);
        tray
          ..lineTo(17, 11)
          ..lineTo(13, 11)
          ..lineTo(12, 13)
          ..lineTo(8, 13)
          ..lineTo(7, 11)
          ..close();
        return [
          Path()
            ..moveTo(3, 11)
            ..lineTo(5.5, 4.5)
            ..lineTo(14.5, 4.5)
            ..lineTo(17, 11),
          tray,
        ];
      case TableGlyph.check:
        return [
          Path()
            ..moveTo(4.5, 10.5)
            ..lineTo(8, 14)
            ..lineTo(15.5, 5),
        ];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 20;
    canvas.save();
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    for (final p in pathsFor(glyph)) {
      canvas.drawPath(p, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}
