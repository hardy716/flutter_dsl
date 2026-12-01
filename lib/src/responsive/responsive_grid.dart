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
class ResponsiveGrid extends StatelessWidget {
  /// Creates a grid whose column count comes from the window size class.
  const ResponsiveGrid({
    super.key,
    required int compact,
    int? medium,
    int? expanded,
    int? large,
    int? extraLarge,
    double spacing = 0,
    double? runSpacing,
    required List<Widget> children,
  }) : _compact = compact,
       _medium = medium,
       _expanded = expanded,
       _large = large,
       _extraLarge = extraLarge,
       _minItemWidth = null,
       _spacing = spacing,
       _runSpacing = runSpacing,
       // The lint's fix would rename the public `children:` parameter to
       // `_children:`, which cannot be called by name from outside this
       // library — the whole reason the field is private in the first
       // place. See the comment above the field block.
       // ignore: prefer_initializing_formals
       _children = children,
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
  const ResponsiveGrid.extent({
    super.key,
    required double minItemWidth,
    double spacing = 0,
    double? runSpacing,
    required List<Widget> children,
  }) : _compact = null,
       _medium = null,
       _expanded = null,
       _large = null,
       _extraLarge = null,
       _minItemWidth = minItemWidth,
       _spacing = spacing,
       _runSpacing = runSpacing,
       // The lint's fix would rename the public `children:` parameter to
       // `_children:`, which cannot be called by name from outside this
       // library — the whole reason the field is private in the first
       // place. See the comment above the field block.
       // ignore: prefer_initializing_formals
       _children = children,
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
  // on; the constructor parameters already carry the same documentation and
  // are where a caller actually meets it.

  /// Columns at [WindowSize.compact]. Null for [ResponsiveGrid.extent].
  final int? _compact;

  /// Columns at [WindowSize.medium], falling back to [_compact].
  final int? _medium;

  /// Columns at [WindowSize.expanded], falling back to [_medium].
  final int? _expanded;

  /// Columns at [WindowSize.large], falling back to [_expanded].
  final int? _large;

  /// Columns at [WindowSize.extraLarge], falling back to [_large].
  final int? _extraLarge;

  /// The narrowest an item may be. Null for the per-class constructor.
  final double? _minItemWidth;

  /// Horizontal gap between columns.
  final double _spacing;

  /// Vertical gap between rows. Defaults to [_spacing].
  final double? _runSpacing;

  /// The items, in order.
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
      // The children are built by the caller, above this callback, and passed
      // through as the same instances. A resize re-runs the arrangement —
      // that is what LayoutBuilder is — but rebuilds no child. Constructing
      // them in here instead is the mistake ConstraintScope shipped with: it
      // handed Element.updateChild a new instance on every constraint change
      // and force-rebuilt the subtree, 20 rebuilds across 20 within-class
      // resizes.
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
                // Keyed by the item's own index in `children`, not by its
                // position in this row: column counts change, which row an
                // item lands in changes with them, but the item itself does
                // not. Reconciliation without a key matches by position in
                // the immediately enclosing Row's child list, not by parent
                // identity — so when a resize moves two items into the same
                // Row one slides into the other's old slot and is rebuilt as
                // if it had become that other item, even though its own
                // widget instance never changed. The key fixes that for any
                // item whose Row is reused across the resize; one whose Row
                // itself is newly mounted still builds once, same as any
                // other widget appearing for the first time in a tree.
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
      children: <Widget>[
        for (var i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0 && runSpacing > 0) SizedBox(height: runSpacing),
          rows[i],
        ],
      ],
    );
  }
}
