// What a resize costs inside a ResponsiveGrid. The two constructors have
// different contracts, pinned by the two tests below:
//
// `.extent` reads its own constraints through a `LayoutBuilder`, which it
// cannot avoid re-running on every constraint change — that callback is how
// it learns the new width at all. What it must avoid, and what actually
// costs anything, is rebuilding the children: that is where 2.0 already got
// burned, when ConstraintScope built its child inside the LayoutBuilder
// callback, handed Element.updateChild a new instance on every constraint
// change and force-rebuilt the subtree — 20 rebuilds across 20 within-class
// resizes, identical whether the subtree read anything at all.
//
// The per-class constructor has no `LayoutBuilder` and depends only on
// `context.windowSize`, so it must not re-run its own `build` at all while
// the class holds — not "rebuild cheaply", but not rebuild. It is only
// expected to rerun when the class actually changes.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'grid_probe.dart';
import 'rebuild_harness.dart';

/// A child that reports every build.
class _Counted extends StatelessWidget {
  const _Counted(this.onBuild);

  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return const SizedBox(height: 10);
  }
}

/// The first `Row` built anywhere inside the one `ResponsiveGrid` in the
/// tree.
///
/// A leaf child's build count is not trusted alone anywhere in this file:
/// a child matched by position and held at the same widget instance skips
/// rebuilding regardless of how often the grid above it reruns its own
/// `build`. That blind spot is not hypothetical — injecting
/// `ResponsiveModel.widthOf(context)` into `ResponsiveGrid`'s per-class
/// branch (an over-broad dependency on the raw width, exactly the bug
/// `ConstraintScope` shipped with in 2.0) left every test in this file
/// passing until this helper was added; see the test below that pins it.
///
/// `_GridRows.build` constructs a fresh `Row` every time it runs, and
/// `ResponsiveGrid.build` constructs a fresh `_GridRows` every time *it*
/// runs — so the `Row` instance changes on **every** rebuild of the grid,
/// whether or not any child beneath it ends up rebuilding too. That makes
/// it a faithful witness of the thing the leaf count cannot see: whether
/// the grid itself reran.
Row _firstRowOf(WidgetTester tester) =>
    tester.widget<Row>(insideGrid(Row).first);

void main() {
  testWidgets('.extent rebuilds no child while the column count holds', (
    tester,
  ) async {
    // Resizes cross 800dp (600 -> 900), so the view itself must be widened.
    // Overriding MediaQuery alone changes what widgets read while the render
    // tree stays at the default 800x600, which would silently clamp the
    // 900dp slot and hide the very crossing this test exists to measure.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1400, 900);
    addTearDown(tester.view.reset);

    final key = GlobalKey<SlotHarnessState>();
    // Counted per child, not as one total: which children rebuild is the
    // whole point of the crossing assertion below, and a total of one is
    // equally consistent with the wrong child having rebuilt. The map was
    // documented in a comment here before it was asserted.
    final builds = <String, int>{'a': 0, 'b': 0, 'c': 0, 'd': 0};
    // Constructed once, outside any build method. This is the whole ballgame:
    // a child created inside a build would be a new instance every frame and
    // would rebuild no matter what the grid does.
    final children = <Widget>[
      for (final name in const <String>['a', 'b', 'c', 'd'])
        _Counted(() => builds[name] = builds[name]! + 1),
    ];

    await tester.pumpWidget(
      SlotHarness(
        key: key,
        start: 600,
        child: ResponsiveGrid.extent(
          minItemWidth: 280,
          spacing: 20,
          children: children,
        ),
      ),
    );
    // The first mount builds every child once; only what a *resize* costs is
    // under test, so the counters start from zero after it.
    builds.updateAll((_, _) => 0);

    // Twenty one-pixel resizes that never change the column count.
    for (var i = 1; i <= 20; i++) {
      key.currentState!.setWidth(600 + i.toDouble());
      await tester.pump();
    }
    expect(builds, {
      'a': 0,
      'b': 0,
      'c': 0,
      'd': 0,
    }, reason: 'no child may rebuild on a resize');

    // Crossing into three columns. Assert on the column count, not the row
    // count: four items are two rows at both two and three columns, so a
    // row-count assertion would pass without the crossing ever happening.
    final columnsBefore = columnsNow(tester);
    builds.updateAll((_, _) => 0);

    key.currentState!.setWidth(900);
    await tester.pump();

    expect(
      columnsNow(tester),
      greaterThan(columnsBefore),
      reason: 'it must cross',
    );
    // Asserted per child below. `a` and `b` keep their
    // position in row 0 and are untouched. `c` moves from row 1 to row 0 —
    // a different `Row` element entirely — so it is mounted fresh there,
    // same as any widget appearing for the first time in a tree; no key
    // changes that, since a key only lets reconciliation recognise a child
    // across a position change *within one parent's own children list*, not
    // across two different parents. `d` stays in row 1 and merely moves from
    // column 2 to column 0 within that same, reused `Row` — the case the
    // cells' keys exist for: without them, reconciliation would match row
    // 1's old column-0 cell (c) against its new column-0 cell (d) purely by
    // position and rebuild `d` as if it had become a different child, even
    // though `d`'s own widget instance never changed. Keyed by `d`'s index
    // in `children` rather than by its column, the reused `Row` recognises
    // it regardless of which column it now sits in, and `d` is skipped too.
    expect(
      builds,
      {'a': 0, 'b': 0, 'c': 1, 'd': 0},
      reason:
          'only the one child whose cell changed parent — c, into a '
          'different Row — needs to rebuild; the one that merely changed '
          'column within the same, reused Row does not',
    );
  });

  testWidgets(
    "a per-class resize within one class leaves the grid's own widgets "
    'untouched',
    (tester) async {
      final key = GlobalKey<SlotHarnessState>();
      var builds = 0;
      // Two children, not one: with a single child its cell never changes
      // position across column counts, so a crossing would not actually be
      // observable through a leaf's rebuild count. With two, going from one
      // column to two moves the second child into the first child's Row,
      // which is a different branch of the tree — Flutter mounts it fresh
      // there, which is the one leaf rebuild this test also pins below. The
      // first child's cell stays at position zero in both arrangements and
      // is matched, not remounted.
      final children = <Widget>[
        _Counted(() => builds++),
        _Counted(() => builds++),
      ];

      await tester.pumpWidget(
        SlotHarness(
          key: key,
          start: 400,
          child: ConstraintScope(
            builder: (_) =>
                ResponsiveGrid(compact: 1, medium: 2, children: children),
          ),
        ),
      );
      final base = builds;
      final rowBeforeResizing = _firstRowOf(tester);

      for (var i = 1; i <= 20; i++) {
        key.currentState!.setWidth(400 + i.toDouble());
        await tester.pump();
      }
      expect(
        identical(_firstRowOf(tester), rowBeforeResizing),
        isTrue,
        reason:
            'still compact, so the grid must not have rebuilt at all — '
            'checked on the Row instance, not a leaf build count, because a '
            'leaf matched by position and instance would read 0 here even '
            'if the grid reran its own build on every pixel',
      );
      expect(builds - base, 0, reason: 'and so no child rebuilt either');

      final rowBeforeCrossing = _firstRowOf(tester);
      final beforeCrossing = builds;
      key.currentState!.setWidth(700); // medium starts at 600dp.
      await tester.pump();

      expect(
        identical(_firstRowOf(tester), rowBeforeCrossing),
        isFalse,
        reason: 'crossing into medium must rebuild the grid',
      );
      expect(
        builds - beforeCrossing,
        1,
        reason:
            'crossing into medium changes the column count, which must wake '
            'the one child whose cell moved to a different Row — the half '
            'of this contract the within-class loop above cannot show',
      );
    },
  );
}
