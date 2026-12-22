import 'package:flutter/material.dart';

import '../../theme/table_theme.dart';
import '../toolbar/table_glyphs.dart';
import 'table_popover.dart';

/// Export menu entries, in display order.
enum TableExportKind { csv, excel, pdf, print }

extension TableExportKindInfo on TableExportKind {
  String get label => switch (this) {
        TableExportKind.csv => 'Export CSV',
        TableExportKind.excel => 'Export Excel',
        TableExportKind.pdf => 'Export PDF',
        TableExportKind.print => 'Print',
      };

  /// Demo glyph: download for every file export, tag for print.
  TableGlyph get glyph => this == TableExportKind.print
      ? TableGlyph.tag
      : TableGlyph.download;

  IconData get icon => switch (this) {
        TableExportKind.csv => Icons.file_download_outlined,
        TableExportKind.excel => Icons.table_chart_outlined,
        TableExportKind.pdf => Icons.picture_as_pdf_outlined,
        TableExportKind.print => Icons.print_outlined,
      };
}

/// Export popover content (demo `#exportPopover`).
///
/// [available] must only contain kinds whose callback is non-null (csv:
/// `onExportCsv`, excel: `onExportExcel`, pdf: `onExportPdf`, print:
/// `onPrintPdf`); if empty the owner should not render the trigger at all.
/// The popover is closed BEFORE [onSelected] runs.
class ExportPopoverContent extends StatelessWidget {
  const ExportPopoverContent({
    super.key,
    required this.available,
    required this.onSelected,
    this.style,
  });

  final List<TableExportKind> available;
  final ValueChanged<TableExportKind> onSelected;
  final TableStyleResolved? style;

  @override
  Widget build(BuildContext context) {
    final st = tableResolveStyle(context, style);
    final cs = Theme.of(context).colorScheme;
    return TablePopoverSurface(
      style: st,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final kind in available)
            TablePopoverItem(
              style: st,
              onTap: () {
                TablePopoverScope.close(context);
                onSelected(kind);
              },
              child: Row(
                children: [
                  TableGlyphIcon(kind.glyph, size: 18, color: cs.onSurface),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      kind.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: cs.onSurface),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
