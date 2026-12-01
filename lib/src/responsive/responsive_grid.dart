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
         spacing >= 0 && spacing < double.infinity,
         'spacing must be finite and non-negative.',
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
    final columns = Responsive.value<int>(
      context,
      compact: compact!,
      medium: medium,
      expanded: expanded,
      large: large,
      extraLarge: extraLarge,
    );
    return _GridRows(
      columns: columns,
      spacing: spacing,
      runSpacing: gap,
      children: children,
    );
  }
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
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final end = start + columns < children.length
          ? start + columns
          : children.length;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var column = 0; column < columns; column++) ...<Widget>[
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
