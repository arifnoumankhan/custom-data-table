import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/hairline.dart';
import 'table_glyphs.dart';
import 'table_icon_button_face.dart';
import 'table_toolbar_search.dart';

/// Breakpoint below which the table (and this toolbar) is "compact".
const double kTableToolbarCompactBreakpoint = 768;

/// Truncates the active search text for tooltip/semantics labels.
String _defaultActiveLabel(String query) {
  final q = query.length > 40 ? '${query.substring(0, 40)}\u2026' : query;
  return 'Search (filtered by "$q")';
}

/// Internal toolbar of the data table: title, collapsible search, and the
/// action triggers (style picker, column visibility, export).
///
/// Search text lives in [searchController] (owned by the table state); the
/// debounce, trimming and no-op skipping stay in the table: this widget only
/// calls [onSearchChanged] with the RAW text on every change/clear.
///
/// [leadingActions] / [trailingActions] must contain only effective 32x32
/// triggers (no `SizedBox.shrink()` placeholders): they are laid out with the
/// demo gap and counted when capping the expanded search width.
class TableToolbar extends StatefulWidget {
  const TableToolbar({
    super.key,
    this.title,
    this.showSearch = true,
    required this.searchController,
    this.onSearchChanged,
    this.searchHint = 'Search...',
    this.collapsibleSearch = true,
    this.isCompact = false,
    this.leadingActions = const [],
    this.trailingActions = const [],
    this.searchToggleTooltip,
    this.searchActiveLabelBuilder,
    this.searchClearTooltip,
    this.hoverTint,
    this.titleStyle,
    this.horizontalPadding,
    this.showBottomBorder = true,
  });

  /// Title text (14.5 / w500, single line with ellipsis). null = spacer.
  final String? title;

  /// Whether a search affordance exists. Ignored (no search in the toolbar)
  /// when `!collapsibleSearch && isCompact`: the table then renders a
  /// [TableInlineSearchField] row itself (see [searchRowBelowToolbar]).
  final bool showSearch;
  final TextEditingController searchController;

  /// Raw text, on every edit, Escape-clear, clear button, whitespace cleanup.
  final ValueChanged<String>? onSearchChanged;
  final String searchHint;
  final bool collapsibleSearch;

  /// `MediaQuery width < 768` (same value as the table's `isMobile`).
  final bool isCompact;

  /// Triggers placed before the search (style picker).
  final List<Widget> leadingActions;

  /// Triggers placed after the search (column visibility, export).
  final List<Widget> trailingActions;
  final String? searchToggleTooltip;
  final String Function(String query)? searchActiveLabelBuilder;
  final String? searchClearTooltip;

  /// `TableStyleResolved.hoverTint`.
  final Color? hoverTint;
  final TextStyle? titleStyle;

  /// Horizontal padding override (default 16, or 12 when width <= 360).
  final double? horizontalPadding;

  /// 0.5px outlineVariant hairline under the toolbar.
  final bool showBottomBorder;

  /// Pure decision: does the table need a toolbar at all?
  ///
  /// Counts the column-visibility menu (previously ignored) and search on
  /// compact layouts when it is collapsible. Pass *effective* flags: export
  /// only if at least one export callback exists, column menu only if there
  /// are toggleable columns.
  static bool hasToolbar({
    required bool showTitleToolbar,
    required bool hasTitle,
    required bool hasStylePicker,
    required bool hasColumnMenu,
    required bool hasExport,
    required bool showSearch,
    required bool collapsibleSearch,
    required bool isCompact,
  }) {
    if (!showTitleToolbar) return false;
    final searchInToolbar = showSearch && (collapsibleSearch || !isCompact);
    return hasTitle ||
        hasStylePicker ||
        hasColumnMenu ||
        hasExport ||
        searchInToolbar;
  }

  /// Pure decision: should the table render a standalone search row (a
  /// [TableInlineSearchField] with `width: null`, padding 8) between the bulk
  /// bar and the table?
  ///
  /// True on compact layouts when search is not in the toolbar: either
  /// `collapsibleSearch == false`, or the toolbar is hidden
  /// (`showTitleToolbar == false`, legacy behaviour of the old mobile row).
  static bool searchRowBelowToolbar({
    required bool showTitleToolbar,
    required bool showSearch,
    required bool collapsibleSearch,
    required bool isCompact,
  }) {
    if (!showSearch || !isCompact) return false;
    return !collapsibleSearch || !showTitleToolbar;
  }

  @override
  State<TableToolbar> createState() => _TableToolbarState();
}

class _TableToolbarState extends State<TableToolbar> {
  static const Cubic _curve = Cubic(0.16, 1, 0.3, 1);
  static const double _expandedWidth = 280;

  bool _expanded = false;
  final FocusNode _inputFocus = FocusNode(debugLabel: 'cdt-search-input');
  final FocusNode _toggleFocus = FocusNode(debugLabel: 'cdt-search-toggle');
  final FocusNode _clearFocus = FocusNode(debugLabel: 'cdt-search-clear');
  bool _blurCheckScheduled = false;

  bool get _collapsible => widget.showSearch && widget.collapsibleSearch;

  @override
  void initState() {
    super.initState();
    _inputFocus.skipTraversal = true;
    _inputFocus.addListener(_onFocusChange);
    _toggleFocus.addListener(_onFocusChange);
    _clearFocus.addListener(_onFocusChange);
    widget.searchController.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(TableToolbar old) {
    super.didUpdateWidget(old);
    if (old.searchController != widget.searchController) {
      old.searchController.removeListener(_onTextChanged);
      widget.searchController.addListener(_onTextChanged);
    }
    // Breakpoint crossing while expanded and not focused: collapse.
    if (old.isCompact != widget.isCompact && _expanded && !_anyFocus) {
      _expanded = false;
      _inputFocus.skipTraversal = true;
    }
    if (!_collapsible && _expanded) {
      _expanded = false;
    }
  }

  @override
  void dispose() {
    widget.searchController.removeListener(_onTextChanged);
    _inputFocus.removeListener(_onFocusChange);
    _toggleFocus.removeListener(_onFocusChange);
    _clearFocus.removeListener(_onFocusChange);
    _inputFocus.dispose();
    _toggleFocus.dispose();
    _clearFocus.dispose();
    super.dispose();
  }

  bool get _anyFocus =>
      _inputFocus.hasFocus || _toggleFocus.hasFocus || _clearFocus.hasFocus;

  // ---- text / focus plumbing ------------------------------------------

  void _onTextChanged() {
    // External reset (parent set searchQuery to ''): collapse unless the user
    // is interacting. Never expand/focus on external non-empty values.
    if (!_collapsible || !_expanded) return;
    if (widget.searchController.text.isEmpty && !_anyFocus) {
      _scheduleFrame(() {
        if (mounted &&
            _expanded &&
            !_anyFocus &&
            widget.searchController.text.isEmpty) {
          _setExpanded(false);
        }
      });
    }
  }

  void _onFocusChange() {
    if (!_collapsible) return;
    // Programmatic focus on the (always mounted) input expands the search.
    if (_inputFocus.hasFocus && !_expanded) {
      _setExpanded(true);
    }
    _scheduleBlurCheck();
  }

  void _scheduleFrame(VoidCallback cb) {
    WidgetsBinding.instance.addPostFrameCallback((_) => cb());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _scheduleBlurCheck() {
    if (_blurCheckScheduled) return;
    _blurCheckScheduled = true;
    _scheduleFrame(() {
      _blurCheckScheduled = false;
      if (mounted) _evaluateBlur();
    });
  }

  void _evaluateBlur() {
    if (!_collapsible || !_expanded) return;
    if (_anyFocus) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;

    final c = widget.searchController;
    if (c.text.isNotEmpty && c.text.trim().isEmpty) {
      c.clear();
      widget.onSearchChanged?.call('');
    }
    if (c.text.isEmpty || widget.isCompact) {
      _setExpanded(false);
    }
  }

  void _setExpanded(bool value) {
    if (_expanded == value) return;
    setState(() => _expanded = value);
    _inputFocus.skipTraversal = !value;
    // A collapsed field must not keep focus (it would re-expand the search).
    if (!value && _inputFocus.hasFocus) _inputFocus.unfocus();
  }

  void _expandAndFocus() {
    _setExpanded(true);
    _scheduleFrame(() {
      if (mounted && _expanded) _inputFocus.requestFocus();
    });
  }

  /// Clear (if text) + collapse + focus the toggle. Used by the clear button,
  /// Escape on an empty field / from toggle or clear.
  void _closeFromControl() {
    final c = widget.searchController;
    if (c.text.isNotEmpty) {
      c.clear();
      widget.onSearchChanged?.call('');
    }
    _setExpanded(false);
    _scheduleFrame(() {
      if (mounted && !_expanded) _toggleFocus.requestFocus();
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_collapsible || !_expanded || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final c = widget.searchController;
    final composing =
        c.value.composing.isValid && !c.value.composing.isCollapsed;
    if (composing) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_inputFocus.hasFocus && c.text.isNotEmpty) {
        c.clear();
        widget.onSearchChanged?.call('');
      } else {
        _closeFromControl();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onEditingComplete() {
    // >= 768: nothing (debounce already applies). Compact: close quietly.
    if (widget.isCompact && _expanded) {
      _setExpanded(false);
      _scheduleFrame(() {
        if (mounted && !_expanded) _toggleFocus.requestFocus();
      });
    }
  }

  // ---- building ----------------------------------------------------------

  String _toggleLabel(String text) {
    final q = text.trim();
    if (q.isEmpty) return widget.searchToggleTooltip ?? 'Search';
    return (widget.searchActiveLabelBuilder ?? _defaultActiveLabel)(q);
  }

  bool _reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  Widget _buildToggle(BuildContext context, {required bool hidden}) {
    return ListenableBuilder(
      listenable: widget.searchController,
      builder: (context, _) {
        final hasValue = widget.searchController.text.trim().isNotEmpty;
        final label = _toggleLabel(widget.searchController.text);
        final active = hasValue && !_expanded;
        return ExcludeFocus(
          excluding: hidden,
          child: ExcludeSemantics(
            excluding: hidden,
            child: IgnorePointer(
              ignoring: hidden,
              child: TableIconButton(
                icon: Icons.search,
                glyph: TableGlyph.search,
                focusNode: _toggleFocus,
                tooltip: label,
                semanticLabel: label,
                expanded: _expanded,
                active: active,
                badge: active,
                hoverTint: widget.hoverTint,
                onPressed: (_) => _expandAndFocus(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildField({required bool compact}) {
    final mode = !_expanded
        ? TableSearchClearMode.none
        : (compact
            ? TableSearchClearMode.always
            : TableSearchClearMode.whenHasText);
    return TableSearchField(
      controller: widget.searchController,
      focusNode: _inputFocus,
      hintText: widget.searchHint,
      onChanged: (v) => widget.onSearchChanged?.call(v),
      onEditingComplete: _onEditingComplete,
      clearMode: mode,
      showLeadingGlyph: _expanded,
      compactClear: compact,
      clearFocusNode: _clearFocus,
      clearTooltip: widget.searchClearTooltip ?? 'Clear search',
      hoverTint: widget.hoverTint,
      onClearPressed: _closeFromControl,
    );
  }

  /// Desktop collapsible wrap: width 32 -> cap over 180ms, growing toward the
  /// start (the title is Expanded and shrinks).
  Widget _buildDesktopSearch(BuildContext context, double cap) {
    final reduced = _reduced(context);
    final target = _expanded ? cap : TableIconButtonMetrics.size;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: AnimatedContainer(
            duration:
                reduced ? Duration.zero : const Duration(milliseconds: 180),
            curve: _curve,
            width: target,
            height: TableIconButtonMetrics.size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                PositionedDirectional(
                  end: 0,
                  top: 0,
                  width: cap,
                  height: TableIconButtonMetrics.size,
                  child: FocusTraversalOrder(
                    order: const NumericFocusOrder(1),
                    child: IgnorePointer(
                      ignoring: !_expanded,
                      child: ExcludeSemantics(
                        excluding: !_expanded,
                        child: AnimatedOpacity(
                          opacity: _expanded ? 1 : 0,
                          duration: reduced
                              ? Duration.zero
                              : const Duration(milliseconds: 120),
                          curve: Curves.ease,
                          child: _buildField(compact: false),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: FocusTraversalOrder(
                    order: const NumericFocusOrder(3),
                    child: AnimatedOpacity(
                      opacity: _expanded ? 0 : 1,
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 120),
                      curve: Curves.ease,
                      child: _buildToggle(context, hidden: _expanded),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final compact = widget.isCompact;
    final searchInToolbar =
        widget.showSearch && (widget.collapsibleSearch || !compact);

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth <= 360;
        final padH = widget.horizontalPadding ?? (narrow ? 12.0 : 16.0);
        final gap = narrow ? 8.0 : 10.0;

        final actionCount =
            widget.leadingActions.length + widget.trailingActions.length;
        // Space left for the search once title(min 0), gaps and other
        // 32px buttons are accounted for.
        final slots = actionCount + 1; // + title/spacer
        final avail = constraints.maxWidth.isFinite
            ? constraints.maxWidth -
                2 * padH -
                actionCount * TableIconButtonMetrics.size -
                slots * gap
            : _expandedWidth;
        final cap = math.max(
          TableIconButtonMetrics.size,
          math.min(_expandedWidth, avail),
        );

        final titleStyle = widget.titleStyle ??
            (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: cs.onSurface,
              letterSpacing: 0,
            );

        Widget searchSlot = const SizedBox.shrink();
        if (searchInToolbar) {
          if (!widget.collapsibleSearch) {
            searchSlot = TableInlineSearchField(
              controller: widget.searchController,
              onChanged: (v) => widget.onSearchChanged?.call(v),
              hintText: widget.searchHint,
              width: cap,
              clearTooltip: widget.searchClearTooltip ?? 'Clear search',
              hoverTint: widget.hoverTint,
            );
          } else if (compact) {
            searchSlot = _buildToggle(context, hidden: _expanded);
          } else {
            searchSlot = _buildDesktopSearch(context, cap);
          }
        }

        final items = <Widget>[
          ...widget.leadingActions,
          if (searchInToolbar) searchSlot,
          ...widget.trailingActions,
        ];

        final rowChildren = <Widget>[
          Expanded(
            child: widget.title == null
                ? const SizedBox.shrink()
                : Text(
                    widget.title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: titleStyle,
                  ),
          ),
          for (final w in items) ...[SizedBox(width: gap), w],
        ];

        Widget row = Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: rowChildren,
        );

        final takeover = searchInToolbar && widget.collapsibleSearch && compact;
        if (takeover) {
          final reduced = _reduced(context);
          row = AnimatedOpacity(
            opacity: _expanded ? 0 : 1,
            duration:
                reduced ? Duration.zero : const Duration(milliseconds: 120),
            child: IgnorePointer(
              ignoring: _expanded,
              child: ExcludeFocus(
                excluding: _expanded,
                child: ExcludeSemantics(excluding: _expanded, child: row),
              ),
            ),
          );
        }

        Widget content = Padding(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: 13),
          child: SizedBox(height: TableIconButtonMetrics.size, child: row),
        );

        if (takeover) {
          final reduced = _reduced(context);
          content = Stack(
            clipBehavior: Clip.none,
            children: [
              content,
              Positioned.fill(
                left: padH,
                right: padH,
                child: Align(
                  alignment: Alignment.center,
                  child: FocusTraversalGroup(
                    policy: OrderedTraversalPolicy(),
                    child: Focus(
                      canRequestFocus: false,
                      skipTraversal: true,
                      onKeyEvent: _onKey,
                      child: IgnorePointer(
                        ignoring: !_expanded,
                        child: ExcludeSemantics(
                          excluding: !_expanded,
                          child: AnimatedOpacity(
                            opacity: _expanded ? 1 : 0,
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            curve: _curve,
                            child: AnimatedScale(
                              scale: _expanded ? 1 : 0.97,
                              duration: reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                              curve: _curve,
                              child: FocusTraversalOrder(
                                order: const NumericFocusOrder(1),
                                child: _buildField(compact: true),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        if (widget.showBottomBorder) {
          content = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              content,
              SizedBox(
                height: snapHairline(context, 0.5),
                child: ColoredBox(color: cs.outlineVariant),
              ),
            ],
          );
        }
        return content;
      },
    );
  }
}
