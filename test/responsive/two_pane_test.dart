import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

Future<void> _pumpAt(WidgetTester tester, double width, Widget child) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: Size(width, 900)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ResponsiveScope(child: child),
      ),
    ),
  );
}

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
      const SizedBox(
        width: 900,
        child: TwoPane(
          start: _start,
          end: _end,
          startFlex: 1,
          endFlex: 2,
          gap: 0,
        ),
      ),
    );
    // closeTo, not exact equality: RenderFlex's flex distribution lands one
    // ULP off exact doubling here (533.3333333333333 vs ...334), measured —
    // the ratio is right, the bit pattern is not.
    expect(
      _rect(tester, 'end').width,
      closeTo(_rect(tester, 'start').width * 2, 1e-9),
    );
  });

  testWidgets('gap separates the panes in both orientations', (tester) async {
    await _pumpAt(
      tester,
      1000,
      const SizedBox(
        width: 900,
        child: TwoPane(start: _start, end: _end, gap: 24),
      ),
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
    test('a flex below one is rejected', () {
      expect(
        () => TwoPane(start: _start, end: _end, startFlex: 0),
        throwsAssertionError,
      );
    });

    test('a negative gap is rejected', () {
      expect(
        () => TwoPane(start: _start, end: _end, gap: -1),
        throwsAssertionError,
      );
    });
  });
}
