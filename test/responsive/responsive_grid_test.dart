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

  group('.extent', () {
    testWidgets('fits as many columns as the width allows', (tester) async {
      // 280 minimum, 20 spacing. 600 wide fits two (280+20+280 = 580);
      // 900 fits three (280*3 + 20*2 = 880); 200 fits one, never zero.
      for (final (slot, expectedRows) in <(double, int)>[
        (200, 6), // 1 column
        (600, 3), // 2 columns
        (900, 2), // 3 columns
      ]) {
        await _pumpAt(
          tester,
          1400,
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: slot,
              child: const ResponsiveGrid.extent(
                minItemWidth: 280,
                spacing: 20,
                children: [
                  SizedBox(height: 10),
                  SizedBox(height: 10),
                  SizedBox(height: 10),
                  SizedBox(height: 10),
                  SizedBox(height: 10),
                  SizedBox(height: 10),
                ],
              ),
            ),
          ),
        );
        expect(_rowCount(tester), expectedRows, reason: '${slot}dp slot');
      }
    });

    testWidgets('ignores the window and follows its own slot', (tester) async {
      // A wide window, a narrow slot. A per-class grid would read the window
      // unless wrapped in a ConstraintScope; .extent never does.
      await _pumpAt(
        tester,
        1600,
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            child: ResponsiveGrid.extent(
              minItemWidth: 280,
              children: [SizedBox(height: 10), SizedBox(height: 10)],
            ),
          ),
        ),
      );
      expect(_rowCount(tester), 2, reason: 'one column in a 300dp slot');
    });

    testWidgets('the gaps between columns are counted, not the one after', (
      tester,
    ) async {
      // Two 280 columns and one 20 gap need exactly 580. Measured through
      // the widget rather than a public helper: cells per row is
      // Expanded count divided by Row count.
      int columnsNow() =>
          tester.widgetList<Expanded>(find.byType(Expanded)).length ~/
          _rowCount(tester);

      for (final (slot, expected) in <(double, int)>[
        (200, 1), // narrower than one item, never zero
        (579, 1),
        (580, 2),
        (879, 2),
        (880, 3),
      ]) {
        await _pumpAt(
          tester,
          1000,
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: slot,
              child: const ResponsiveGrid.extent(
                minItemWidth: 280,
                spacing: 20,
                children: [SizedBox(height: 1), SizedBox(height: 1)],
              ),
            ),
          ),
        );
        expect(columnsNow(), expected, reason: '${slot}dp');
      }
    });
  });

  group('asserts', () {
    test('a column count below one is rejected', () {
      expect(
        () => ResponsiveGrid(compact: 0, children: const [SizedBox()]),
        throwsAssertionError,
      );
    });

    test('a non-positive minItemWidth is rejected', () {
      expect(
        () => ResponsiveGrid.extent(
          minItemWidth: 0,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    test('an infinite minItemWidth is rejected', () {
      expect(
        () => ResponsiveGrid.extent(
          minItemWidth: double.infinity,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    test('negative spacing is rejected', () {
      expect(
        () => ResponsiveGrid(
          compact: 1,
          spacing: -1,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    test('a negative runSpacing is rejected on the per-class constructor', () {
      expect(
        () => ResponsiveGrid(
          compact: 1,
          runSpacing: -1,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    test('an infinite runSpacing is rejected on the per-class constructor', () {
      expect(
        () => ResponsiveGrid(
          compact: 1,
          runSpacing: double.infinity,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    test('a negative runSpacing is rejected on .extent', () {
      expect(
        () => ResponsiveGrid.extent(
          minItemWidth: 280,
          runSpacing: -1,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    test('medium below one is rejected', () {
      expect(
        () =>
            ResponsiveGrid(compact: 1, medium: 0, children: const [SizedBox()]),
        throwsAssertionError,
      );
    });

    test('expanded below one is rejected', () {
      expect(
        () => ResponsiveGrid(
          compact: 1,
          expanded: 0,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    test('large below one is rejected', () {
      expect(
        () =>
            ResponsiveGrid(compact: 1, large: 0, children: const [SizedBox()]),
        throwsAssertionError,
      );
    });

    test('extraLarge below one is rejected', () {
      expect(
        () => ResponsiveGrid(
          compact: 1,
          extraLarge: 0,
          children: const [SizedBox()],
        ),
        throwsAssertionError,
      );
    });

    // No test pins the release-mode guard in `_GridRows` that treats a
    // non-positive `columns` as 1 (see the comment in
    // lib/src/responsive/responsive_grid.dart). `_GridRows` is private to
    // that library, so it cannot be constructed directly from this file, and
    // every public path that could hand it a bad count — `compact`,
    // `medium`, `expanded`, `large`, `extraLarge` — is asserted above and
    // trips in this debug test environment before `build` ever runs. The
    // guard only matters in release, where asserts are stripped; there is no
    // way to reach it from a widget test without disabling asserts for the
    // whole suite, which would also defeat every assert test in this file.
  });
}
