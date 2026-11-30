// Pins the node counts the README and `.box`'s own doc quote.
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
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
