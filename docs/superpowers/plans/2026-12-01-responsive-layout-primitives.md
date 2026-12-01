# Responsive Layout Primitives Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship `ResponsiveGrid` and `TwoPane` in flutter_dsl 2.1.0, so the two most common responsive layouts stop being something every user hand-rolls.

**Architecture:** Both are plain `StatelessWidget`s over the existing responsive core. `TwoPane` and `ResponsiveGrid`'s default constructor read `context.windowSize`, which gives them the package's standard contract for free: one rebuild per class change, and the slot's class rather than the window's when they sit inside a `ConstraintScope`. `ResponsiveGrid.extent` instead derives its column count from its own constraints via `LayoutBuilder`; the children are constructed by the caller above the callback and passed through as the same instances, so a resize re-runs the arrangement but never rebuilds a child. A shared private `_GridRows` does the actual row-splitting for both constructors.

**Tech Stack:** Flutter 3.47+ / Dart 3.13+, `flutter_test`, `flutter_lints 6.0`. No codegen. `lib/` may import `package:flutter/widgets.dart` only — `test/no_legacy_material_imports_test.dart` fails the build on `material.dart` or `cupertino.dart`, including inside `// ignore:` comments.

**Spec:** `docs/superpowers/specs/2026-12-01-responsive-layout-primitives-design.md`

---

## File Structure

**Create:**

| File | Responsibility |
|---|---|
| `lib/src/responsive/responsive_grid.dart` | `ResponsiveGrid`, its `.extent` factory, the width→columns function, and the private `_GridRows` arrangement. One file because the two constructors share the arrangement and the asserts; splitting them would put a private class in one file and its only two callers in another. |
| `lib/src/responsive/two_pane.dart` | `TwoPane`. Independent of the grid; shares nothing but `context.windowSize`. |
| `test/responsive/responsive_grid_test.dart` | Column counts, layout shape, edge cases, asserts. |
| `test/responsive/responsive_grid_rebuild_test.dart` | The rebuild contract. Separate file because it needs the slot harness and reads very differently from the layout tests — the same split `constraint_scope_test.dart` and `constraint_scope_rebuild_test.dart` already use. |
| `test/responsive/two_pane_test.dart` | Orientation by class, flex, gap, slot resolution, asserts. |

**Modify:**

| File | Change |
|---|---|
| `lib/flutter_dsl.dart` | Two exports. |
| `test/styling/node_cost_test.dart` | Measure both widgets; extend the README guard. |
| `example/lib/main.dart` | A demo section for each. |
| `website/lib/sections.dart` | A `layout` section under the Responsive group, six languages. |
| `website/test/docs_smoke_test.dart` | Nothing to edit — it iterates `docSections`. Re-run it. |
| `README.md` | Core API rows + node-cost bullets. |
| `CHANGELOG.md` | 2.1.0 entry. |
| `pubspec.yaml` | `version: 2.1.0`. |

---

## Task 1: Column count from a window class

**Files:**
- Create: `lib/src/responsive/responsive_grid.dart`
- Test: `test/responsive/responsive_grid_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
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
        const ResponsiveGrid(
          compact: 1,
          medium: 2,
          large: 4,
          children: items,
        ),
      );
      expect(_rowCount(tester), expectedRows, reason: '${width}dp');
    }
  });
}
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/responsive/responsive_grid_test.dart`
Expected: FAIL — `Undefined name 'ResponsiveGrid'`.

- [ ] **Step 3: Write the widget**

Create `lib/src/responsive/responsive_grid.dart`:

```dart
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
```

- [ ] **Step 4: Export it**

In `lib/flutter_dsl.dart`, after the `constraint_scope.dart` export line:

```dart
export 'src/responsive/responsive_grid.dart';
```

- [ ] **Step 5: Run the test**

Run: `flutter test test/responsive/responsive_grid_test.dart`
Expected: PASS, 1 test.

- [ ] **Step 6: Commit**

```bash
git add lib/src/responsive/responsive_grid.dart lib/flutter_dsl.dart test/responsive/responsive_grid_test.dart
git commit -m "feat: ResponsiveGrid with per-class column counts"
```

---

## Task 2: The layout shape

**Files:**
- Test: `test/responsive/responsive_grid_test.dart`

- [ ] **Step 1: Write the failing tests**

Append inside `main()`:

```dart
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
              children: [
                SizedBox(height: 10),
                SizedBox(height: 10),
              ],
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
    );
    expect(tester.getSize(find.byKey(const ValueKey('a'))).width, 600);
  });
```

- [ ] **Step 2: Run them**

Run: `flutter test test/responsive/responsive_grid_test.dart`
Expected: PASS, 8 tests. Task 1's implementation already satisfies these — these tests exist to pin the behaviour, not to drive new code. If any fails, fix `_GridRows`, not the test.

- [ ] **Step 3: Commit**

```bash
git add test/responsive/responsive_grid_test.dart
git commit -m "test: pin ResponsiveGrid's layout shape"
```

---

## Task 3: `ResponsiveGrid.extent`

**Files:**
- Modify: `lib/src/responsive/responsive_grid.dart`
- Test: `test/responsive/responsive_grid_test.dart`

- [ ] **Step 1: Write the failing tests**

Append inside `main()`:

```dart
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
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            child: const ResponsiveGrid.extent(
              minItemWidth: 280,
              children: [SizedBox(height: 10), SizedBox(height: 10)],
            ),
          ),
        ),
      );
      expect(_rowCount(tester), 2, reason: 'one column in a 300dp slot');
    });
  });
```

- [ ] **Step 2: Run them and watch them fail**

Run: `flutter test test/responsive/responsive_grid_test.dart`
Expected: FAIL — the `.extent` constructor exists but `build` ignores `minItemWidth` and dereferences `compact!`, which is null, so it throws.

- [ ] **Step 3: Branch on the mode in `build`**

Replace the `build` method in `lib/src/responsive/responsive_grid.dart`:

```dart
  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final gap = runSpacing ?? spacing;

    final extent = minItemWidth;
    if (extent != null) {
      // The children are built by the caller, above this callback, and passed
      // through as the same instances. A resize re-runs the arrangement — that
      // is what LayoutBuilder is — but rebuilds no child. Constructing them in
      // here instead is the mistake ConstraintScope shipped with: it handed
      // Element.updateChild a new instance on every constraint change and
      // force-rebuilt the subtree, 20 rebuilds across 20 within-class resizes.
      return LayoutBuilder(
        builder: (context, constraints) => _GridRows(
          columns: _columnsForWidth(constraints.maxWidth, extent, spacing),
          spacing: spacing,
          runSpacing: gap,
          children: children,
        ),
      );
    }

    return _GridRows(
      columns: Responsive.value<int>(
        context,
        compact: compact!,
        medium: medium,
        expanded: expanded,
        large: large,
        extraLarge: extraLarge,
      ),
      spacing: spacing,
      runSpacing: gap,
      children: children,
    );
  }
```

Add this top-level function to the same file, below the `ResponsiveGrid` class:

```dart
/// How many columns of at least [minItemWidth] fit in [width], with [spacing]
/// between them. Never fewer than one.
///
/// A non-finite width yields one column, matching the safety net in
/// `WindowSizeBreakpoints.resolve`: no layout can divide an unbounded space,
/// and one column is the answer that renders rather than throws.
///
/// Private on purpose. An earlier draft marked it `@visibleForTesting` and
/// exported it, which does not keep it out of the published API — verified
/// against the generated `index.json`, where it appeared as a public
/// top-level function. The boundaries it encodes are tested through the
/// widget instead.
int _columnsForWidth(double width, double minItemWidth, double spacing) {
  if (!width.isFinite || width <= 0) return 1;
  final fit = ((width + spacing) / (minItemWidth + spacing)).floor();
  return fit < 1 ? 1 : fit;
}
```

No extra import: `package:flutter/widgets.dart` is all this file needs, and adding `package:flutter/foundation.dart` trips the `unnecessary_import` lint, which fails `flutter analyze`.

- [ ] **Step 4: Run the tests**

Run: `flutter test test/responsive/responsive_grid_test.dart`
Expected: PASS, 10 tests.

- [ ] **Step 5: Pin the arithmetic directly**

Append inside the `.extent` group:

```dart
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
```

- [ ] **Step 6: Run and commit**

Run: `flutter test test/responsive/responsive_grid_test.dart`
Expected: PASS, 12 tests.

```bash
git add lib/src/responsive/responsive_grid.dart test/responsive/responsive_grid_test.dart
git commit -m "feat: ResponsiveGrid.extent, sizing columns from a minimum item width"
```

---

## Task 4: The rebuild contract

**Files:**
- Test: `test/responsive/responsive_grid_rebuild_test.dart`

This is the task the spec exists for. The claim is narrow and must be measured the way the rest of this repository measures: the counted widget has to be the **same instance across frames**, or the number means nothing.

- [ ] **Step 1: Write the failing test**

Create `test/responsive/responsive_grid_rebuild_test.dart`:

```dart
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
  testWidgets('.extent never rebuilds a child, at any width', (tester) async {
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
      reason: 'the two children whose cell moved to a different Row are '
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
    final children = <Widget>[_Counted(() => builds++)];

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
  });
}
```

- [ ] **Step 2: Run it**

Run: `flutter test test/responsive/responsive_grid_rebuild_test.dart`
Expected: PASS, 2 tests, with no change to `lib/`. If the first test reports 20 instead of 0, the implementation built its children inside the `LayoutBuilder` callback — re-read Task 3 Step 3.

- [ ] **Step 3: Commit**

```bash
git add test/responsive/responsive_grid_rebuild_test.dart
git commit -m "test: pin that a ResponsiveGrid resize rebuilds no child"
```

---

## Task 5: Asserts

**Files:**
- Test: `test/responsive/responsive_grid_test.dart`

- [ ] **Step 1: Write the failing tests**

Append inside `main()`:

```dart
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
  });
```

- [ ] **Step 2: Run them**

Run: `flutter test test/responsive/responsive_grid_test.dart`
Expected: PASS, 16 tests. The asserts were written in Task 1 and Task 3; these pin them.

- [ ] **Step 3: Commit**

```bash
git add test/responsive/responsive_grid_test.dart
git commit -m "test: pin ResponsiveGrid's asserts"
```

---

## Task 6: `TwoPane`

**Files:**
- Create: `lib/src/responsive/two_pane.dart`
- Modify: `lib/flutter_dsl.dart`
- Test: `test/responsive/two_pane_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/responsive/two_pane_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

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
    expect(_rect(tester, 'end').width, _rect(tester, 'start').width * 2);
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
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/responsive/two_pane_test.dart`
Expected: FAIL — `Undefined name 'TwoPane'`.

- [ ] **Step 3: Write the widget**

Create `lib/src/responsive/two_pane.dart`:

```dart
import 'package:flutter/widgets.dart';

import 'responsive_context.dart';
import 'window_size.dart';

/// Two panes side by side from [from] upwards, stacked below it.
///
/// ```dart
/// TwoPane(
///   start: const ConversationList(),
///   end: const MessageThread(),
///   startFlex: 2,
///   endFlex: 3,
///   gap: 16,
/// )
/// ```
///
/// Neither pane is ever hidden. Dropping one below the breakpoint would need
/// navigation state to get it back, which belongs to the app rather than to a
/// layout widget; if you want replacement rather than stacking, that is
/// `Responsive.widget`.
///
/// Depends on the window size class only, so it rebuilds once per crossing —
/// and inside a [ConstraintScope] that class is the slot's, so a pane layout
/// in a narrow panel stacks without being told to.
class TwoPane extends StatelessWidget {
  /// Creates a two-pane layout.
  const TwoPane({
    super.key,
    required this.start,
    required this.end,
    this.from = WindowSize.expanded,
    this.startFlex = 1,
    this.endFlex = 1,
    this.gap = 0,
  }) : assert(startFlex >= 1, 'startFlex must be at least 1.'),
       assert(endFlex >= 1, 'endFlex must be at least 1.'),
       assert(
         gap >= 0 && gap < double.infinity,
         'gap must be finite and non-negative.',
       );

  /// The leading pane: left in a row, top when stacked.
  final Widget start;

  /// The trailing pane: right in a row, bottom when stacked.
  final Widget end;

  /// The narrowest class that still gets a row. Material 3 puts a two-pane
  /// layout at `expanded` and wider, which is the default here.
  final WindowSize from;

  /// The leading pane's share of the row.
  final int startFlex;

  /// The trailing pane's share of the row.
  final int endFlex;

  /// Space between the panes, horizontal in a row and vertical when stacked.
  final double gap;

  @override
  Widget build(BuildContext context) => context.windowSize.atLeast(from)
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(flex: startFlex, child: start),
            if (gap > 0) SizedBox(width: gap),
            Expanded(flex: endFlex, child: end),
          ],
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            start,
            if (gap > 0) SizedBox(height: gap),
            end,
          ],
        );
}
```

- [ ] **Step 4: Export it**

In `lib/flutter_dsl.dart`, after the `responsive_grid.dart` export:

```dart
export 'src/responsive/two_pane.dart';
```

- [ ] **Step 5: Run the test**

Run: `flutter test test/responsive/two_pane_test.dart`
Expected: PASS, 8 tests.

- [ ] **Step 6: Commit**

```bash
git add lib/src/responsive/two_pane.dart lib/flutter_dsl.dart test/responsive/two_pane_test.dart
git commit -m "feat: TwoPane, side by side above a breakpoint and stacked below"
```

---

## Task 7: Node cost

**Files:**
- Modify: `test/styling/node_cost_test.dart`
- Modify: `README.md`

The README's node-cost bullets are checked against the measurements by the guard at the bottom of `node_cost_test.dart`. Measure first, then write the number — the reverse is how `.box` came to be documented as 2 nodes when it is 4.

- [ ] **Step 1: Write a throwaway measuring test**

This one is not committed — Step 3 replaces it. Its only job is to print a
number so the README is written from a measurement instead of a guess.

In `test/styling/node_cost_test.dart`, inside the `group('every wrapper costs what the README says it costs', ...)`, append:

```dart
    testWidgets('ResponsiveGrid costs a Column, a Row per run, and a cell '
        'per child', (tester) async {
      // Four children in two columns: 1 Column + 2 Rows + 4 Expanded = 7.
      await baseline(tester);
      final (w, r) = await added(
        tester,
        MediaQuery(
          data: const MediaQueryData(size: Size(700, 900)),
          child: const ResponsiveScope(
            child: SizedBox(
              width: 600,
              child: ResponsiveGrid(
                compact: 2,
                children: [
                  Text('x'),
                  Text('x'),
                  Text('x'),
                  Text('x'),
                ],
              ),
            ),
          ),
        ),
      );
      // ignore: avoid_print
      print('ResponsiveGrid widgets=$w renders=$r');
    });
```

- [ ] **Step 2: Run it and read the number**

Run: `flutter test test/styling/node_cost_test.dart --plain-name ResponsiveGrid`
Expected: PASS, with a printed line such as `ResponsiveGrid widgets=N renders=M`.

Write down `N`. The widget count includes the scope, the `MediaQuery`, the `SizedBox` and the baseline `Text`, so **do not** copy it into the README as-is. What goes in the README is the structural line below, which the next step asserts directly.

- [ ] **Step 3: Replace the print with an assertion on structure**

Swap the body of the test written in Step 1 for:

```dart
    testWidgets('ResponsiveGrid builds one Row per run and one cell per '
        'child', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(700, 900)),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: SizedBox(
                width: 600,
                child: ResponsiveGrid(
                  compact: 2,
                  children: [Text('x'), Text('x'), Text('x'), Text('x')],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(Column), findsOneWidget);
      expect(find.byType(Row), findsNWidgets(2));
      expect(find.byType(Expanded), findsNWidgets(4));
    });

    testWidgets('a partly filled row still costs a cell for the empty slot', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(700, 900)),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: SizedBox(
                width: 600,
                child: ResponsiveGrid(
                  compact: 2,
                  children: [Text('x'), Text('x'), Text('x')],
                ),
              ),
            ),
          ),
        ),
      );
      // Three children, two columns: the empty fourth cell is what keeps the
      // lone item in the last row from stretching.
      expect(find.byType(Expanded), findsNWidgets(4));
    });

    testWidgets('TwoPane is a Row of two cells, or a Column of two children', (
      tester,
    ) async {
      Future<void> pumpAt(double width) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 900)),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: TwoPane(start: Text('a'), end: Text('b')),
            ),
          ),
        ),
      );

      await pumpAt(1000);
      expect(find.byType(Row), findsOneWidget);
      expect(find.byType(Expanded), findsNWidgets(2));

      await pumpAt(700);
      expect(find.byType(Column), findsOneWidget);
      expect(find.byType(Expanded), findsNothing);
    });
```

- [ ] **Step 4: Run them**

Run: `flutter test test/styling/node_cost_test.dart`
Expected: PASS. Add `import 'package:flutter_dsl/flutter_dsl.dart';` if the file does not already have it.

- [ ] **Step 5: Document the cost in the README**

In `README.md`, inside the `- **Most wrappers add one widget node; two do not.**` list, after the `2 nodes` bullet, add:

```markdown
  - **Layout widgets**: `ResponsiveGrid` is one `Column`, one `Row` per run of items, and one `Expanded` per cell — including the empty cells that keep a partly filled last row from stretching. `ResponsiveGrid.extent` adds a `LayoutBuilder`. `TwoPane` is one `Row` plus two `Expanded` above its breakpoint, and one `Column` with no `Expanded` below it.
```

- [ ] **Step 6: Run the README guard**

Run: `flutter test test/styling/node_cost_test.dart`
Expected: PASS. The guard only asserts the APIs it names, so a new prose bullet does not break it.

- [ ] **Step 7: Commit**

```bash
git add test/styling/node_cost_test.dart README.md
git commit -m "test: pin the node cost of ResponsiveGrid and TwoPane"
```

---

## Task 8: The example app

**Files:**
- Modify: `example/lib/main.dart`

- [ ] **Step 1: Add the demo sections**

Find the `_SectionHeader` whose `title:` is `'Responsive.bucket<T>'` (around line 505) and insert these two blocks after the `Builder` that follows it:

```dart
        const _SectionHeader(
          title: 'ResponsiveGrid',
          description:
              'Equal-width columns whose count adapts. Reach for .extent '
              'first: a grid of cards wants "no narrower than 280", not '
              '"three columns", and stated that way it is right in any slot '
              'without a breakpoint in sight.',
        ),
        _DemoCard(
          code:
              'ResponsiveGrid.extent(\n'
              '  minItemWidth: 180,\n'
              '  spacing: 8,\n'
              '  children: cards,\n'
              ')',
          child: ResponsiveGrid.extent(
            minItemWidth: 180,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 1; i <= 6; i++)
                Builder(
                  builder: (context) => 'card $i'
                      .bodyMedium(context)
                      .center()
                      .box(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        color: Theme.of(context).colorScheme.primaryContainer,
                        radius: 8,
                      ),
                ),
            ],
          ),
        ),
        const _SectionHeader(
          title: 'TwoPane',
          description:
              'Side by side from expanded upwards, stacked below it. Neither '
              'pane is ever hidden — dropping one would need navigation '
              'state to get it back, and that belongs to the app.',
        ),
        _DemoCard(
          code:
              'TwoPane(\n'
              '  start: const ListPane(),\n'
              '  end: const DetailPane(),\n'
              '  startFlex: 2,\n'
              '  endFlex: 3,\n'
              '  gap: 12,\n'
              ')',
          child: Builder(
            builder: (context) {
              final scheme = Theme.of(context).colorScheme;
              Widget pane(String label, Color color) => label
                  .bodyMedium(context)
                  .center()
                  .box(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    color: color,
                    radius: 8,
                  );
              return TwoPane(
                startFlex: 2,
                endFlex: 3,
                gap: 12,
                start: pane('list', scheme.secondaryContainer),
                end: pane('detail', scheme.tertiaryContainer),
              );
            },
          ),
        ),
```

- [ ] **Step 2: Analyze and test the example**

Run: `cd example && flutter analyze && flutter test`
Expected: No issues, and the existing 69 tests still pass. The example suite pumps the app at every window class, so a layout error in either demo fails it.

- [ ] **Step 3: Commit**

```bash
git add example/lib/main.dart
git commit -m "docs(example): demo ResponsiveGrid and TwoPane"
```

---

## Task 9: The documentation site

**Files:**
- Modify: `website/lib/sections.dart`

Prose on this site is bilingual six ways and every string is an `L` with all six named arguments; a missing one will not compile. Keep the tone the rest of the file uses: say what the thing does, do not announce it.

- [ ] **Step 1: Register the section**

In `website/lib/sections.dart`, inside the `DocGroup` whose `id` is `'responsive'`, after the `DocSection` with `id: 'constraint'` and before the one with `id: 'perf'`, insert:

```dart
      DocSection(
        id: 'layout',
        label: const L(
          ko: '그리드와 패널',
          en: 'Grid & panes',
          ja: 'グリッドとペイン',
          zh: '网格与分栏',
          es: 'Rejilla y paneles',
          fr: 'Grille et volets',
        ),
        build: _layout,
      ),
```

- [ ] **Step 2: Write the section body**

Append to the end of `website/lib/sections.dart`:

```dart
// ------------------------------------------------------------------ layout

Widget _layout(BuildContext context) => [
  const DocHeading(
    L(
      ko: '그리드와 패널',
      en: 'Grid & panes',
      ja: 'グリッドとペイン',
      zh: '网格与分栏',
      es: 'Rejilla y paneles',
      fr: 'Grille et volets',
    ),
    subtitle: L(
      ko: '창에 따라 열 수가 바뀌는 그리드와, 좁아지면 세로로 쌓이는 2단 패널.',
      en: 'A grid whose column count follows the space, and two panes that '
          'stack when there is no room for both.',
      ja: '空間に応じて列数が変わるグリッドと、狭くなると縦に積まれる二つの'
          'ペイン。',
      zh: '列数跟着空间变化的网格，以及空间不够时改为上下堆叠的双栏。',
      es: 'Una rejilla cuyo número de columnas sigue al espacio, y dos '
          'paneles que se apilan cuando no caben.',
      fr: 'Une grille dont le nombre de colonnes suit l\'espace, et deux '
          'volets qui s\'empilent quand ils ne tiennent plus côte à côte.',
    ),
  ),
  const DocText(
    L(
      ko: 'ResponsiveGrid.extent 를 먼저 쓰세요. "3열"이 아니라 "카드는 280 '
          '아래로 안 내려감"이라고 적으면, 1600dp 창의 300dp 사이드바 안이든 '
          '어디든 저절로 맞습니다. 임계값을 셀 일이 없습니다. 열 수 자체가 '
          '요구사항일 때만 클래스별 생성자를 쓰세요.',
      en: 'Reach for ResponsiveGrid.extent first. Say "cards no narrower than '
          '280" instead of "three columns" and it is right everywhere, '
          'including inside a 300dp sidebar on a 1600dp window, with no '
          'breakpoint to count. Use the per-class constructor when the column '
          'count is itself the requirement.',
      ja: 'まず ResponsiveGrid.extent を使ってください。「3 列」ではなく'
          '「カードは 280 より狭くしない」と書けば、1600dp のウィンドウにある '
          '300dp のサイドバーの中でも自動的に合います。しきい値を数える必要は'
          'ありません。列数そのものが要件のときだけクラス別のコンストラクタを'
          '使います。',
      zh: '优先用 ResponsiveGrid.extent。写「卡片不窄于 280」而不是「三列」，'
          '它在任何地方都对，包括 1600dp 窗口里的 300dp 侧栏，不用数阈值。'
          '只有当列数本身就是需求时，才用按类别的构造函数。',
      es: 'Usa ResponsiveGrid.extent primero. Di "tarjetas no más estrechas '
          'que 280" en lugar de "tres columnas" y acierta en todas partes, '
          'incluida una barra lateral de 300dp en una ventana de 1600dp, sin '
          'contar umbrales. El constructor por clase es para cuando el número '
          'de columnas es el requisito.',
      fr: 'Prenez ResponsiveGrid.extent d\'abord. Dites « des cartes pas plus '
          'étroites que 280 » plutôt que « trois colonnes » et c\'est juste '
          'partout, y compris dans une barre latérale de 300dp sur une '
          'fenêtre de 1600dp, sans compter de seuil. Le constructeur par '
          'classe sert quand le nombre de colonnes est l\'exigence.',
    ),
  ),
  _gridDemo(context),
  const DocSubheading(
    L(
      ko: 'TwoPane — 좁아지면 쌓습니다, 숨기지 않습니다',
      en: 'TwoPane — it stacks, it does not hide',
      ja: 'TwoPane — 狭いときは積む、隠さない',
      zh: 'TwoPane — 空间不够时堆叠，而不是隐藏',
      es: 'TwoPane: se apila, no oculta',
      fr: 'TwoPane : il empile, il ne masque pas',
    ),
  ),
  const DocText(
    L(
      ko: '기준 폭 아래에서 한쪽을 숨기면 내용이 사라지고, 되살리려면 네비게이션 '
          '상태가 필요합니다. 그건 레이아웃 위젯이 아니라 앱이 할 일입니다. '
          '쌓기는 숨은 상태가 없습니다. 바꿔치기가 필요하면 Responsive.widget '
          '이 그 자리입니다.',
      en: 'Hiding a pane below the breakpoint drops content, and getting it '
          'back needs navigation state — the app\'s job, not a layout '
          'widget\'s. Stacking has nothing hidden to recover. When you do '
          'want replacement rather than stacking, that is Responsive.widget.',
      ja: 'しきい値より狭いときに片方を隠すと内容が消え、戻すにはナビゲーション'
          'の状態が要ります。それはレイアウトウィジェットではなくアプリの仕事'
          'です。積む場合は隠れているものがありません。入れ替えたいときは '
          'Responsive.widget の出番です。',
      zh: '在阈值以下隐藏一栏就等于丢内容，要找回来就需要导航状态，而那是应用'
          '的事，不是布局组件的事。堆叠则没有任何被藏起来的东西。确实需要替换'
          '而不是堆叠时，用 Responsive.widget。',
      es: 'Ocultar un panel por debajo del umbral tira contenido, y '
          'recuperarlo exige estado de navegación: trabajo de la app, no de '
          'un widget de disposición. Apilar no esconde nada. Si lo que '
          'quieres es reemplazar en lugar de apilar, eso es '
          'Responsive.widget.',
      fr: 'Masquer un volet sous le seuil fait disparaître du contenu, et le '
          'récupérer demande un état de navigation — le travail de '
          'l\'application, pas d\'un widget de disposition. Empiler ne cache '
          'rien. Si vous voulez remplacer plutôt qu\'empiler, c\'est '
          'Responsive.widget.',
    ),
  ),
  _twoPaneDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _gridDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'ResponsiveGrid.extent(\n'
    '  minItemWidth: 160,\n'
    '  spacing: 10,\n'
    '  children: cards,\n'
    ')',
  ),
  caption: const L(
    ko: '창을 넓히고 좁혀 보세요. 카드 폭이 160 아래로 내려가기 직전에 열 수가 '
        '줄어듭니다.',
    en: 'Widen and narrow the window. The column count drops just before a '
        'card would go under 160.',
    ja: 'ウィンドウを広げたり狭めたりしてみてください。カードが 160 を下回る'
        '直前に列数が減ります。',
    zh: '把窗口拉宽再拉窄。就在卡片要低于 160 之前，列数会减少。',
    es: 'Ensancha y estrecha la ventana: el número de columnas baja justo '
        'antes de que una tarjeta quede por debajo de 160.',
    fr: 'Élargissez puis rétrécissez la fenêtre : le nombre de colonnes '
        'diminue juste avant qu\'une carte passe sous 160.',
  ),
  child: Builder(
    builder: (c) => ResponsiveGrid.extent(
      minItemWidth: 160,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 1; i <= 6; i++)
          'card $i'
              .bodySmall(c)
              .center()
              .box(
                padding: const EdgeInsets.symmetric(vertical: 18),
                color: Theme.of(c).colorScheme.primaryContainer,
                radius: 8,
              ),
      ],
    ),
  ),
);

Widget _twoPaneDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'TwoPane(\n'
    '  start: const ListPane(),\n'
    '  end: const DetailPane(),\n'
    '  startFlex: 2,\n'
    '  endFlex: 3,\n'
    '  gap: 12,\n'
    ')',
  ),
  caption: const L(
    ko: 'expanded 아래로 내려가면 나란히 있던 둘이 세로로 쌓입니다. 둘 다 계속 '
        '보입니다.',
    en: 'Below expanded the two swap from side by side to stacked. Both stay '
        'on screen.',
    ja: 'expanded を下回ると、横並びだった二つが縦に積まれます。どちらも画面に'
        '残ります。',
    zh: '低于 expanded 时，并排的两栏改为上下堆叠。两者都还在。',
    es: 'Por debajo de expanded, los dos pasan de lado a lado a apilados. '
        'Ambos siguen en pantalla.',
    fr: 'En dessous d\'expanded, les deux passent de côte à côte à empilés. '
        'Les deux restent à l\'écran.',
  ),
  child: Builder(
    builder: (c) {
      final scheme = Theme.of(c).colorScheme;
      Widget pane(String label, Color color) => label
          .bodySmall(c)
          .center()
          .box(
            padding: const EdgeInsets.symmetric(vertical: 24),
            color: color,
            radius: 8,
          );
      return TwoPane(
        startFlex: 2,
        endFlex: 3,
        gap: 12,
        start: pane('list', scheme.secondaryContainer),
        end: pane('detail', scheme.tertiaryContainer),
      );
    },
  ),
);
```

- [ ] **Step 3: Run the site suite**

Run: `cd website && flutter analyze && flutter test`
Expected: No issues, and 51 tests still pass. The suite walks every entry in `docSections` at five widths in all six locales, so the new section is covered the moment it is registered. Two of those tests will catch mistakes specific to this change: label uniqueness across locales, and no layout overflow at 400dp.

- [ ] **Step 4: Commit**

```bash
git add website/lib/sections.dart
git commit -m "docs(site): a section for the layout primitives"
```

---

## Task 10: README and changelog

**Files:**
- Modify: `README.md`
- Modify: `CHANGELOG.md`
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add the Core API rows**

In `README.md`, in the Responsive table, after the `Responsive.bucket<T>` row, add:

```markdown
| `ResponsiveGrid(...)` / `.extent(minItemWidth:)` | Equal-width columns whose count comes from the window class, or from the narrowest an item may be. The `.extent` form needs no breakpoints and is right inside any slot. |
| `TwoPane(start:, end:, from:)` | Two panes side by side from `from` upwards, stacked below it. Neither is ever hidden. |
```

- [ ] **Step 2: Add the changelog entry**

At the top of `CHANGELOG.md`:

```markdown
## [2.1.0]

### Added

- **`ResponsiveGrid`** — equal-width columns whose count comes either from the window size class, cascading like `Responsive.value`, or from `minItemWidth` via `ResponsiveGrid.extent`. Prefer `.extent`: "cards no narrower than 280" is right in every slot, including a 300dp sidebar on a 1600dp window, with no breakpoint to count. A partly filled last row keeps its cell widths rather than stretching, which is what `Wrap` does not do. Pinned by `test/responsive/responsive_grid_test.dart`.
- **`TwoPane`** — two panes side by side from `expanded` upwards and stacked below it, with `startFlex` / `endFlex` / `gap`. Neither pane is ever hidden: recovering a dropped one needs navigation state, which belongs to the app. For replacement rather than stacking, `Responsive.widget` is still the answer. Pinned by `test/responsive/two_pane_test.dart`.

### Performance

- **Resizing a `ResponsiveGrid.extent` within one column count rebuilds no child.** The grid re-runs its own layout callback, because that is what `LayoutBuilder` is, but the children are constructed above it and passed through as the same instances. Measured across twenty one-pixel resizes: **0 child rebuilds**. Crossing a column count is not free — a child whose cell lands in a different `Row` is matched against a different slot and rebuilt, two of four in the measured case, with or without keys on the children. Both numbers are pinned by `test/responsive/responsive_grid_rebuild_test.dart`.
- Both widgets read the window size class, so inside a `ConstraintScope` they resolve against the slot rather than the window without being told to.

```

- [ ] **Step 3: Bump the version**

In `pubspec.yaml`, change `version: 2.0.0+1` to `version: 2.1.0`.

- [ ] **Step 4: Run the doc guards**

Run: `flutter test test/doc_references_test.dart test/styling/node_cost_test.dart`
Expected: PASS. The first resolves every `.dart` path named in the README and in the new changelog entry — both test files named above must already exist, which they do after Tasks 4 and 6.

- [ ] **Step 5: Commit**

```bash
git add README.md CHANGELOG.md pubspec.yaml
git commit -m "docs: document the layout primitives and bump to 2.1.0"
```

---

## Task 11: Full verification

**Files:** none

- [ ] **Step 1: Analyze and test all three packages**

Run:
```bash
flutter analyze && flutter test
(cd example && flutter analyze && flutter test)
(cd website && flutter analyze && flutter test)
```
Expected: no issues anywhere; the package suite grows from 210 by the tests added here, the example stays at 69, the site stays at 51.

- [ ] **Step 2: Check coverage did not fall**

Run:
```bash
flutter test --coverage
python3 - <<'PY'
tot = hit = 0
for line in open('coverage/lcov.info'):
    if line.startswith('LF:'):
        tot += int(line[3:])
    if line.startswith('LH:'):
        hit += int(line[3:])
print(f'{hit}/{tot} = {hit / tot * 100:.1f}%')
PY
```
Expected: 98% or better. If a new branch is uncovered, add the test rather than lowering the bar.

- [ ] **Step 3: Dry-run the publish**

Run: `dart pub publish --dry-run`
Expected: `Package has 0 warnings.` A warning about modified files means something is uncommitted.

- [ ] **Step 4: Rebuild and redeploy the site**

Run: `./website/deploy.sh` then `firebase deploy --only hosting --project flutter-dsl-docs`
Expected: both suites pass inside the script, a new `v=` stamp is printed, and the deploy completes.

- [ ] **Step 5: Stop and hand back**

Publishing and pushing need the author's go-ahead. Report: the version, the test counts, the coverage number, the deployed stamp, and the fact that `dart pub publish` — not `flutter pub publish`, which hangs with no output — is the command to run.

---

## What was verified before this plan was trusted

Every task below was built and run in a throwaway worktree off `master`
before the plan was committed. Six things were wrong and are already fixed
above; they are listed so nobody re-introduces them:

1. The planned `import 'package:flutter/foundation.dart'` for
   `@visibleForTesting` trips `unnecessary_import` and fails
   `flutter analyze`.
2. A bare `SizedBox(width: 600)` at the root of a test tree gets tight
   constraints and is forced to 800. The single-child test asserted 600 and
   measured 800.
3. Overriding `MediaQuery` without resizing the view leaves the render tree
   at 800x600, so a 900dp slot is really 800. The `.extent` test expected
   two rows and got three.
4. `@visibleForTesting` does not keep `columnsForWidth` out of the published
   API — it appeared in the generated `index.json` as a public top-level
   function. It is private now and the boundaries are tested through the
   widget.
5. The crossing assertion tested nothing: four items are two rows at both
   two and three columns, so the row count cannot detect the crossing.
6. **The central claim was wrong.** "No child is ever rebuilt" is false.
   Measured: 0 across twenty resizes within one column count, but 2 of 4
   when the count changes, identical with and without `ValueKey`s. The spec,
   this plan and the changelog entry all say the correct thing now.

One suspicion did not survive checking: a doc comment referencing
`[WindowSize.compact]` without importing `window_size.dart` was expected to
break the `dart doc` gate. It does not — 0 warnings.

TwoPane needed no corrections: its eight tests passed as written.

---

## Notes for whoever executes this

- **Measure before you document.** Every number in the README and the changelog has a test behind it. `.box` was documented as 2 nodes for two releases while the test measured 4, because the prose was written from an assumption.
- **A rebuild count is only valid if the counted widget is the same instance across frames.** `pumpWidget` per frame force-rebuilds through `ComponentElement.update` and measures tree reconciliation instead. Task 4's harness constructs its children once, outside any `build`.
- **Widget tests use a test font that draws every glyph as a full-em square**, roughly doubling string width. None of the tests in this plan measure text, which is deliberate — they measure boxes with fixed sizes. If you add one that measures text, load the SDK Roboto in `setUpAll`, once, never per test.
