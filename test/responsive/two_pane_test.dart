import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

const _start = SizedBox(key: ValueKey('start'), height: 10);
const _end = SizedBox(key: ValueKey('end'), height: 10);

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(ValueKey(key)));

/// The `Row` TwoPane built, scoped to the one `TwoPane` in the tree.
///
/// Unscoped `find.byType(Row)` would silently miscount the moment any
/// fixture in this file grows a `Row` of its own outside the widget under
/// test — the same reason `responsive_grid_test.dart`'s `grid_probe.dart`
/// scopes its finders to `ResponsiveGrid`.
Finder _rowInTwoPane() =>
    find.descendant(of: find.byType(TwoPane), matching: find.byType(Row));

/// Whichever of the two arrangements TwoPane currently built.
///
/// `TwoPane.build` constructs a fresh `Row` or a fresh `Column` every time it
/// runs, so a new instance here is one run of `build` — which is what makes
/// this the witness the crossing counts below are taken on. Scoped to the one
/// `TwoPane` in the tree for the same reason [_rowInTwoPane] is.
Finder _axisInTwoPane() => find.descendant(
  of: find.byType(TwoPane),
  matching: find.byWidgetPredicate((w) => w is Row || w is Column),
);

/// How many times `TwoPane.build` ran across [frames] pumps, each preceded by
/// [step].
///
/// Counted as instance changes of [_axisInTwoPane], not as a child's build
/// count: a pane held at the same widget instance is absorbed by
/// `Element.updateChild`'s identity fast path and reads 0 however often the
/// widget above it reran. The first pump is the baseline and is not counted,
/// so this measures what the *resize* costs.
Future<int> _buildsAcross(
  WidgetTester tester,
  int frames,
  void Function(int frame) step,
) async {
  var axis = tester.widget(_axisInTwoPane());
  var builds = 0;
  for (var frame = 1; frame <= frames; frame++) {
    step(frame);
    await tester.pump();
    final now = tester.widget(_axisInTwoPane());
    if (!identical(now, axis)) {
      builds++;
      axis = now;
    }
  }
  return builds;
}

void main() {
  testWidgets('side by side from the breakpoint, stacked below', (
    tester,
  ) async {
    await pumpAt(tester, 1000, const TwoPane(start: _start, end: _end));
    expect(
      _rect(tester, 'end').left,
      greaterThan(_rect(tester, 'start').left),
      reason: 'expanded is the default breakpoint, so this is a row',
    );

    await pumpAt(tester, 700, const TwoPane(start: _start, end: _end));
    expect(
      _rect(tester, 'end').top,
      greaterThan(_rect(tester, 'start').top),
      reason: 'medium is below the breakpoint, so this is a column',
    );
  });

  testWidgets('both children are always present', (tester) async {
    await pumpAt(tester, 400, const TwoPane(start: _start, end: _end));
    expect(find.byKey(const ValueKey('start')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('end')),
      findsOneWidget,
      reason: 'stacking must not drop a pane',
    );
  });

  testWidgets('flex divides the row', (tester) async {
    await pumpAt(
      tester,
      1000,
      looseWidth(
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
    await pumpAt(
      tester,
      1000,
      looseWidth(900, const TwoPane(start: _start, end: _end, gap: 24)),
    );
    expect(_rect(tester, 'end').left - _rect(tester, 'start').right, 24);

    await pumpAt(tester, 700, const TwoPane(start: _start, end: _end, gap: 24));
    expect(_rect(tester, 'end').top - _rect(tester, 'start').bottom, 24);
  });

  testWidgets('from moves the breakpoint', (tester) async {
    await pumpAt(
      tester,
      700,
      const TwoPane(start: _start, end: _end, from: WindowSize.medium),
    );
    expect(_rect(tester, 'end').left, greaterThan(_rect(tester, 'start').left));
  });

  testWidgets('inside a ConstraintScope it follows the slot', (tester) async {
    // A wide window, a narrow slot: the panes must stack.
    await pumpAt(
      tester,
      1600,
      looseWidth(
        400,
        ConstraintScope(
          builder: (_) => const TwoPane(start: _start, end: _end),
        ),
      ),
    );
    expect(_rect(tester, 'end').top, greaterThan(_rect(tester, 'start').top));
  });

  testWidgets(
    "a resize within one class leaves TwoPane's own widgets untouched, "
    'and crossing the breakpoint rebuilds it',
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
      final rowBeforeResizing = tester.widget<Row>(_rowInTwoPane());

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
        identical(tester.widget<Row>(_rowInTwoPane()), rowBeforeResizing),
        isTrue,
        reason:
            'still medium, so TwoPane must not have rebuilt at all while '
            'the class holds',
      );

      // The other half of the contract: crossing the breakpoint must
      // actually re-lay-out the mounted TwoPane, not just leave it alone.
      // Without this, "rebuilds once per crossing" is only half pinned —
      // every test above pumps a fresh tree with `pumpAt`, which proves
      // nothing about a mounted instance reacting to a live crossing.
      key.currentState!.setWidth(500); // compact: below the medium `from`.
      await tester.pump();
      expect(
        _rowInTwoPane(),
        findsNothing,
        reason: 'crossing below medium must replace the Row with a Column',
      );
    },
  );

  // The documentation site's rebuild table quotes 1 for "TwoPane, when the
  // class changes", and the class dartdoc now quotes it too. The crossing
  // half of the test above does not measure it: it asserts that the `Row` is
  // gone, which a single rebuild and ten of them satisfy equally. These two
  // count it, once against the window's width and once against a slot's,
  // because the dartdoc claims both.
  testWidgets('crossing the window class rebuilds it exactly once', (
    tester,
  ) async {
    final window = GlobalKey<RebuildHarnessState>();
    // Constructed once, outside any build method — see RebuildHarness.
    const tree = ResponsiveScope(
      child: TwoPane(start: _start, end: _end),
    );

    // 835 is medium, so this starts stacked; `from` is left at its default
    // `expanded`, whose lower bound is 840.
    await tester.pumpWidget(
      RebuildHarness(key: window, start: 835, child: tree),
    );
    expect(tester.widget(_axisInTwoPane()), isA<Column>());

    expect(
      await _buildsAcross(tester, 10, (_) => window.currentState!.bump()),
      1,
      reason: 'ten one-pixel steps from 835 cross 840 exactly once',
    );
    expect(
      tester.widget(_axisInTwoPane()),
      isA<Row>(),
      reason: 'and the one rebuild is the one that switched the axis',
    );
  });

  testWidgets('crossing a slot class rebuilds it exactly once', (tester) async {
    // SlotHarness holds the window at 1400 and varies only the slot, so the
    // class TwoPane reads through ConstraintScope is the slot's. `from` is
    // moved to medium so the crossing sits at 600dp, inside the default
    // 800dp test view.
    final slot = GlobalKey<SlotHarnessState>();

    await tester.pumpWidget(
      SlotHarness(
        key: slot,
        start: 605,
        child: ConstraintScope(
          builder: (_) =>
              const TwoPane(start: _start, end: _end, from: WindowSize.medium),
        ),
      ),
    );
    expect(tester.widget(_axisInTwoPane()), isA<Row>());

    expect(
      await _buildsAcross(
        tester,
        10,
        (frame) => slot.currentState!.setWidth(605 - frame.toDouble()),
      ),
      1,
      reason: 'ten one-pixel steps down from 605 cross 600 exactly once',
    );
    expect(tester.widget(_axisInTwoPane()), isA<Column>());
  });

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
