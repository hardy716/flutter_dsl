// Pins every node-cost number the README quotes.
//
// The README makes two blanket claims — "each styling/transform wrapper adds
// one widget node" and "text styling and conditionals do not add nodes" — and
// blanket claims are how `.box` came to be documented as the opposite of what
// it is. Each member is measured here rather than assumed, and `onTap` turned
// out to cost four.
//
// Both used to claim `.box` collapsed a three-wrapper chain into "1 node,
// same result". It is the opposite: `Container` is itself a widget that
// builds a DecoratedBox, a Padding and — when a radius is set — a clip, so
// `.box` costs the Container element *on top of* what it inflates to, one
// more node than the chain it replaces. The docs now say so, and these
// numbers are why.
//
// Counting is baseline-relative: `tester.allWidgets` includes the test
// scaffolding, so every figure is "added over a bare Text". Walking the
// element or render tree by hand was tried first and gave inconsistent
// answers depending on where the walk started.
//
// These assertions reach into framework internals — how many nodes a
// `Container` inflates to is Flutter's business, not this package's. If a
// Flutter upgrade changes them, that is the signal to re-measure and re-word
// the docs, not to loosen the test.
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import '../responsive/rebuild_harness.dart' show looseWidth;

const _surface = Color(0xFF112233);

void main() {
  late int baseWidgets;
  late int baseRenders;

  Future<(int, int)> added(WidgetTester tester, Widget subject) async {
    await tester.pumpWidget(
      Directionality(textDirection: TextDirection.ltr, child: subject),
    );
    return (
      tester.allWidgets.length - baseWidgets,
      tester.allRenderObjects.length - baseRenders,
    );
  }

  Future<void> baseline(WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(textDirection: TextDirection.ltr, child: Text('x')),
    );
    baseWidgets = tester.allWidgets.length;
    baseRenders = tester.allRenderObjects.length;
  }

  testWidgets('the chain costs three nodes', (tester) async {
    await baseline(tester);
    final (w, r) = await added(
      tester,
      const Text('x').paddingAll(12).backgroundColor(_surface).rounded(8),
    );
    expect((w, r), (3, 3), reason: 'ClipRRect, ColoredBox, Padding');
  });

  testWidgets('.box costs four for the same three decorations', (tester) async {
    await baseline(tester);
    final (w, r) = await added(
      tester,
      const Text('x')
          .box(padding: const EdgeInsets.all(12), color: _surface, radius: 8),
    );
    expect(
      (w, r),
      (4, 4),
      reason:
          'Container, DecoratedBox, ClipPath, Padding — one more than the '
          'chain, which is the opposite of what the docs used to claim',
    );
  });

  testWidgets('.box adds border and shadow for free, still four', (
    tester,
  ) async {
    await baseline(tester);
    final (w, r) = await added(
      tester,
      const Text('x').box(
        padding: const EdgeInsets.all(12),
        color: _surface,
        radius: 8,
        border: Border.all(),
        boxShadow: const [BoxShadow(blurRadius: 2)],
      ),
    );
    // This is the real argument for `.box`: two decorations the chain cannot
    // express at all, at no extra node.
    expect((w, r), (4, 4));
  });

  testWidgets('dropping the clip saves one', (tester) async {
    await baseline(tester);
    final (w, r) = await added(
      tester,
      const Text('x').box(
        padding: const EdgeInsets.all(12),
        color: _surface,
        radius: 8,
        clipBehavior: Clip.none,
      ),
    );
    expect((w, r), (3, 3));
  });

  testWidgets('a hand-rolled DecoratedBox that clips matches the chain', (
    tester,
  ) async {
    // The like-for-like comparison. An earlier version of this file — and of
    // the README note it backs — compared `.box` against a DecoratedBox with
    // no clip, which is 2 nodes for a reason that has nothing to do with
    // being cleverer: it simply does not clip the child.
    await baseline(tester);
    final (w, r) = await added(
      tester,
      DecoratedBox(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(),
          boxShadow: const [BoxShadow(blurRadius: 2)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: const Text('x').paddingAll(12),
        ),
      ),
    );
    expect((w, r), (3, 3), reason: 'same depth as the chain, and it clips');
  });

  testWidgets('dropping the clip is what buys the two-node form', (
    tester,
  ) async {
    await baseline(tester);
    final (w, r) = await added(
      tester,
      DecoratedBox(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(),
          boxShadow: const [BoxShadow(blurRadius: 2)],
        ),
        child: const Text('x').paddingAll(12),
      ),
    );
    expect(
      (w, r),
      (2, 2),
      reason: 'cheapest, but the child is not clipped to the radius',
    );
  });

  testWidgets('text styling adds no nodes at all', (tester) async {
    await baseline(tester);
    final (w, r) = await added(
      tester,
      const Text('x').fontSize(20).textColor(_surface).italic(),
    );
    expect(
      (w, r),
      (0, 0),
      reason: 'the Trade-offs section claims these merge in place',
    );
  });

  group('every wrapper costs what the README says it costs', () {
    // Measured by swapping one widget for another with the same children, so
    // the number is the wrapper's own cost and not the cost of whatever the
    // caller asked the wrapper to add. Getting that wrong first time made
    // `onTrue` look like it cost a node when the node was the `Center` the
    // test itself passed in.
    Future<(int, int)> count(WidgetTester tester, Widget w) async {
      await tester.pumpWidget(
        Directionality(textDirection: TextDirection.ltr, child: w),
      );
      return (tester.allWidgets.length, tester.allRenderObjects.length);
    }

    Future<void> expectCost(
      WidgetTester tester,
      Widget before,
      Widget after,
      int nodes, {
      String? reason,
    }) async {
      final (bw, br) = await count(tester, before);
      final (aw, ar) = await count(tester, after);
      expect((aw - bw, ar - br), (nodes, nodes), reason: reason);
    }

    const t = Text('x');

    testWidgets('one node each: padding, layout and sizing wrappers', (
      tester,
    ) async {
      for (final (label, wrapped) in <(String, Widget)>[
        ('paddingAll', t.paddingAll(8)),
        ('paddingSymmetric', t.paddingSymmetric(horizontal: 8, vertical: 4)),
        ('paddingOnly', t.paddingOnly(top: 8)),
        ('center', t.center()),
        ('align', t.align(Alignment.topLeft)),
        ('rounded', t.rounded(8)),
        ('backgroundColor', t.backgroundColor(_surface)),
        ('width', t.width(100)),
        ('height', t.height(40)),
        ('size', t.size(100, 40)),
        ('square', t.square(40)),
        ('constrained', t.constrained(maxWidth: 200)),
        ('aspectRatio', t.aspectRatio(2)),
      ]) {
        await expectCost(tester, t, wrapped, 1, reason: label);
      }
    });

    testWidgets('onTap costs four, not one', (tester) async {
      // GestureDetector > RawGestureDetector > _GestureSemantics > Listener.
      // The README's blanket "one node" line excluded this one only after it
      // was measured.
      await expectCost(tester, t, t.onTap(() {}), 4);
    });

    testWidgets('text styling merges in place', (tester) async {
      for (final styled in <Widget>[
        t.fontSize(20),
        t.fontWeight(FontWeight.bold),
        t.textColor(_surface),
        t.letterSpacing(1),
        t.lineHeight(1.5),
        t.italic(),
        t.underline(),
      ]) {
        await expectCost(tester, t, styled, 0);
      }
    });

    testWidgets('the conditionals add nothing of their own', (tester) async {
      // Compared against the transform's own output, so the Center below is
      // charged to the caller rather than to the extension.
      await expectCost(
        tester,
        const Center(child: t),
        t.onTrue(true, (w) => Center(child: w)),
        0,
      );
      await expectCost(
        tester,
        const Center(child: t),
        t.when({true: (w) => Center(child: w)}),
        0,
      );
      await expectCost(tester, t, t.visible(true), 0);
      // `Responsive.value` is a plain switch over values already built.
      await expectCost(
        tester,
        Builder(builder: (_) => t),
        Builder(
          builder: (context) => Text(
            'x',
            style: TextStyle(
              fontSize: Responsive.value<double>(
                context,
                compact: 10,
                expanded: 20,
              ),
            ),
          ),
        ),
        0,
      );
    });

    testWidgets('row and column replace the Row or Column you would write', (
      tester,
    ) async {
      const two = [Text('x'), Text('y')];
      await expectCost(
        tester,
        const Column(children: two),
        two.row(spacing: 8),
        0,
      );
      await expectCost(
        tester,
        const Row(children: two),
        two.column(spacing: 8),
        0,
      );
    });

    testWidgets('Spacing costs two', (tester) async {
      // The widget plus the SizedBox it builds. A bare SizedBox is one; the
      // trade is a named, factory-constructible gap.
      await expectCost(
        tester,
        const Row(children: [t]),
        const Row(children: [t, Spacing(w: 8)]),
        2,
      );
    });

    testWidgets('ResponsiveGrid builds one Row per run and one cell per '
        'child', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(size: Size(700, 900)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: ResponsiveGrid(
                compact: 2,
                children: [Text('x'), Text('x'), Text('x'), Text('x')],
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
        const MediaQuery(
          data: MediaQueryData(size: Size(700, 900)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: ResponsiveGrid(
                compact: 2,
                children: [Text('x'), Text('x'), Text('x')],
              ),
            ),
          ),
        ),
      );
      // Three children, two columns: the empty fourth cell is what keeps the
      // lone item in the last row from stretching.
      expect(find.byType(Expanded), findsNWidgets(4));
    });

    testWidgets('an empty ResponsiveGrid is nothing but a SizedBox.shrink()', (
      tester,
    ) async {
      // `build` returns early for an empty list, before `_GridRows` is ever
      // constructed — the flat "ResponsiveGrid is one Column" claim is false
      // here, which is why the README bullet carries a "with no children"
      // exception for it.
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: ResponsiveGrid(compact: 2, children: <Widget>[]),
          ),
        ),
      );
      expect(find.byType(Column), findsNothing);
      expect(find.byType(Row), findsNothing);
      expect(find.byType(Expanded), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget, reason: 'the shrink box');
    });

    testWidgets('a gap costs one SizedBox each, and zero costs none', (
      tester,
    ) async {
      // 4 columns, 12 children -> 3 rows: 3 column gaps per row * 3 rows = 9,
      // plus 2 row gaps (runSpacing defaults to spacing) = 11. This is
      // exactly the shape the `.box` failure warns about: a count that was
      // only ever true at the default `spacing` of zero, which is the one
      // configuration where the `if (spacing > 0)` guards in `_GridRows`
      // build no gap nodes at all.
      Widget grid(double spacing) => MediaQuery(
        data: const MediaQueryData(size: Size(700, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: ResponsiveGrid(
              compact: 4,
              spacing: spacing,
              children: List.generate(12, (_) => const Text('x')),
            ),
          ),
        ),
      );

      await tester.pumpWidget(grid(0));
      expect(
        find.byType(SizedBox),
        findsNothing,
        reason: 'the default spacing of zero adds no gap nodes',
      );

      await tester.pumpWidget(grid(16));
      expect(find.byType(SizedBox), findsNWidgets(11));
    });

    testWidgets('ResponsiveGrid.extent adds a LayoutBuilder over the same '
        'Column/Row/Expanded shape', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(700, 900)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: looseWidth(
                600,
                const ResponsiveGrid.extent(
                  minItemWidth: 280,
                  children: [Text('x'), Text('x'), Text('x'), Text('x')],
                ),
              ),
            ),
          ),
        ),
      );
      // 280-wide columns fit two across a genuinely 600dp slot. `looseWidth`
      // matters here, not just for tidiness: at the root of a test tree the
      // incoming constraints are tight, so a bare `SizedBox(width: 600)`
      // would be forced to the view's full 800dp instead — harmless for
      // this particular width (both resolve to 2 columns) but silently
      // measuring a different slot than the one the test claims.
      expect(find.byType(LayoutBuilder), findsOneWidget);
      expect(find.byType(Column), findsOneWidget);
      expect(find.byType(Row), findsNWidgets(2));
      expect(find.byType(Expanded), findsNWidgets(4));
    });

    testWidgets('TwoPane is a Row of two cells, or a Column of two children', (
      tester,
    ) async {
      Future<void> pumpTwoPaneAt(double width) => tester.pumpWidget(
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

      await pumpTwoPaneAt(1000);
      expect(find.byType(Row), findsOneWidget);
      expect(find.byType(Expanded), findsNWidgets(2));
      expect(
        find.byType(SizedBox),
        findsNothing,
        reason: 'the default gap of zero adds no node',
      );

      await pumpTwoPaneAt(700);
      expect(find.byType(Column), findsOneWidget);
      expect(find.byType(Expanded), findsNothing);
      expect(find.byType(SizedBox), findsNothing);
    });

    testWidgets('TwoPane costs one SizedBox for its gap, in either '
        'orientation', (tester) async {
      Future<void> pumpGapAt(double width) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 900)),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: TwoPane(start: Text('a'), end: Text('b'), gap: 24),
            ),
          ),
        ),
      );

      await pumpGapAt(1000);
      expect(find.byType(SizedBox), findsOneWidget, reason: 'row gap');

      await pumpGapAt(700);
      expect(find.byType(SizedBox), findsOneWidget, reason: 'column gap');
    });
  });

  _readmeGuard();
}

/// Converts a number word the "Layout widgets" bullet uses into the integer
/// it stands for, so the guard can compare the bullet's claims against the
/// literal counts the `testWidgets` above measured, not merely confirm the
/// bullet still exists. Only words the bullet actually uses are mapped —
/// anything else throws, which is the signal to add it here once the bullet
/// is checked to actually say it.
int _wordNumber(String word) => switch (word) {
  'no' => 0,
  'a' => 1,
  'one' => 1,
  'two' => 2,
  _ => throw ArgumentError.value(word, 'word', 'unrecognised number word'),
};

/// The numbers above live in two places: here, and the "Trade-offs" bullets in
/// the README. They drifted apart once — the README listed `.box(...)` under
/// "2 nodes" while this file measured 4 — and nothing caught it, because no
/// test read the README. This one does.
void _readmeGuard() {
  group('the README bullets agree with what is measured here', () {
    late final List<String> bullets;

    setUpAll(() {
      bullets = File('README.md')
          .readAsLinesSync()
          .where((l) => RegExp(r'^\s+- \*\*\d+ nodes?\*\*:').hasMatch(l))
          .toList();
    });

    int bulletFor(String api) {
      final line = bullets.firstWhere(
        (l) => l.contains(api),
        orElse: () => throw StateError('No node-count bullet mentions $api'),
      );
      return int.parse(
        RegExp(r'\*\*(\d+) nodes?\*\*').firstMatch(line)!.group(1)!,
      );
    }

    test('.box is listed at the measured four, not two', () {
      expect(bulletFor('`.box(...)`'), 4);
    });

    test('onTap is listed at four', () {
      expect(bulletFor('`onTap`'), 4);
    });

    test('Spacing is listed at two', () {
      expect(bulletFor('`Spacing`'), 2);
    });

    test('the one-node wrappers are listed at one', () {
      expect(bulletFor('`paddingAll`'), 1);
      expect(bulletFor('`aspectRatio`'), 1);
    });

    test('the free ones are listed at zero', () {
      expect(bulletFor('`.fontSize`'), 0);
      expect(bulletFor('`Iterable.row`'), 0);
    });

    // Not a `**N nodes**:` bullet — it describes a layout's *shape* rather
    // than a single added-node total, so it lives outside `bullets` above.
    // Resolved fresh inside each test below rather than once in `setUpAll`
    // for the whole group: a `setUpAll` that throws fails every test in the
    // group before any of them runs, which would take the five pre-existing
    // `.box`/`onTap`/`Spacing`/one-node/zero-node checks down with it the
    // moment this one bullet is renamed or removed. Verified: deleting the
    // bullet and re-running reported exactly that — one failure in
    // `setUpAll` and the other six tests never running at all. Resolving it
    // lazily, inside only the tests that need it, confines a missing bullet
    // to failing those tests and nothing else.
    String layoutBullet() => File('README.md').readAsLinesSync().firstWhere(
      (l) => l.contains('**Layout widgets**:'),
      orElse: () =>
          throw StateError('No "Layout widgets" bullet found in README.'),
    );

    // The five tests below pull the number words out of the "Layout
    // widgets" prose bullet and check them against the literal counts
    // `find.byType` measured in the `testWidgets` above — not just that the
    // bullet still mentions `ResponsiveGrid` or `TwoPane`. A rewritten
    // bullet that still names both types but gets a count wrong (two Rows
    // per run, say, or a gap left uncosted) fails one of these; a bullet
    // rewritten into a shape none of the regexes match fails loudly via the
    // `orElse` inside each one, which is the signal to update the regex (or
    // the bullet) rather than evidence the claim is still true.
    test('ResponsiveGrid clause: one Column, one Row per run, one Expanded '
        'per cell, nothing with no children', () {
      final bullet = layoutBullet();
      final m = RegExp(
        r'ResponsiveGrid` is (\w+) `Column`, (\w+) `Row` per run of '
        r'items, (\w+) `Expanded` per cell',
      ).firstMatch(bullet);
      if (m == null) {
        throw StateError(
          'The ResponsiveGrid clause of the layout bullet no longer '
          'matches this regex — update the regex, or check the bullet '
          'still says what '
          '"ResponsiveGrid builds one Row per run and one cell per '
          'child" measures.',
        );
      }
      expect(_wordNumber(m.group(1)!), 1, reason: 'Column');
      expect(_wordNumber(m.group(2)!), 1, reason: 'Row per run');
      expect(_wordNumber(m.group(3)!), 1, reason: 'Expanded per cell');
      expect(
        bullet,
        contains('with no children'),
        reason:
            'the flat "is one Column" is false for an empty list — the '
            'bullet must carry the exception',
      );
    });

    test('ResponsiveGrid gap clause: one SizedBox per non-zero gap', () {
      final m = RegExp(
        r'(\w+) `SizedBox` for every non-zero `spacing` or `runSpacing` '
        r'gap',
      ).firstMatch(layoutBullet());
      if (m == null) {
        throw StateError(
          'The ResponsiveGrid gap clause of the layout bullet no longer '
          'matches this regex — update the regex, or check the bullet '
          'still says what "a gap costs one SizedBox each, and zero '
          'costs none" measures.',
        );
      }
      expect(_wordNumber(m.group(1)!), 1);
    });

    test('ResponsiveGrid.extent clause: adds one LayoutBuilder', () {
      final m = RegExp(r'ResponsiveGrid\.extent` adds (\w+) `LayoutBuilder`')
          .firstMatch(layoutBullet());
      if (m == null) {
        throw StateError(
          'The ResponsiveGrid.extent clause of the layout bullet no '
          'longer matches this regex — update the regex, or check the '
          'bullet still says what the LayoutBuilder test measures.',
        );
      }
      expect(_wordNumber(m.group(1)!), 1);
    });

    test('TwoPane clause: one Row plus two Expanded above the breakpoint, one '
        'Column with no Expanded below it', () {
      final m = RegExp(
        r'TwoPane` is (\w+) `Row` plus (\w+) `Expanded` above its '
        r'breakpoint, and (\w+) `Column` with (\w+) `Expanded` below it',
      ).firstMatch(layoutBullet());
      if (m == null) {
        throw StateError(
          'The TwoPane clause of the layout bullet no longer matches '
          'this regex — update the regex, or check the bullet still '
          'says what '
          '"TwoPane is a Row of two cells, or a Column of two '
          'children" measures.',
        );
      }
      expect(_wordNumber(m.group(1)!), 1, reason: 'Row above breakpoint');
      expect(_wordNumber(m.group(2)!), 2, reason: 'Expanded above breakpoint');
      expect(_wordNumber(m.group(3)!), 1, reason: 'Column below breakpoint');
      expect(_wordNumber(m.group(4)!), 0, reason: 'Expanded below breakpoint');
    });

    test('TwoPane gap clause: one more SizedBox when gap is non-zero', () {
      final m = RegExp(r'(\w+) more `SizedBox` when `gap` is non-zero')
          .firstMatch(layoutBullet());
      if (m == null) {
        throw StateError(
          'The TwoPane gap clause of the layout bullet no longer matches '
          'this regex — update the regex, or check the bullet still says '
          'what "TwoPane costs one SizedBox for its gap" measures.',
        );
      }
      expect(_wordNumber(m.group(1)!), 1);
    });
  });
}
