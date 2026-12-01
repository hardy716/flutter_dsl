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

  testWidgets('a partly filled last row keeps the cell width', (tester) async {
    // Three items, two columns: the second row has one item and one empty
    // cell, so the item must be half the width, not all of it.
    await _pumpAt(
      tester,
      700,
      // Align first. At the root of a test tree the constraints are tight,
      // so a bare SizedBox(width: 600) is forced to the full 800 and every
      // width below is measured against the wrong number. Verified: the
      // single-child test asserted 600 and got 800.
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 600,
          child: ResponsiveGrid(
            compact: 1,
            medium: 2,
            children: [
              SizedBox(key: ValueKey('a'), height: 10),
              SizedBox(key: ValueKey('b'), height: 10),
              SizedBox(key: ValueKey('c'), height: 10),
            ],
          ),
        ),
      ),
    );
    expect(_rowCount(tester), 2);
    expect(
      tester.getSize(find.byKey(const ValueKey('c'))).width,
      tester.getSize(find.byKey(const ValueKey('a'))).width,
      reason: 'the lone item in the last row must not stretch',
    );
  });

  testWidgets('spacing separates columns and runSpacing rows', (tester) async {
    await _pumpAt(
      tester,
      700,
      // Align first. At the root of a test tree the constraints are tight,
      // so a bare SizedBox(width: 600) is forced to the full 800 and every
      // width below is measured against the wrong number. Verified: the
      // single-child test asserted 600 and got 800.
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 600,
          child: ResponsiveGrid(
            compact: 2,
            spacing: 20,
            runSpacing: 40,
            children: [
              SizedBox(key: ValueKey('a'), height: 10),
              SizedBox(key: ValueKey('b'), height: 10),
              SizedBox(key: ValueKey('c'), height: 10),
              SizedBox(key: ValueKey('d'), height: 10),
            ],
          ),
        ),
      ),
    );
    final a = tester.getRect(find.byKey(const ValueKey('a')));
    final b = tester.getRect(find.byKey(const ValueKey('b')));
    final c = tester.getRect(find.byKey(const ValueKey('c')));
    expect(b.left - a.right, 20, reason: 'column gap');
    expect(c.top - a.bottom, 40, reason: 'row gap');
  });

  testWidgets('runSpacing defaults to spacing', (tester) async {
    await _pumpAt(
      tester,
      700,
      // Align first. At the root of a test tree the constraints are tight,
      // so a bare SizedBox(width: 600) is forced to the full 800 and every
      // width below is measured against the wrong number. Verified: the
      // single-child test asserted 600 and got 800.
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 600,
          child: ResponsiveGrid(
            compact: 2,
            spacing: 16,
            children: [
              SizedBox(key: ValueKey('a'), height: 10),
              SizedBox(key: ValueKey('b'), height: 10),
              SizedBox(key: ValueKey('c'), height: 10),
            ],
          ),
        ),
      ),
    );
    final a = tester.getRect(find.byKey(const ValueKey('a')));
    final c = tester.getRect(find.byKey(const ValueKey('c')));
    expect(c.top - a.bottom, 16);
  });

  testWidgets('an empty list renders nothing', (tester) async {
    // Wrapped in an Align on purpose. At the root of a test tree the
    // constraints are tight, and a SizedBox.shrink() given tight constraints
    // fills the whole 800x600 view — this project has already written one
    // wrong assertion that way. The Align loosens them so the measurement
    // means what it looks like it means.
    await _pumpAt(
      tester,
      700,
      const Align(
        alignment: Alignment.topLeft,
        child: ResponsiveGrid(compact: 2, children: <Widget>[]),
      ),
    );
    expect(find.byType(Row), findsNothing);
    expect(tester.getSize(find.byType(ResponsiveGrid)), Size.zero);
  });

  testWidgets('a row is as tall as its tallest child', (tester) async {
    await _pumpAt(
      tester,
      700,
      // Align first. At the root of a test tree the constraints are tight,
      // so a bare SizedBox(width: 600) is forced to the full 800 and every
      // width below is measured against the wrong number. Verified: the
      // single-child test asserted 600 and got 800.
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 600,
          child: ResponsiveGrid(
            compact: 2,
            children: [
              SizedBox(key: ValueKey('short'), height: 10),
              SizedBox(key: ValueKey('tall'), height: 50),
            ],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(Row)).height, 50);
    // crossAxisAlignment.start, so the short one sits at the top rather than
    // being centred against the tall one.
    expect(
      tester.getRect(find.byKey(const ValueKey('short'))).top,
      tester.getRect(find.byKey(const ValueKey('tall'))).top,
    );
  });

  testWidgets('inside a ConstraintScope the per-class grid follows the slot', (
    tester,
  ) async {
    // A wide window, a narrow slot. Without the scope this would read the
    // window and lay out four columns in 300dp.
    await _pumpAt(
      tester,
      1600,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          child: ConstraintScope(
            builder: (_) => const ResponsiveGrid(
              compact: 1,
              medium: 2,
              large: 4,
              children: [SizedBox(height: 10), SizedBox(height: 10)],
            ),
          ),
        ),
      ),
    );
    expect(
      _rowCount(tester),
      2,
      reason: '300dp is compact, so one column and two rows',
    );
  });

  testWidgets('a single child fills its cell', (tester) async {
    await _pumpAt(
      tester,
      700,
      // Align first. At the root of a test tree the constraints are tight,
      // so a bare SizedBox(width: 600) is forced to the full 800 and every
      // width below is measured against the wrong number. Verified: the
      // single-child test asserted 600 and got 800.
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 600,
          child: ResponsiveGrid(
            compact: 1,
            children: [SizedBox(key: ValueKey('a'), height: 10)],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('a'))).width, 600);
  });
}
