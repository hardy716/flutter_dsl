import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] with the **view** resized to [width], inside a scope.
///
/// Resizing the view rather than only overriding `MediaQuery` is the whole
/// point. An override changes what widgets *read* while the render tree stays
/// at the default 800x600, so any slot wider than 800 is silently clamped and
/// a width assertion measures something other than what it says. Verified: a
/// `.extent` test written the other way reported three rows where two were
/// expected, because its 900dp slot was really 800.
Future<void> _pumpAt(WidgetTester tester, double width, Widget child) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ResponsiveScope(child: child),
    ),
  );
}

/// How many `Row`s the grid produced — one per run of items.
int _rowCount(WidgetTester tester) =>
    tester.widgetList<Row>(find.byType(Row)).length;

void main() {
  const items = [
    SizedBox(key: ValueKey('a')),
    SizedBox(key: ValueKey('b')),
    SizedBox(key: ValueKey('c')),
    SizedBox(key: ValueKey('d')),
  ];

  testWidgets('per-class counts choose the column count', (tester) async {
    for (final (width, expectedRows) in <(double, int)>[
      (400, 4), // compact: 1 column  -> 4 rows
      (700, 2), // medium:  2 columns -> 2 rows
      (1000, 2), // expanded falls back to medium
      (1300, 1), // large:   4 columns -> 1 row
    ]) {
      await _pumpAt(
        tester,
        width,
        const ResponsiveGrid(compact: 1, medium: 2, large: 4, children: items),
      );
      expect(_rowCount(tester), expectedRows, reason: '${width}dp');
    }
  });
}
