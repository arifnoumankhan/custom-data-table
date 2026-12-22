import 'package:flutter/material.dart';

import '../widgets/popover/style_picker_popover.dart';

/// Logical surface tone resolved against a [ColorScheme].
///
/// Using tones (rather than raw colors) keeps presets theme-aware: a single
/// preset works in both light and dark mode without per-mode color tables.
enum TableSurfaceTone {
  /// Fully transparent.
  none,

  /// `colorScheme.surface`.
  surface,

  /// Light overlay on `onSurface` (~3% alpha).
  surfaceFaint,

  /// `colorScheme.surfaceContainerHighest`.
  surfaceHigh,

  /// `colorScheme.primaryContainer` at 30% opacity.
  primaryFaint,

  /// `colorScheme.primaryContainer`.
  primaryContainer,

  /// `colorScheme.secondary` at 12% opacity.
  secondaryFaint,

  /// `colorScheme.primary` — full-color branded headers.
  primary,

  /// `colorScheme.tertiaryContainer` — warm/neutral accent surface.
  tertiaryContainer,
}

/// Visual style preset for [CustomDataTable].
///
/// A preset is an immutable value type capturing every visual decision the
/// table needs to render: row metrics, borders, paddings, header treatment,
/// and the surface tones for header/hover/selection. Concrete colors are
/// resolved against the active [ColorScheme] at build time by
/// [TableStyleResolved.from].
///
/// Built-in presets live on [TableStylePresets]. Callers may construct their
/// own preset for full control.
@immutable
class TableStylePreset {
  /// Stable identifier used for persistence. Must be unique per preset.
  final String id;

  /// Short user-facing label shown in the style picker.
  final String label;

  /// Icon shown in the style picker.
  final IconData icon;

  // ---- Metrics ----

  final double headerHeight;
  final double rowHeight;
  final double cellHorizontalPadding;
  final double cellVerticalPadding;

  // ---- Borders & separators ----

  final bool showRowSeparators;
  final double rowSeparatorWidth;
  final bool showHeaderBottomBorder;
  final double headerBottomBorderWidth;
  final TableSurfaceTone headerBottomBorderTone;
  final BorderRadius outerBorderRadius;

  /// Width of the left accent border on the outer container (0 = disabled).
  final double containerLeftAccentWidth;

  /// Surface tone for the left container accent border.
  final TableSurfaceTone containerLeftAccentTone;

  /// When true, the first data row also shows a row separator (top edge).
  final bool separatorOnFirstRow;

  // ---- Row treatment ----

  final bool stripedRows;

  // ---- Header typography ----

  final FontWeight headerFontWeight;
  final double headerLetterSpacing;
  final bool headerUppercase;

  // ---- Surface tones (resolved by [TableStyleResolved]) ----

  final TableSurfaceTone headerSurface;
  final TableSurfaceTone hoverSurface;
  final TableSurfaceTone selectionSurface;
  final TableSurfaceTone stripeSurface;

  // ---- Chrome details (additive) ----

  /// Width of the outer card border (demo card border, 0.5px).
  final double outerBorderWidth;

  /// When true, the per-row kebab is invisible until the row is hovered or
  /// focused (demo `refined` preset).
  final bool revealRowActionsOnHover;

  /// When true, header sort/funnel icons are dimmed (~45%) until the header
  /// cell is hovered, sorted, filtered or focused (demo `refined` preset).
  final bool dimHeaderIconsUntilHover;

  const TableStylePreset({
    required this.id,
    required this.label,
    required this.icon,
    required this.headerHeight,
    required this.rowHeight,
    required this.cellHorizontalPadding,
    required this.cellVerticalPadding,
    required this.showRowSeparators,
    required this.rowSeparatorWidth,
    required this.showHeaderBottomBorder,
    required this.headerBottomBorderWidth,
    this.headerBottomBorderTone = TableSurfaceTone.none,
    required this.outerBorderRadius,
    this.containerLeftAccentWidth = 0,
    this.containerLeftAccentTone = TableSurfaceTone.none,
    this.separatorOnFirstRow = false,
    required this.stripedRows,
    required this.headerFontWeight,
    required this.headerLetterSpacing,
    required this.headerUppercase,
    required this.headerSurface,
    required this.hoverSurface,
    required this.selectionSurface,
    required this.stripeSurface,
    this.outerBorderWidth = 0.5,
    this.revealRowActionsOnHover = false,
    this.dimHeaderIconsUntilHover = false,
  });

  TableStylePreset copyWith({
    String? id,
    String? label,
    IconData? icon,
    double? headerHeight,
    double? rowHeight,
    double? cellHorizontalPadding,
    double? cellVerticalPadding,
    bool? showRowSeparators,
    double? rowSeparatorWidth,
    bool? showHeaderBottomBorder,
    double? headerBottomBorderWidth,
    TableSurfaceTone? headerBottomBorderTone,
    BorderRadius? outerBorderRadius,
    double? containerLeftAccentWidth,
    TableSurfaceTone? containerLeftAccentTone,
    bool? separatorOnFirstRow,
    bool? stripedRows,
    FontWeight? headerFontWeight,
    double? headerLetterSpacing,
    bool? headerUppercase,
    TableSurfaceTone? headerSurface,
    TableSurfaceTone? hoverSurface,
    TableSurfaceTone? selectionSurface,
    TableSurfaceTone? stripeSurface,
    double? outerBorderWidth,
    bool? revealRowActionsOnHover,
    bool? dimHeaderIconsUntilHover,
  }) {
    return TableStylePreset(
      id: id ?? this.id,
      label: label ?? this.label,
      icon: icon ?? this.icon,
      headerHeight: headerHeight ?? this.headerHeight,
      rowHeight: rowHeight ?? this.rowHeight,
      cellHorizontalPadding: cellHorizontalPadding ?? this.cellHorizontalPadding,
      cellVerticalPadding: cellVerticalPadding ?? this.cellVerticalPadding,
      showRowSeparators: showRowSeparators ?? this.showRowSeparators,
      rowSeparatorWidth: rowSeparatorWidth ?? this.rowSeparatorWidth,
      showHeaderBottomBorder: showHeaderBottomBorder ?? this.showHeaderBottomBorder,
      headerBottomBorderWidth: headerBottomBorderWidth ?? this.headerBottomBorderWidth,
      headerBottomBorderTone: headerBottomBorderTone ?? this.headerBottomBorderTone,
      outerBorderRadius: outerBorderRadius ?? this.outerBorderRadius,
      containerLeftAccentWidth: containerLeftAccentWidth ?? this.containerLeftAccentWidth,
      containerLeftAccentTone: containerLeftAccentTone ?? this.containerLeftAccentTone,
      separatorOnFirstRow: separatorOnFirstRow ?? this.separatorOnFirstRow,
      stripedRows: stripedRows ?? this.stripedRows,
      headerFontWeight: headerFontWeight ?? this.headerFontWeight,
      headerLetterSpacing: headerLetterSpacing ?? this.headerLetterSpacing,
      headerUppercase: headerUppercase ?? this.headerUppercase,
      headerSurface: headerSurface ?? this.headerSurface,
      hoverSurface: hoverSurface ?? this.hoverSurface,
      selectionSurface: selectionSurface ?? this.selectionSurface,
      stripeSurface: stripeSurface ?? this.stripeSurface,
      outerBorderWidth: outerBorderWidth ?? this.outerBorderWidth,
      revealRowActionsOnHover:
          revealRowActionsOnHover ?? this.revealRowActionsOnHover,
      dimHeaderIconsUntilHover:
          dimHeaderIconsUntilHover ?? this.dimHeaderIconsUntilHover,
    );
  }
}

/// Built-in style presets for [CustomDataTable].
class TableStylePresets {
  TableStylePresets._();

  /// Barioo composite look — DEFAULT. Muted uppercase header, airy rows,
  /// primary-tinted hover (no stripes).
  static const TableStylePreset barioo = TableStylePreset(
    id: 'barioo',
    label: 'Barioo',
    icon: Icons.auto_awesome_mosaic_outlined,
    headerHeight: 44,
    rowHeight: 56,
    cellHorizontalPadding: 14,
    cellVerticalPadding: 12,
    showRowSeparators: true,
    rowSeparatorWidth: 0.75,
    showHeaderBottomBorder: true,
    headerBottomBorderWidth: 1,
    outerBorderRadius: BorderRadius.all(Radius.circular(14)),
    stripedRows: false,
    headerFontWeight: FontWeight.w700,
    headerLetterSpacing: 0.8,
    headerUppercase: true,
    headerSurface: TableSurfaceTone.surfaceFaint,
    hoverSurface: TableSurfaceTone.primaryFaint,
    selectionSurface: TableSurfaceTone.primaryContainer,
    stripeSurface: TableSurfaceTone.none,
  );

  /// Dense rows-and-dividers grid for data-heavy admin/report screens.
  static const TableStylePreset classic = TableStylePreset(
    id: 'classic',
    label: 'Classic',
    icon: Icons.table_rows_outlined,
    headerHeight: 42,
    rowHeight: 44,
    cellHorizontalPadding: 10,
    cellVerticalPadding: 8,
    showRowSeparators: true,
    rowSeparatorWidth: 0.5,
    showHeaderBottomBorder: true,
    headerBottomBorderWidth: 1,
    outerBorderRadius: BorderRadius.all(Radius.circular(10)),
    stripedRows: true,
    headerFontWeight: FontWeight.w700,
    headerLetterSpacing: 0.3,
    headerUppercase: false,
    headerSurface: TableSurfaceTone.surfaceHigh,
    hoverSurface: TableSurfaceTone.primaryFaint,
    selectionSurface: TableSurfaceTone.primaryContainer,
    stripeSurface: TableSurfaceTone.surfaceFaint,
  );

  /// Minimal chrome, tight rows — small dialogs & embedded tables.
  static const TableStylePreset compact = TableStylePreset(
    id: 'compact',
    label: 'Compact',
    icon: Icons.density_small_rounded,
    headerHeight: 38,
    rowHeight: 40,
    cellHorizontalPadding: 8,
    cellVerticalPadding: 6,
    showRowSeparators: true,
    rowSeparatorWidth: 0.5,
    showHeaderBottomBorder: true,
    headerBottomBorderWidth: 0.75,
    outerBorderRadius: BorderRadius.all(Radius.circular(8)),
    stripedRows: false,
    headerFontWeight: FontWeight.w600,
    headerLetterSpacing: 0.2,
    headerUppercase: false,
    headerSurface: TableSurfaceTone.none,
    hoverSurface: TableSurfaceTone.primaryFaint,
    selectionSurface: TableSurfaceTone.primaryContainer,
    stripeSurface: TableSurfaceTone.none,
  );

  /// Quiet, modern look: no header fill, medium-weight header, hairline
  /// borders, row actions revealed on hover.
  static const TableStylePreset refined = TableStylePreset(
    id: 'refined',
    label: 'Refined',
    icon: Icons.view_agenda_outlined,
    headerHeight: 40,
    rowHeight: 44,
    cellHorizontalPadding: 14,
    cellVerticalPadding: 10,
    showRowSeparators: true,
    rowSeparatorWidth: 0.5,
    showHeaderBottomBorder: true,
    headerBottomBorderWidth: 0.5,
    outerBorderRadius: BorderRadius.all(Radius.circular(10)),
    stripedRows: false,
    headerFontWeight: FontWeight.w500,
    headerLetterSpacing: 0,
    headerUppercase: false,
    headerSurface: TableSurfaceTone.none,
    hoverSurface: TableSurfaceTone.surfaceFaint,
    selectionSurface: TableSurfaceTone.primaryFaint,
    stripeSurface: TableSurfaceTone.none,
    revealRowActionsOnHover: true,
    dimHeaderIconsUntilHover: true,
  );

  static const List<TableStylePreset> builtIn = [
    barioo,
    classic,
    compact,
    refined,
  ];

  static TableStylePreset? findById(String id) {
    for (final preset in builtIn) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}

/// Concrete colors and metrics derived from a [TableStylePreset] and a
/// [ColorScheme]. Resolved once per build, then consumed by all rendering
/// paths (header, row, cell).
@immutable
class TableStyleResolved {
  final TableStylePreset preset;
  final Color? headerBackgroundColor;
  final Color? hoverBackgroundColor;
  final Color? selectionBackgroundColor;
  final Color? stripeBackgroundColor;
  final Color separatorColor;
  final Color? containerAccentColor;
  final Color headerBottomBorderColor;

  // ---- Additive tokens (all opaque unless noted) ----

  /// Card/table surface. Mirrors `--c-surface`.
  final Color surfaceColor;

  /// Header fill flattened onto [surfaceColor]. Mirrors `--c-header`.
  final Color headerOpaque;

  /// Stripe fill flattened onto [surfaceColor]. Mirrors `--c-stripe`.
  final Color stripeOpaque;

  /// Row hover fill flattened onto [surfaceColor]. Mirrors `--c-hover-flat`.
  final Color hoverOpaque;

  /// Selected-row fill flattened onto [surfaceColor]. Mirrors `--c-sel-flat`.
  final Color selectionOpaque;

  /// Hover scrim over a selected row. Mirrors the demo selected+hover state.
  final Color hoverOnSelectionOpaque;

  /// Translucent hover tint (unflattened) for buttons/menu items. Mirrors `--c-hover-bg`.
  final Color hoverTint;

  /// Neutral hover scrim (onSurface 6%/8%) used over critical/selected rows.
  /// Mirrors the demo neutral hover overlay.
  final Color neutralScrim;

  /// `surfaceContainerHighest` (opaque). Mirrors `--c-surfacehigh` (totals row, expand panel).
  final Color surfaceHighOpaque;

  /// Secondary text. Mirrors `--c-secondary` (#6B7280/#565D68).
  final Color onSurfaceMuted;

  /// Muted icon colour. Mirrors demo `#8A8F98`.
  final Color iconMuted;

  /// Faint icon colour. Mirrors demo `#9AA1AC`.
  final Color iconFaint;

  /// Colour for critical rows with no accent of their own. Mirrors `--c-critical`.
  final Color criticalFallback;

  /// Critical-row tint alpha (0.08 light / 0.16 dark). Mirrors `critTint`.
  final double criticalTintAlpha;

  /// Divider inside popovers/menus. Mirrors `--c-divider` (#EEF0F2).
  final Color popoverDivider;

  /// Popover border. Mirrors `.cdt-popover` border (outlineVariant).
  final Color popoverBorder;

  /// Popover shadow stack. Mirrors `.cdt-popover` box-shadow.
  final List<BoxShadow> popoverShadow;

  /// Dialog shadow stack. Mirrors `.cdt-confirmbox` box-shadow.
  final List<BoxShadow> dialogShadow;

  /// Confirm-dialog barrier. Mirrors `.cdt-confirmwrap` rgba(10,14,20,.4).
  final Color confirmScrim;

  /// Toast fill / text. Mirror `.cdt-toast` (#15181D on #fff, not themed).
  final Color toastBackground;
  final Color toastForeground;

  /// Focus ring inner colour (2px). Mirrors `0 0 0 2px var(--c-surface)`.
  final Color focusRingInner;

  /// Focus ring outer colour (4px). Mirrors `0 0 0 4px var(--c-primary)`.
  final Color focusRingOuter;

  /// Skeleton bar base colour. Mirrors `.cdt-skel` background.
  final Color skeletonBase;

  /// Skeleton shimmer highlight. Mirrors `.cdt-skel` shine.
  final Color skeletonHighlight;

  /// Destructive bulk action (text; border at 35%). Mirrors
  /// `.cdt-bulkbar button.danger` #A3281F (same in both modes).
  final Color dangerColor;

  /// Pagination "Items per page" / "Showing" text. Demo hard-codes #6B7280.
  final Color paginationLabelColor;

  /// Pagination page-number text. Demo hard-codes #565D68.
  final Color paginationPageColor;

  /// Brand colour for links/active items/primary toggles. Mirrors `--c-primary`.
  final Color primaryColor;

  /// True when resolved from a dark ColorScheme.
  final bool isDark;

  const TableStyleResolved({
    required this.preset,
    required this.headerBackgroundColor,
    required this.hoverBackgroundColor,
    required this.selectionBackgroundColor,
    required this.stripeBackgroundColor,
    required this.separatorColor,
    required this.containerAccentColor,
    required this.headerBottomBorderColor,
    this.surfaceColor = const Color(0xFFFFFFFF),
    this.headerOpaque = const Color(0xFFFFFFFF),
    this.stripeOpaque = const Color(0xFFFFFFFF),
    this.hoverOpaque = const Color(0xFFF3F5F8),
    this.selectionOpaque = const Color(0xFFE8F0FC),
    this.hoverOnSelectionOpaque = const Color(0xFFDCE6F7),
    this.hoverTint = const Color(0x0D000000),
    this.neutralScrim = const Color(0x0F000000),
    this.surfaceHighOpaque = const Color(0xFFF3F5F8),
    this.onSurfaceMuted = const Color(0xFF6B7280),
    this.iconMuted = const Color(0xFF8A8F98),
    this.iconFaint = const Color(0xFF9AA1AC),
    this.criticalFallback = const Color(0xFFC4372B),
    this.criticalTintAlpha = 0.08,
    this.popoverDivider = const Color(0xFFEEF0F2),
    this.popoverBorder = const Color(0xFFD7DBE1),
    this.popoverShadow = const [],
    this.dialogShadow = const [],
    this.confirmScrim = const Color(0x660A0E14),
    this.toastBackground = const Color(0xFF15181D),
    this.toastForeground = const Color(0xFFFFFFFF),
    this.focusRingInner = const Color(0xFFFFFFFF),
    this.focusRingOuter = const Color(0xFF1E62D0),
    this.skeletonBase = const Color(0xFFE9ECF0),
    this.skeletonHighlight = const Color(0xE6FFFFFF),
    this.dangerColor = const Color(0xFFA3281F),
    this.paginationLabelColor = const Color(0xFF6B7280),
    this.paginationPageColor = const Color(0xFF565D68),
    this.primaryColor = const Color(0xFF1E62D0),
    this.isDark = false,
  });

  /// Critical row tint for [accent] over [surfaceColor] (opaque). Mirrors
  /// `--c-crit-bg`.
  Color criticalFlat(Color accent) => Color.alphaBlend(
      accent.withValues(alpha: criticalTintAlpha), surfaceColor);

  /// Critical row tint with hover scrim. Mirrors the demo critical+hover state.
  Color criticalHoverFlat(Color accent) =>
      Color.alphaBlend(neutralScrim, criticalFlat(accent));

  factory TableStyleResolved.from(
    TableStylePreset preset,
    ColorScheme colorScheme,
  ) {
    final separatorColor = colorScheme.outlineVariant;
    final dark = colorScheme.brightness == Brightness.dark;
    final surface = colorScheme.surface;
    Color flat(Color? c) => c == null ? surface : Color.alphaBlend(c, surface);
    final headerTone = _resolveTone(preset.headerSurface, colorScheme);
    final hoverTone = _resolveTone(preset.hoverSurface, colorScheme);
    final selTone = _resolveTone(preset.selectionSurface, colorScheme);
    final scrim = colorScheme.onSurface.withValues(alpha: dark ? 0.08 : 0.06);
    final selOpaque = flat(selTone);
    // Demo shadow base rgb(15,20,30) in light; pure shadow colour in dark.
    final shadow = dark ? colorScheme.shadow : const Color(0xFF0F141E);
    return TableStyleResolved(
      surfaceColor: surface,
      headerOpaque: flat(headerTone),
      stripeOpaque: flat(_resolveTone(preset.stripeSurface, colorScheme)),
      hoverOpaque: flat(hoverTone),
      selectionOpaque: selOpaque,
      hoverOnSelectionOpaque: Color.alphaBlend(scrim, selOpaque),
      hoverTint: hoverTone ?? colorScheme.onSurface.withValues(alpha: 0.05),
      neutralScrim: scrim,
      surfaceHighOpaque: colorScheme.surfaceContainerHighest,
      onSurfaceMuted: colorScheme.onSurfaceVariant,
      iconMuted: const Color(0xFF8A8F98), // demo hard-codes (both themes)
      iconFaint: const Color(0xFF9AA1AC), // demo hard-codes (both themes)
      criticalFallback: colorScheme.error,
      criticalTintAlpha: dark ? 0.16 : 0.08,
      popoverDivider: colorScheme.outlineVariant.withValues(alpha: 0.4),
      popoverBorder: colorScheme.outlineVariant,
      popoverShadow: [
        BoxShadow(
            color: shadow.withValues(alpha: dark ? 0.30 : 0.06),
            offset: const Offset(0, 1),
            blurRadius: 2),
        BoxShadow(
            color: shadow.withValues(alpha: dark ? 0.45 : 0.16),
            offset: const Offset(0, 12),
            blurRadius: 24,
            spreadRadius: -8),
      ],
      dialogShadow: [
        BoxShadow(
            color: shadow.withValues(alpha: dark ? 0.30 : 0.08),
            offset: const Offset(0, 2),
            blurRadius: 4),
        BoxShadow(
            color: shadow.withValues(alpha: dark ? 0.50 : 0.28),
            offset: const Offset(0, 24),
            blurRadius: 48,
            spreadRadius: -12),
      ],
      confirmScrim: const Color(0x660A0E14),
      toastBackground: const Color(0xFF15181D),
      toastForeground: const Color(0xFFFFFFFF),
      focusRingInner: surface,
      focusRingOuter: colorScheme.primary,
      // Bar = outlineVariant at .55 opacity (applied by the skeleton);
      // shine = rgba(255,255,255,.9) light / .08 dark.
      skeletonBase: colorScheme.outlineVariant,
      skeletonHighlight:
          dark ? const Color(0x14FFFFFF) : const Color(0xE6FFFFFF),
      primaryColor: colorScheme.primary,
      isDark: dark,
      preset: preset,
      headerBackgroundColor: _resolveTone(preset.headerSurface, colorScheme),
      hoverBackgroundColor: _resolveTone(preset.hoverSurface, colorScheme),
      selectionBackgroundColor: _resolveTone(preset.selectionSurface, colorScheme),
      stripeBackgroundColor: _resolveTone(preset.stripeSurface, colorScheme),
      separatorColor: separatorColor,
      containerAccentColor: preset.containerLeftAccentWidth > 0
          ? _resolveTone(preset.containerLeftAccentTone, colorScheme)
          : null,
      headerBottomBorderColor:
          _resolveTone(preset.headerBottomBorderTone, colorScheme) ?? separatorColor,
    );
  }

  static Color? _resolveTone(TableSurfaceTone tone, ColorScheme cs) {
    switch (tone) {
      case TableSurfaceTone.none:
        return null;
      case TableSurfaceTone.surface:
        return cs.surface;
      case TableSurfaceTone.surfaceFaint:
        return cs.onSurface
            .withValues(alpha: cs.brightness == Brightness.dark ? 0.07 : 0.04);
      case TableSurfaceTone.surfaceHigh:
        return cs.surfaceContainerHighest;
      case TableSurfaceTone.primaryFaint:
        return cs.primaryContainer
            .withValues(alpha: cs.brightness == Brightness.dark ? 0.34 : 0.30);
      case TableSurfaceTone.primaryContainer:
        return cs.primaryContainer;
      case TableSurfaceTone.secondaryFaint:
        return cs.secondary.withValues(alpha: 0.12);
      case TableSurfaceTone.primary:
        return cs.primary;
      case TableSurfaceTone.tertiaryContainer:
        return cs.tertiaryContainer;
    }
  }
}

/// Toolbar control for switching the active [TableStylePreset].
///
/// Stateless — the owner decides what is selected and persists the choice.
class TableStylePicker extends StatelessWidget {
  final TableStylePreset selected;
  final List<TableStylePreset> presets;
  final ValueChanged<TableStylePreset> onChanged;
  final String? tooltip;

  const TableStylePicker({
    super.key,
    required this.selected,
    required this.presets,
    required this.onChanged,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return TableStylePickerButton(
      selected: selected,
      presets: presets,
      onChanged: onChanged,
      tooltip: tooltip,
    );
  }
}
