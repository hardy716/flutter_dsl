import 'package:flutter/widgets.dart';

import 'responsive.dart';

/// A grid of equal-width columns whose count adapts on its own.
///
/// Two ways to decide the count, one layout:
///
/// ```dart
/// // By window size class, cascading like Responsive.value: compact is
/// // required and anything omitted falls back to the nearest smaller class.
/// ResponsiveGrid(compact: 1, medium: 2, large: 4, children: cards)
///
/// // By minimum item width — fits as many columns as will hold it.
/// ResponsiveGrid.extent(minItemWidth: 280, children: cards)
/// ```
///
/// Reach for [ResponsiveGrid.extent] first. A grid of cards rarely wants
/// "three columns"; it wants "cards no narrower than 280", and stated that
/// way it is right in every slot without the caller thinking about it —
/// including inside a 300dp sidebar on a 1600dp window.
///
/// Needs a bounded width: the cells are [Expanded], which has nothing to
/// divide inside a horizontal scroll view.
///
/// ### What a resize costs
///
/// The two constructors have different contracts. Both are measured in
/// `test/responsive/responsive_grid_rebuild_test.dart`.
///
/// The per-class form reads the window size class and nothing else — never a
/// width — so a resize that stays inside one class does not re-run its own
/// `build` at all: **0** across 20 one-pixel resizes. That number is taken
/// on the [Row] it constructs, not on a child's build count, because a child
/// held at the same widget instance reads 0 however often the widget above
/// it reran. Crossing into another class rebuilds the grid, and wakes only
/// the children whose cell moved to a different [Row] — one of two, in that
/// test.
///
/// [ResponsiveGrid.extent] re-runs its [LayoutBuilder] callback on every
/// constraint change, because that callback is how it learns the new width.
/// What it does not do is rebuild children: across 20 one-pixel resizes that
/// leave the column count alone, **0** of four children rebuild. Crossing
/// from two columns to three rebuilds **one** of the four, the one whose
/// cell changed parent; each cell is keyed by the child's index in
/// `children`, so a child that merely changes column inside a reused [Row]
/// is recognised there and skipped.
///
/// Inside a [ConstraintScope] the per-class form resolves against the slot
/// rather than the window. `.extent` does not read a scope at all — its
/// constraints already are the slot.
class ResponsiveGrid extends StatelessWidget {
  /// Creates a grid whose column count comes from the window size class.
  ///
  /// [compact] is the column count below the first breakpoint; it is the
  /// only one of the five required. [medium], [expanded], [large], and
  /// [extraLarge] each set the count from that class upward, falling back
  /// to the nearest smaller class actually supplied — set [medium] alone
  /// and every class from medium up uses it, the same cascade
  /// `Responsive.value` uses.
  ///
  /// [spacing] is the horizontal gap between columns. [runSpacing] is the
  /// vertical gap between rows, defaulting to [spacing] when omitted.
  ///
  /// [children] are the items, in order.
  const ResponsiveGrid({
    super.key,
    required int compact,
    int? medium,
    int? expanded,
    int? large,
    int? extraLarge,
    double spacing = 0,
    double? runSpacing,
    required this._children,
  }) : _compact = compact,
       _medium = medium,
       _expanded = expanded,
       _large = large,
       _extraLarge = extraLarge,
       _minItemWidth = null,
       _spacing = spacing,
       _runSpacing = runSpacing,
       assert(compact >= 1, 'compact must be at least one column.'),
       assert(
         medium == null || medium >= 1,
         'medium must be at least one column.',
       ),
       assert(
         expanded == null || expanded >= 1,
         'expanded must be at least one column.',
       ),
       assert(
         large == null || large >= 1,
         'large must be at least one column.',
       ),
       assert(
         extraLarge == null || extraLarge >= 1,
         'extraLarge must be at least one column.',
       ),
       assert(
         spacing >= 0 && spacing < double.infinity,
         'spacing must be finite and non-negative.',
       ),
       assert(
         runSpacing == null ||
             (runSpacing >= 0 && runSpacing < double.infinity),
         'runSpacing must be finite and non-negative.',
       );

  /// Creates a grid that fits as many columns of at least [minItemWidth] as
  /// the available width allows.
  ///
  /// [minItemWidth] is the narrowest an item may be; the grid fits as many
  /// columns of at least this width as its own slot allows, never fewer
  /// than one.
  ///
  /// [spacing] is the horizontal gap between columns. [runSpacing] is the
  /// vertical gap between rows, defaulting to [spacing] when omitted.
  ///
  /// [children] are the items, in order.
  const ResponsiveGrid.extent({
    super.key,
    required double minItemWidth,
    double spacing = 0,
    double? runSpacing,
    required this._children,
  }) : _compact = null,
       _medium = null,
       _expanded = null,
       _large = null,
       _extraLarge = null,
       _minItemWidth = minItemWidth,
       _spacing = spacing,
       _runSpacing = runSpacing,
       assert(
         minItemWidth > 0 && minItemWidth < double.infinity,
         'minItemWidth must be finite and greater than zero.',
       ),
       assert(
         spacing >= 0 && spacing < double.infinity,
         'spacing must be finite and non-negative.',
       ),
       assert(
         runSpacing == null ||
             (runSpacing >= 0 && runSpacing < double.infinity),
         'runSpacing must be finite and non-negative.',
       );

  // Private, not merely undocumented: the cascade below — compact required,
  // every other class falling back to the nearest smaller one supplied, six
  // of these nine permanently null in whichever constructor did not set
  // them — is a constructor-time contract, not a readable shape. A public
  // field publishes that union to every caller as something to pattern-match
  // on; the constructor parameters already carry the same documentation,
  // moved there because dartdoc does not publish docs attached to a private
  // field, and are where a caller actually meets it.

  final int? _compact;
  final int? _medium;
  final int? _expanded;
  final int? _large;
  final int? _extraLarge;
  final double? _minItemWidth;
  final double _spacing;
  final double? _runSpacing;
  final List<Widget> _children;

  @override
  Widget build(BuildContext context) {
    if (_children.isEmpty) return const SizedBox.shrink();
    final gap = _runSpacing ?? _spacing;
    Widget gridRows(int columns) => _GridRows(
      columns: columns,
      spacing: _spacing,
      runSpacing: gap,
      children: _children,
    );

    final extent = _minItemWidth;
    if (extent != null) {
      // `_children` was built by the caller, above this widget entirely,
      // before this build() ever ran — there is no callback here that could
      // reconstruct a child the way ConstraintScope's builder once did. What
      // this callback decides, on every constraint change, is only how many
      // columns to split the same `_children` list into; a resize re-runs
      // that arrangement but passes the same child instances through every
      // time, so no child rebuilds.
      return LayoutBuilder(
        builder: (context, constraints) =>
            gridRows(_columnsForWidth(constraints.maxWidth, extent, _spacing)),
      );
    }

    return gridRows(
      Responsive.value<int>(
        context,
        compact: _compact!,
        medium: _medium,
        expanded: _expanded,
        large: _large,
        extraLarge: _extraLarge,
      ),
    );
  }
}

/// How many columns of at least [minItemWidth] fit in [width], with [spacing]
/// between them. Never fewer than one.
///
/// A non-finite [width] still yields one column, but that does not make the
/// widget usable in an unbounded context — the class doc's "needs a bounded
/// width" is unconditional. The cells are [Expanded], and [Expanded] raises
/// its own assertion on an infinite main-axis constraint no matter how many
/// columns are chosen: pumping [ResponsiveGrid.extent] inside a horizontal
/// `ListView` still throws `BoxConstraints forces an infinite width` out of
/// `RenderFlex._computeSizes`, one column or not. What this branch actually
/// prevents is this function's own arithmetic failing first and less usefully
/// — `double.infinity.floor()` throws `Unsupported operation: Infinity or
/// NaN toInt` — so the guard only changes which of the two errors a caller
/// who violates the width requirement sees.
///
/// Private on purpose. An earlier draft marked it `@visibleForTesting` and
/// exported it, which does not keep it out of the published API — verified
/// against the generated `index.json`, where it appeared as a public
/// top-level function. The boundaries it encodes are tested through the
/// widget instead.
int _columnsForWidth(double width, double minItemWidth, double spacing) {
  if (!width.isFinite || width <= 0) return 1;
  final fit = ((width + spacing) / (minItemWidth + spacing)).floor();
  return fit < 1 ? 1 : fit;
}

/// Splits [children] into rows of [columns] equal-width cells.
///
/// A partly filled last row is padded with empty cells, so three items in a
/// four-column grid keep their width instead of stretching to fill. That is
/// the behaviour [Wrap] does not give, and the reason this is not a [Wrap].
class _GridRows extends StatelessWidget {
  const _GridRows({
    required this.columns,
    required this.spacing,
    required this.runSpacing,
    required this.children,
  });

  final int columns;
  final double spacing;
  final double runSpacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // A non-positive count cannot come from a developer who heeded the
    // asserts above, but asserts are stripped in release. Without this
    // guard a zero or negative `columns` never advances `start`, appending
    // rows to `build` forever instead of returning — a hang is worse than a
    // grid that quietly renders one column, the same trade-off
    // `WindowSizeBreakpoints.resolve` already makes for a non-finite width.
    final safeColumns = columns < 1 ? 1 : columns;
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += safeColumns) {
      final end = start + safeColumns < children.length
          ? start + safeColumns
          : children.length;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var column = 0; column < safeColumns; column++) ...<Widget>[
              if (column > 0 && spacing > 0) SizedBox(width: spacing),
              if (start + column < end)
                // Keyed by the item's index in `children` at this build,
                // not by its position in this row: column counts change,
                // which row an item lands in changes with them, but the item
                // itself does not. Reconciliation without a key matches by
                // position in the immediately enclosing Row's child list,
                // not by parent identity — so when a resize moves two items
                // into the same Row, one slides into the other's old slot
                // and is rebuilt as if it had become that other item, even
                // though its own widget instance never changed. The key
                // fixes that for any item whose Row is reused across the
                // resize; one whose Row itself is newly mounted still builds
                // once, same as any other widget appearing for the first
                // time in a tree.
                //
                // This key tracks a *slot*, not the item's own identity — it
                // is the item's index, not a key the item itself carries. A
                // resize never changes which index an item sits at, so that
                // is exactly what a resize needs. Reordering `children`
                // between builds does change it, and in that case this key
                // buys nothing beyond what no key would: measured by
                // reordering three keyed children, the two whose position
                // changed are remounted with fresh `State`, identically with
                // or without this key. A caller who reorders and wants
                // `Column`-like `State` preservation across that reorder
                // needs to give each item its own key; this one does not
                // infer one from the item, so it cannot provide that.
                Expanded(
                  key: ValueKey(start + column),
                  child: children[start + column],
                )
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // min, not the default max: otherwise, inside a parent that hands this
      // widget more vertical room than its rows need but still bounds it —
      // a fixed-height Card, say — the Column would stretch to fill that
      // height instead of sizing to its content. Matches `TwoPane`'s stacked
      // `Column` in two_pane.dart, which carries the identical fix for the
      // identical reason; the two previously disagreed with no comment on
      // either side saying which was right.
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0 && runSpacing > 0) SizedBox(height: runSpacing),
          rows[i],
        ],
      ],
    );
  }
}
