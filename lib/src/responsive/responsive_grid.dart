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
    required int this.compact,
    this.medium,
    this.expanded,
    this.large,
    this.extraLarge,
    this.spacing = 0,
    this.runSpacing,
    required this.children,
  }) : minItemWidth = null,
       assert(compact >= 1, 'A grid needs at least one column.'),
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
    required double this.minItemWidth,
    this.spacing = 0,
    this.runSpacing,
    required this.children,
  }) : compact = null,
       medium = null,
       expanded = null,
       large = null,
       extraLarge = null,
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

  /// Columns at [WindowSize.compact]. Null for [ResponsiveGrid.extent].
  final int? compact;

  /// Columns at [WindowSize.medium], falling back to [compact].
  final int? medium;

  /// Columns at [WindowSize.expanded], falling back to [medium].
  final int? expanded;

  /// Columns at [WindowSize.large], falling back to [expanded].
  final int? large;

  /// Columns at [WindowSize.extraLarge], falling back to [large].
  final int? extraLarge;

  /// The narrowest an item may be. Null for the per-class constructor.
  final double? minItemWidth;

  /// Horizontal gap between columns.
  final double spacing;

  /// Vertical gap between rows. Defaults to [spacing].
  final double? runSpacing;

  /// The items, in order.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final gap = runSpacing ?? spacing;

    final extent = minItemWidth;
    if (extent != null) {
      // The children are built by the caller, above this callback, and passed
      // through as the same instances. A resize re-runs the arrangement —
      // that is what LayoutBuilder is — but rebuilds no child. Constructing
      // them in here instead is the mistake ConstraintScope shipped with: it
      // handed Element.updateChild a new instance on every constraint change
      // and force-rebuilt the subtree, 20 rebuilds across 20 within-class
      // resizes.
      return LayoutBuilder(
        builder: (context, constraints) => _GridRows(
          columns: _columnsForWidth(constraints.maxWidth, extent, spacing),
          spacing: spacing,
          runSpacing: gap,
          children: children,
        ),
      );
    }

    return _GridRows(
      columns: Responsive.value<int>(
        context,
        compact: compact!,
        medium: medium,
        expanded: expanded,
        large: large,
        extraLarge: extraLarge,
      ),
      spacing: spacing,
      runSpacing: gap,
      children: children,
    );
  }
}

/// How many columns of at least [minItemWidth] fit in [width], with [spacing]
/// between them. Never fewer than one.
///
/// A non-finite width yields one column, matching the safety net in
/// `WindowSizeBreakpoints.resolve`: no layout can divide an unbounded space,
/// and one column is the answer that renders rather than throws.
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
              if (column > 0) SizedBox(width: spacing),
              Expanded(
                child: start + column < end
                    ? children[start + column]
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0) SizedBox(height: runSpacing),
          rows[i],
        ],
      ],
    );
  }
}
