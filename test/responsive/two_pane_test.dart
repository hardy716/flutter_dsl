import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

/// Pumps [child] with the **view** resized to [width], inside a scope.
///
/// Resizing the view rather than only overriding `MediaQuery` is the whole
/// point: an override changes what widgets *read* while the render tree
/// stays at the default 800x600, so any slot wider than 800 is silently
/// clamped and a width assertion measures something other than what it says.
/// Verified here the hard way: before this fix, the "flex divides the row"
/// test's 900dp pane was actually 800dp, and the resulting one-ULP-off
/// halves got blamed on `RenderFlex` instead of on the fixture. See
/// `responsive_grid_test.dart`'s identical helper, where this was caught the
/// first time.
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

/// A [width]-constrained [child], with the constraint actually loosened.
///
/// At the root of a test tree the constraints are tight, so a bare
/// `SizedBox(width: ...)` is forced to the full test-view width and every
/// width measured below it is measured against the wrong number. Wrapping in
/// [Align] loosens the incoming constraints so the [SizedBox] actually gets
/// to pick its own width.
Widget _looseWidth(double width, Widget child) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(width: width, child: child),
);

const _start = SizedBox(key: ValueKey('start'), height: 10);
const _end = SizedBox(key: ValueKey('end'), height: 10);

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(ValueKey(key)));

void main() {
  testWidgets('side by side from the breakpoint, stacked below', (
    tester,
  ) async {
    await _pumpAt(tester, 1000, const TwoPane(start: _start, end: _end));
    expect(
      _rect(tester, 'end').left,
      greaterThan(_rect(tester, 'start').left),
      reason: 'expanded is the default breakpoint, so this is a row',
    );

    await _pumpAt(tester, 700, const TwoPane(start: _start, end: _end));
    expect(
      _rect(tester, 'end').top,
      greaterThan(_rect(tester, 'start').top),
      reason: 'medium is below the breakpoint, so this is a column',
    );
  });

  testWidgets('both children are always present', (tester) async {
    await _pumpAt(tester, 400, const TwoPane(start: _start, end: _end));
    expect(find.byKey(const ValueKey('start')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('end')),
      findsOneWidget,
      reason: 'stacking must not drop a pane',
    );
  });

  testWidgets('flex divides the row', (tester) async {
    await _pumpAt(
      tester,
      1000,
      _looseWidth(
        900,
        const TwoPane(
          start: _start,
          end: _end,
          startFlex: 1,
          endFlex: 2,
          gap: 0,
        ),
      ),
    );
    // Exact equality, not closeTo: 900 split three ways is 300.0, exactly
    // representable, so doubling it is exact too. Measured.
    expect(_rect(tester, 'end').width, _rect(tester, 'start').width * 2);
  });

  testWidgets('gap separates the panes in both orientations', (tester) async {
    await _pumpAt(
      tester,
      1000,
      _looseWidth(900, const TwoPane(start: _start, end: _end, gap: 24)),
    );
    expect(_rect(tester, 'end').left - _rect(tester, 'start').right, 24);

    await _pumpAt(
      tester,
      700,
      const TwoPane(start: _start, end: _end, gap: 24),
    );
    expect(_rect(tester, 'end').top - _rect(tester, 'start').bottom, 24);
  });

  testWidgets('from moves the breakpoint', (tester) async {
    await _pumpAt(
      tester,
      700,
      const TwoPane(start: _start, end: _end, from: WindowSize.medium),
    );
    expect(_rect(tester, 'end').left, greaterThan(_rect(tester, 'start').left));
  });

  testWidgets('inside a ConstraintScope it follows the slot', (tester) async {
    // A wide window, a narrow slot: the panes must stack.
    await _pumpAt(
      tester,
      1600,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 400,
          child: ConstraintScope(
            builder: (_) => const TwoPane(start: _start, end: _end),
          ),
        ),
      ),
    );
    expect(_rect(tester, 'end').top, greaterThan(_rect(tester, 'start').top));
  });

  testWidgets(
    "a resize within one class leaves TwoPane's own widgets untouched",
    (tester) async {
      // SlotHarness + ConstraintScope, the same combination
      // responsive_grid_rebuild_test.dart uses for its per-class contract:
      // the ambient MediaQuery is held fixed and only the slot's own width
      // changes, so the scope's published windowSize tracks the slot, not
      // the window. `from` is moved to medium so a 700-720dp slot — which
      // stays under the 800dp default test view and so needs no
      // `tester.view` resize — gets a row rather than a stack.
      final key = GlobalKey<SlotHarnessState>();

      await tester.pumpWidget(
        SlotHarness(
          key: key,
          start: 700,
          child: ConstraintScope(
            builder: (_) => const TwoPane(
              start: _start,
              end: _end,
              from: WindowSize.medium,
            ),
          ),
        ),
      );
      final rowBeforeResizing = tester.widget<Row>(find.byType(Row));

      // Twenty one-pixel resizes that stay inside the medium class
      // (600-839dp by default), so nothing should wake TwoPane at all.
      for (var i = 1; i <= 20; i++) {
        key.currentState!.setWidth(700 + i.toDouble());
        await tester.pump();
      }

      // Checked on the Row instance TwoPane builds, not on a leaf child's
      // build count: a leaf held at the same widget instance is absorbed by
      // Element.updateChild's identity fast path and reads 0 rebuilds even
      // if TwoPane itself reran its own build on every pixel of the resize
      // — exactly the blind spot that let an over-broad width dependency
      // through ResponsiveGrid's first rebuild test. `_GridRows`/`TwoPane`
      // both construct a fresh `Row` on every `build`, so the `Row`
      // instance is a faithful witness of whether `TwoPane.build` reran at
      // all, regardless of whether anything beneath it would have shown it.
      expect(
        identical(tester.widget<Row>(find.byType(Row)), rowBeforeResizing),
        isTrue,
        reason:
            'still medium, so TwoPane must not have rebuilt at all while '
            'the class holds',
      );
    },
  );

  group('asserts', () {
    test('a startFlex below one is rejected', () {
      expect(
        () => TwoPane(start: _start, end: _end, startFlex: 0),
        throwsAssertionError,
      );
    });

    test('an endFlex below one is rejected', () {
      expect(
        () => TwoPane(start: _start, end: _end, endFlex: 0),
        throwsAssertionError,
      );
    });

    test('a negative gap is rejected', () {
      expect(
        () => TwoPane(start: _start, end: _end, gap: -1),
        throwsAssertionError,
      );
    });

    test('an infinite gap is rejected', () {
      expect(
        () => TwoPane(start: _start, end: _end, gap: double.infinity),
        throwsAssertionError,
      );
    });
  });
}
