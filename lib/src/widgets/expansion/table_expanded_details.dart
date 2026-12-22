import 'package:flutter/material.dart';

/// One label/value pair for [TableExpandedDetails].
class TableExpandedField {
  const TableExpandedField({required this.label, this.value, this.valueWidget});

  final String label;
  final String? value;

  /// Overrides [value] when given.
  final Widget? valueWidget;
}

/// Optional helper for `expandedRowBuilder`: a 4-column (2 when the available
/// width is below [narrowBreakpoint]) key/value grid with an optional note.
class TableExpandedDetails extends StatelessWidget {
  const TableExpandedDetails({
    super.key,
    required this.fields,
    this.note,
    this.maxWidth = 720,
    this.wideColumns = 4,
    this.narrowColumns = 2,
    this.narrowBreakpoint = 520,
    this.gap = 14,
    this.fontSize = 12.5,
  });

  final List<TableExpandedField> fields;
  final String? note;
  final double maxWidth;
  final int wideColumns;
  final int narrowColumns;

  /// Available width below which [narrowColumns] is used.
  final double narrowBreakpoint;
  final double gap;
  final double fontSize;

  static String _breakable(String s) {
    // Emulates CSS overflow-wrap:anywhere for long unbroken tokens.
    return s.split(' ').map((t) {
      if (t.length <= 24) return t;
      return t.split('').join('\u200b');
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final hasNote = note != null && note!.isNotEmpty;
    if (fields.isEmpty && !hasNote) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final base = (theme.textTheme.bodyMedium ?? const TextStyle())
        .copyWith(fontSize: fontSize, height: 1.2, letterSpacing: 0);

    return LayoutBuilder(builder: (context, constraints) {
      final avail =
          constraints.hasBoundedWidth ? constraints.maxWidth : maxWidth;
      final cols =
          (avail < narrowBreakpoint ? narrowColumns : wideColumns).clamp(1, 12);
      final rows = <Widget>[];
      for (var i = 0; i < fields.length; i += cols) {
        final cells = <Widget>[];
        for (var j = 0; j < cols; j++) {
          if (j > 0) cells.add(SizedBox(width: gap));
          final idx = i + j;
          cells.add(Expanded(
              child: idx < fields.length
                  ? _cell(fields[idx], base, cs)
                  : const SizedBox.shrink()));
        }
        if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
        rows.add(
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: cells));
      }

      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DefaultTextStyle.merge(
          style: base,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...rows,
              if (hasNote) ...[
                if (rows.isNotEmpty) const SizedBox(height: 10),
                Text(
                  note!,
                  strutStyle: StrutStyle(
                      fontSize: fontSize,
                      height: 18 / fontSize,
                      forceStrutHeight: true),
                  style: base.copyWith(
                      height: 18 / fontSize, color: cs.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _cell(TableExpandedField f, TextStyle base, ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(f.label, style: base.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 2),
        f.valueWidget ??
            Text(_breakable(f.value ?? ''),
                style: base.copyWith(fontWeight: FontWeight.w500)),
      ],
    );
  }
}
