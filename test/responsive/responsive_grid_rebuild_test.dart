// What a resize costs inside a ResponsiveGrid.
//
// `.extent` reads its own constraints, which is where 2.0 already got burned:
// ConstraintScope built its child inside the LayoutBuilder callback, handed
// Element.updateChild a new instance on every constraint change and
// force-rebuilt the subtree — 20 rebuilds across 20 within-class resizes,
// identical whether the subtree read anything at all.
//
// The grid cannot avoid re-running its own layout callback. What it must
// avoid, and what actually costs anything, is rebuilding the children.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// Varies one slot's width while holding the subtree as one widget instance.
class _Slot extends StatefulWidget {
  const _Slot({super.key, required this.start, required this.child});

  final double start;
  final Widget child;

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  late double _width = widget.start;

  void setWidth(double value) => setState(() => _width = value);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: const MediaQueryData(size: Size(1400, 900)),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: ResponsiveScope(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: _width, child: widget.child),
        ),
      ),
    ),
  );
}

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

    final key = GlobalKey<_SlotState>();
    var builds = 0;
    // Constructed once, outside any build method. This is the whole ballgame:
    // a child created inside a build would be a new instance every frame and
    // would rebuild no matter what the grid does.
    final children = <Widget>[
      _Counted(() => builds++),
      _Counted(() => builds++),
      _Counted(() => builds++),
      _Counted(() => builds++),
    ];

    await tester.pumpWidget(
      _Slot(
        key: key,
        start: 600,
        child: ResponsiveGrid.extent(
          minItemWidth: 280,
          spacing: 20,
          children: children,
        ),
      ),
    );
    final base = builds;

    // Twenty one-pixel resizes that never change the column count.
    for (var i = 1; i <= 20; i++) {
      key.currentState!.setWidth(600 + i.toDouble());
      await tester.pump();
    }
    expect(builds - base, 0, reason: 'no child may rebuild on a resize');

    // Crossing into three columns. Assert on the column count, not the row
    // count: four items are two rows at both two and three columns, so a
    // row-count assertion would pass without the crossing ever happening.
    int columnsNow() =>
        tester.widgetList<Expanded>(find.byType(Expanded)).length ~/
        tester.widgetList<Row>(find.byType(Row)).length;
    final columnsBefore = columnsNow();
    final beforeCrossing = builds;

    key.currentState!.setWidth(900);
    await tester.pump();

    expect(columnsNow(), greaterThan(columnsBefore), reason: 'it must cross');
    expect(
      builds - beforeCrossing,
      2,
      reason:
          'the two children whose cell moved to a different Row are '
          'rebuilt; the two that kept their slot are not. Measured, and '
          'identical with ValueKeys on the children — Flutter matches keyed '
          'children within one parent, and these change parent.',
    );
  });

  testWidgets('the per-class grid rebuilds once per class change', (
    tester,
  ) async {
    final key = GlobalKey<_SlotState>();
    var builds = 0;
    // Two children, not one: with a single child its cell never changes
    // position across column counts, so a crossing would not actually be
    // observable through a rebuild count. With two, going from one column
    // to two moves the second child into the first child's Row, which is a
    // different branch of the tree — Flutter mounts it fresh there, which is
    // the one rebuild this test pins. The first child's cell stays at
    // position zero in both arrangements and is matched, not remounted.
    final children = <Widget>[
      _Counted(() => builds++),
      _Counted(() => builds++),
    ];

    await tester.pumpWidget(
      _Slot(
        key: key,
        start: 400,
        child: ConstraintScope(
          builder: (_) =>
              ResponsiveGrid(compact: 1, medium: 2, children: children),
        ),
      ),
    );
    final base = builds;

    for (var i = 1; i <= 20; i++) {
      key.currentState!.setWidth(400 + i.toDouble());
      await tester.pump();
    }
    expect(builds - base, 0, reason: 'still compact, so nothing wakes it');

    final beforeCrossing = builds;
    key.currentState!.setWidth(700); // medium starts at 600dp.
    await tester.pump();
    expect(
      builds - beforeCrossing,
      1,
      reason:
          'crossing into medium changes the column count, which must wake '
          'the one child whose cell moved to a different Row — the half of '
          'this contract the within-class loop above cannot show.',
    );
  });
}
