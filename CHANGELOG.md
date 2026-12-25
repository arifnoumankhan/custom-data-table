## 0.3.0

**Mobile card view.** Fully backward compatible: every addition is optional and
the default everywhere is still the table, so existing consumers see no change.
See "Mobile card view" in the README.

* **`MobileLayout { table, cards, auto }`** + `CustomDataTable.mobileLayout`, `mobileBreakpoint` (default 600, measured on the table's own available width), `cardLabels`, `cardBuilder`, `cardVisibleDetails` (3) and `onRowTap`.
* **`CustomDataTableScope`** - an app-wide default (layout, breakpoint, labels) set once, e.g. in `MaterialApp.builder`; a table's own `mobileLayout` always wins, so report-style screens can opt out with `MobileLayout.table`.
* **`TableColumn.cardRole`** (`auto`, `title`, `subtitle`, `chip`, `detail`, `hidden`) with automatic assignment: first column title, second subtitle, status-like key chip, next three details, the rest under "Show N more".
* **Card contents**: selection checkbox + select-all, three-dot row menu (same menu as the table), label / value rows, status chip, in-place "Show N more / Show less" (also reveals `expandedRowBuilder` content), left accent bar for `rowAccentBuilder`, row formatting rules, `customCellBuilder` / `valueFormatter` honoured.
* **Sort dropdown** above the cards (sortable columns, asc / desc, "Default" restores the original order). Selection follows the rows by id through a card sort.
* Skeleton cards on first load, dim spinner on reload, the existing empty state, a compact "Totals" panel (replaces the column-aligned footer in card mode).
* `TableRowActionsButton` gets an optional `size` (default 26, unchanged).
* New public types: `MobileLayout`, `CardColumnRole`, `CdtCardLabels`, `TableCardInfo`, `TableCardBuilder`, `CustomDataTableScope`.
* Example app: new "Phone view" toggle in the app bar.

## 0.2.0

Visual redesign of the whole table card. **No breaking API changes**: every new
parameter is optional, no signature or export was removed, persisted
preferences (`SharedPreferences` keys and formats) are unchanged. Visual
defaults change for every consumer.

### Visual changes (all consumers)
* **Card chrome** — rounded outlined card (`outlineVariant`), full-bleed table (the old 16px inset and the tinted toolbar box are gone), `ColorScheme`-based colours throughout.
* **Toolbar** — new title / action toolbar with 32x32 icon buttons and a hairline bottom border.
* **Collapsible search** — search is an icon that expands into the input (Escape clears, then collapses; blur collapses an empty search; an active filter shows a dot on the icon). On phones (<768) it takes over the toolbar row. Set `collapsibleSearch: false` for the always-visible field.
* **Search emission** — the query is trimmed before it reaches `onSearch` / `onSearchChanged` and emissions that do not change the trimmed query are skipped (whitespace-only text counts as empty). The local filter (`isLocalSearch`) also uses the trimmed query. The input itself is never rewritten while typing (whitespace-only text is cleared on blur).
* **Popover menus** — column visibility ("Show all / Hide all / Reset"), export, per-column filter/freeze, row actions and the style picker use one popover primitive (keyboard navigable, one open at a time, focus returns to the trigger). The bulk-action confirmation is a styled dialog and toasts replace the default snack bars. All callbacks and behaviours are unchanged. `TableStylePicker` keeps its constructor.
* **Rows and system columns** — system column order is now expand, checkbox, `#`, actions, then data columns; the actions column stays in the **left sticky zone** like 0.1.x. Widths: expand 36, checkbox 40, `#` 48, actions 56 (the `actionsColumnWidth` default changed from 60 to 56). Rows get hover, selection, striping and a critical tint when `rowAccentBuilder` returns a colour; the severity stripe is now a 3px overlay (it no longer shifts content).
* **Header** — single line with ellipsis and tooltip, idle/active sort icons (painted glyphs, no font dependency) with multi-sort priority digit, funnel / lock "Column Options" trigger, scroll shadow under the header while the body is scrolled.
* **Expansion** — the chevron is a 26x26 rotating button (an `expand_more` icon finder no longer matches). `expandedRowBuilder` content is wrapped in a shell: opaque panel, sticky to the left edge and clamped to the visible width (`expandedRowLayout`), accent bar bridging the row, scrolled into view when opened. Expanded rows are tracked by row id and are **pruned** when the data changes (rows that still exist stay open).
* **Loading and empty** — `isLoading` shows shimmering skeleton rows by default **when there are no rows yet** (first load / empty data); while rows are shown (reload, page change, search) they stay under the dim overlay with the spinner as before. `skeletonLoading: false` always uses the spinner; a `loadingWidget` always wins. The default empty state distinguishes "no data", "no results" and "filters hide everything" and offers **Clear search & filters** (clears the search and all column filters). `emptyStateWidget` still wins.
* **Totals and pagination** — totals strip uses an opaque, sticky-zone aware footer (cells are single line); `showSumTotals` still prints two decimals. Pagination (wraps instead of overflowing; "Showing 0 of 0" whenever no rows are shown): 28px pills, no colon after "Items per page".
* **Presets** — new additive `refined` preset (reveals row actions on hover, dims header icons until hover) next to `barioo`, `classic`, `compact`. Saved style ids that no longer exist fall back to the default.

### Surface polish (matches the HTML demo)
* The card border is now a real 1px outline on all sides (content is inset by it, so it is no longer painted over); hairline widths (0.5 / 0.75) snap to whole device pixels like browsers do (solid 1px at DPR 1).
* Scrolled header shadow is a 1px line plus a faint ~5% falloff; expand chevron is a thin 6x10 painted chevron (`iconMuted`, on-surface on hover).
* Checkbox and `#` columns are left aligned (14px inset, no tabular figures); header icon colours are fixed `iconMuted` / `iconFaint` (#8A8F98 / #9AA1AC in both themes); sort indicators are text glyphs (`⇅`, `▲`, `▼`); the filter funnel no longer adds a 24px box.

### States / footer polish (matches the HTML demo)
* **Skeleton** — bar widths follow the demo per ROW (they vary row to row), bars are `outlineVariant` at 55% opacity with the demo's asymmetric left-to-right shimmer (white .9 light / .08 dark); reduced motion shows a flat bar; the bar inset follows the preset's cell padding (14 / 10 / 8).
* **Empty state** — pinned top-left under the header (shrink-to-fit, max 320) instead of centred; painted inbox glyph in `iconFaint`; line-height 1.2 and weight-400 link; "No rows to show" when rows exist but nothing is searched or filtered (`CdtEmptyStateLabels.noRows`). A custom `emptyStateWidget` is still centred.
* **Bulk bar** — weight-400 labels, no tooltips and no hover/press tint on the buttons, danger red is the `TableStyleResolved.dangerColor` token (#A3281F), 12px count gap, 5px icon gap, "Clear selection" flush with the 16px inset; buttons no longer wrap (the count and clear link wrap instead; buttons scroll sideways as a last resort).
* **Expanded rows** — one separator above (the row's own) and one below the panel (was two above, none below); details use line-height 1.2 and letter-spacing 0.
* **Pagination** — content-sized per-page select (min 59x30, 6px padding), single-angle-quote prev/next in 28px pills, 3px pill gap, demo text colours (`paginationLabelColor`, `paginationPageColor`, `iconFaint`), hover uses the preset hover tint with no ripple (not on the active pill), footer wrap gap 14 with the per-page group shrinking in place. New optional `CustomPaginationControlWidget.style`.
* **Totals** — the first data cell's text label (e.g. "Total (8 items)") is muted weight 400 unless `totalTextStyle` is set.

### Toolbar / popover polish (matches the HTML demo)
* Popover hover fills and the "Clear filter" / "Cancel" borders now paint (the popover `Material` moved inside the opaque surface); hover is a neutral tint, line-height 1.2, letter-spacing 0.
* Painted 1.6-stroke glyphs (search, columns, download, close, tag, edit, copy, archive, power, trash, lock, check) replace the heavier Material icons in the toolbar and menus; menu icons are 18px `onSurface` (no red delete), export uses download/tag. A custom `columnVisibilityIcon` is still honoured.
* Column/export buttons no longer take a primary "open" look; no pressed fill; search badge dot 1px further in.
* Search focus ring is 2px surface gap + 2px primary (border stays 1px); hint uses `secondary`.
* Column menu head/rows match the demo spacing; filter foot is flush; kebab glyph darkens on hover; the row menu opens under the kebab for the left actions column (`anchorDx` 0).
* Confirm dialog: fixed critical fill with a 1px border (both buttons 31px), no autofocus, Escape and barrier taps do nothing. Toast is an overlay pill that hugs its text (max 420, bottom 26, 360ms fade + 14px rise, fixed dark colours, no swipe).
* New additive `TableStyleResolved` tokens: `confirmScrim`, `toastBackground`, `toastForeground`; popover divider/shadow base tuned to the demo.

### New optional parameters
* `collapsibleSearch` (default `true`), `searchToggleTooltip` (`'Search'`), `searchActiveLabelBuilder` (`Search (filtered by "<q>")`), `searchClearTooltip` (`'Clear search'`), `exportTooltip` (default stays `'Export (N columns)'`).
* `skeletonLoading` (default `true`), `selectRowLabel`, `selectAllLabel`, `expandChevronLabelBuilder` (accessibility labels), `PaginationControlLabels.previousPage` / `nextPage`, `expandedRowLayout` (`ExpandedRowLayout.stickyViewport` | `fullWidth`), `emptyStateTitle`, `emptyStateClearLabel`.
* New exports: `ExpandedRowLayout`, `TableExpandedDetails`, `TableExpandedField` (optional key/value grid for `expandedRowBuilder`).
* Theme tokens on `TableStylePreset` / `TableStyleResolved` for the new look (`outerBorderWidth`, `revealRowActionsOnHover`, `dimHeaderIconsUntilHover`, ...); direct `TableStyleResolved(...)` construction keeps compiling.

### Fixes and housekeeping
* Stale tests repaired (the suite referenced removed `orbit` / `pro` presets and old pagination text) and extended: search, expansion, popovers, skeleton/empty states, pagination, frozen columns, system column order, column-visibility persistence and an admin-app "Products" constructor compatibility test.
* The sticky-header path now renders through the same row renderer as frozen tables, so every table gets hover/selection/critical states and `onCellTap` on sticky tables.
* Dark-mode faint surface alphas adjusted; `barioo` dartdoc corrected.
* SDK constraints now state the real floor: Dart `>=3.6.0`, Flutter `>=3.27.0` (previously `>=3.0.0` / `>=3.10.0`, which `intl ^0.20` already made unreachable).

### Migration notes
* **Behaviour changes to be aware of:** `onSearch` / `onSearchChanged` receive the trimmed query and skip repeats; `onCellTap` `colIndex` indexes your own `columns` (system columns are not counted); row-action menu icons are neutral unless `TableAction.color` is set by the caller (or the action is destructive); rows without `id` / `uuid` / `key` use a content hash as their expansion id.
* No code changes are required. If you rely on the old look pin `v0.1.4`.
* Tests that find the old `expand_more` icon, a spinner while loading with no rows (first load), `PopupMenuButton` row menus, or "Show" in pagination must be updated (use `Icons.chevron_right_rounded`, `CdtSkeletonRows`-free assertions or `skeletonLoading: false`, "Items per page").
* The actions column stays in the left sticky zone (as in 0.1.x), now after expand/checkbox/`#`.
* Opt-outs: `collapsibleSearch: false`, `skeletonLoading: false`, `expandedRowLayout: ExpandedRowLayout.fullWidth`, `forceStylePreset` + `defaultStylePreset`.

## 0.1.4

* **Column visibility menu fixes** — resolved width overflow and checkbox reactivity issues. Menu now constrains to 250-300px width with proper wrapping. StatefulBuilder reads fresh `_effectiveColumnVisibility` on each rebuild, ensuring checkboxes and count update immediately when toggled. Action buttons replaced with compact `InkWell` widgets to prevent overflow on narrow screens.
* **Column visibility menu improvements** — reduced font sizes (11px), changed count format from "(X of Y)" to "(X/Y)", wrapped action bar in `Wrap` for responsive layout, added tooltip threshold (30 chars) for long column names.
* **Export column control** — respects column visibility state when exporting; exportable column count displayed in export menu tooltip.

## 0.1.3

* **`CustomDataTable.rowAccentBuilder`** — optional 4px left severity stripe per row (leftmost column section when frozen/special panes are present).
* **`CustomDataTable.forceStylePreset`** — when `true`, `defaultStylePreset` always applies and any style saved via the runtime style picker is ignored (for design-locked screens).
* **Style presets consolidated** — 10 built-in presets reduced to 3 polished ones: `barioo` (new default: uppercase muted header, airy rows), `classic` (dense grid with stripes), `compact` (minimal chrome for dialogs). Saved references to removed presets fall back to the default.
* **Pagination footer redesign** — "Items per page" dropdown, "Showing x–y of N" summary (new **`CustomDataTable.totalItems`** param), and numbered pill page buttons with ellipsis windowing replacing the arrow-only controls. Stacks vertically on narrow layouts.

## 0.1.2

* **`CustomPaginationControlWidget`** — embedded in **`CustomDataTable`** footer row (first/prev/next/last + optional per-page dropdown).
* **`CustomDataTable.perPageOptions`**, **`paginationLabels`**, **`showPerPageDropdown`** — configure page-size choices and localized pagination strings.
* **`CustomDataTable.totalRowByColumnKey`** — footer totals align under the correct data columns when synthetic columns (actions, checkbox, row number) are present.
* **Tests** — widget tests for footer alignment (`totalRowByColumnKey`) and pagination controls.

## 0.1.1

* `CustomDataTable.showTitleToolbar` — when `false`, hides the entire title toolbar (title, style picker, search, export) without changing other toolbar flags.
* `CustomDataTableLight.text` — optional `headingRowHeight`, `dataRowMinHeight`, `dataRowMaxHeight`, `columnSpacing`, and `horizontalMargin`.
* Column reorder drag handler cleanup; removed unused state in the main table widget.

## 0.1.0

* Initial release.
* `CustomDataTable` — feature-rich table with pagination, sorting, row selection, frozen columns, inline editing, column resizing/reordering, bulk actions, virtual scrolling, export hooks, and 10 built-in style presets.
* `CustomDataTableLight` — lean read-only variant for dialogs and detail panels.
* `TableStylePreset` and `TableStyleResolved` — full theming system, light/dark compatible.
* `TableColumn`, `TableAction`, `TableKeys`, `ActionKeys` model classes.
* `TableDensity` enum (compact/comfortable/spacious) convenience presets.
