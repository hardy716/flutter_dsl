import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// Finds widgets of [type] inside the one [ResponsiveGrid] in the current
/// tree.
///
/// Scoped on purpose, and the only way either helper below ever looks at the
/// tree: an unscoped `find.byType` would silently miscount the moment any
/// fixture that uses this file grows a `Row` or `Expanded` of its own outside
/// the grid under test.
Finder insideGrid(Type type) => find.descendant(
  of: find.byType(ResponsiveGrid),
  matching: find.byType(type),
);

/// How many `Row`s the grid produced — one per run of items.
int rowCount(WidgetTester tester) =>
    tester.widgetList<Row>(insideGrid(Row)).length;

/// The grid's current column count, measured through the widgets it built
/// rather than a public API: cells per row is `Expanded` count divided by
/// `Row` count.
int columnsNow(WidgetTester tester) =>
    tester.widgetList<Expanded>(insideGrid(Expanded)).length ~/
    rowCount(tester);
