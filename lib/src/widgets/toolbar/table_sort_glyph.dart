import 'package:flutter/material.dart';

/// Header sort indicator painted with vector paths (no font dependency, so
/// it never renders as a tofu box). Unsorted = two thin arrows (the demo's
/// `⇅`); sorted = a solid filled triangle pointing up (ascending) or down.
class TableSortGlyph extends StatelessWidget {
  const TableSortGlyph.unsorted({super.key, this.size = 11, required this.color})
      : ascending = null;
  const TableSortGlyph.sorted(
      {super.key, this.size = 11, required this.color, required bool this.ascending});

  /// null = unsorted.
  final bool? ascending;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _SortPainter(ascending, color)),
        ),
      );
}

class _SortPainter extends CustomPainter {
  _SortPainter(this.ascending, this.color);
  final bool? ascending;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()..color = color;
    if (ascending != null) {
      // Solid triangle, ~80% of the box wide, centred.
      final w = s * 0.82, h = s * 0.66;
      final l = (s - w) / 2, t = (s - h) / 2;
      final path = ascending!
          ? (Path()
            ..moveTo(s / 2, t)
            ..lineTo(l + w, t + h)
            ..lineTo(l, t + h))
          : (Path()
            ..moveTo(l, t)
            ..lineTo(l + w, t)
            ..lineTo(s / 2, t + h));
      canvas.drawPath(path..close(), p);
      return;
    }
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final lx = s * 0.30, rx = s * 0.70;
    final top = s * 0.12, bot = s * 0.88, head = s * 0.20;
    // Up arrow (left), down arrow (right).
    canvas.drawLine(Offset(lx, bot), Offset(lx, top), p);
    canvas.drawLine(Offset(lx - head, top + head), Offset(lx, top), p);
    canvas.drawLine(Offset(lx + head, top + head), Offset(lx, top), p);
    canvas.drawLine(Offset(rx, top), Offset(rx, bot), p);
    canvas.drawLine(Offset(rx - head, bot - head), Offset(rx, bot), p);
    canvas.drawLine(Offset(rx + head, bot - head), Offset(rx, bot), p);
  }

  @override
  bool shouldRepaint(_SortPainter o) => o.ascending != ascending || o.color != color;
}
