import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

Widget _at(double width, Widget child) => MediaQuery(
  data: MediaQueryData(size: Size(width, 900)),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ResponsiveScope(child: child),
  ),
);

void main() {
  testWidgets('visibleFrom shows at or above the class', (tester) async {
    for (final (width, visible) in <(double, bool)>[
      (400, false),
      (700, false),
      (1000, true),
      (1800, true),
    ]) {
      await tester.pumpWidget(
        _at(width, const Text('x').visibleFrom(WindowSize.expanded)),
      );
      expect(
        find.text('x'),
        visible ? findsOneWidget : findsNothing,
        reason: 'at ${width}dp visibility should be $visible',
      );
    }
  });

  testWidgets('hiddenFrom is the complement of visibleFrom', (tester) async {
    for (final width in <double>[400, 700, 1000, 1800]) {
      await tester.pumpWidget(
        _at(width, const Text('x').hiddenFrom(WindowSize.expanded)),
      );
      final hidden = find.text('x').evaluate().isEmpty;

      await tester.pumpWidget(
        _at(width, const Text('y').visibleFrom(WindowSize.expanded)),
      );
      final shown = find.text('y').evaluate().isNotEmpty;

      expect(hidden, shown, reason: 'at ${width}dp the two must be opposites');
    }
  });

  testWidgets('visibleUpTo shows at or below the class', (tester) async {
    await tester.pumpWidget(
      _at(400, const Text('x').visibleUpTo(WindowSize.medium)),
    );
    expect(find.text('x'), findsOneWidget);

    await tester.pumpWidget(
      _at(1000, const Text('x').visibleUpTo(WindowSize.medium)),
    );
    expect(find.text('x'), findsNothing);
  });

  testWidgets('onAtLeast transforms only at or above the class', (
    tester,
  ) async {
    await tester.pumpWidget(
      _at(
        400,
        const Text('x').onAtLeast(
          WindowSize.expanded,
          (w) => Opacity(opacity: 0.5, child: w),
        ),
      ),
    );
    expect(find.byType(Opacity), findsNothing);
    // onAtLeast promises the widget passes through *untouched* below the
    // threshold. Without this, returning SizedBox.shrink() there — silently
    // deleting the child — leaves the suite green.
    expect(
      find.text('x'),
      findsOneWidget,
      reason: 'below the threshold the widget must pass through unchanged',
    );

    await tester.pumpWidget(
      _at(
        1000,
        const Text('x').onAtLeast(
          WindowSize.expanded,
          (w) => Opacity(opacity: 0.5, child: w),
        ),
      ),
    );
    expect(find.byType(Opacity), findsOneWidget);
    expect(find.text('x'), findsOneWidget, reason: 'and survives the wrap');
  });

  testWidgets('onAtMost transforms only at or below the class', (tester) async {
    await tester.pumpWidget(
      _at(
        1000,
        const Text(
          'x',
        ).onAtMost(WindowSize.medium, (w) => Opacity(opacity: 0.5, child: w)),
      ),
    );
    expect(find.byType(Opacity), findsNothing);
    // The pass-through branch, asserted. onAtLeast shipped without this and
    // replacing its false branch with SizedBox.shrink() -- silently deleting
    // the child -- left its tests green.
    expect(
      find.text('x'),
      findsOneWidget,
      reason: 'above the threshold the widget must pass through unchanged',
    );

    await tester.pumpWidget(
      _at(
        400,
        const Text(
          'x',
        ).onAtMost(WindowSize.medium, (w) => Opacity(opacity: 0.5, child: w)),
      ),
    );
    expect(find.byType(Opacity), findsOneWidget);
    expect(find.text('x'), findsOneWidget, reason: 'and survives the wrap');
  });

  testWidgets('onAtMost(compact) is "only on the narrowest class"', (
    tester,
  ) async {
    // The property that gives 1.x's onMobile a one-call successor.
    for (final (width, cls) in <(double, String)>[
      (400, 'compact'),
      (700, 'medium'),
      (1000, 'expanded'),
      (1400, 'large'),
      (1800, 'extraLarge'),
    ]) {
      await tester.pumpWidget(
        _at(
          width,
          const Text('x').onAtMost(
            WindowSize.compact,
            (w) => Opacity(opacity: 0.5, child: w),
          ),
        ),
      );
      expect(
        find.byType(Opacity),
        cls == 'compact' ? findsOneWidget : findsNothing,
        reason: 'at $cls it should ${cls == 'compact' ? '' : 'not '}apply',
      );
    }
  });

  testWidgets('onAtMost inserts exactly one Builder', (tester) async {
    await tester.pumpWidget(
      _at(
        400,
        const Text('x').onAtMost(WindowSize.medium, (w) => Center(child: w)),
      ),
    );
    expect(find.byType(Builder), findsOneWidget);
  });

  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(await noDependencyRebuildCount(tester), 0);
  });

  testWidgets('these extensions keep the class-only dependency', (
    tester,
  ) async {
    // Counted inside the transform, because the transform runs on every
    // build of the `Builder` the extension inserts — and that `Builder` is
    // the thing holding the dependency, so it is the only place a probe can
    // observe it. Counting an enclosing `Builder` instead would read 0
    // whatever the extension did, since nothing above it depends on
    // anything.
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) =>
          const Text('x').onAtLeast(WindowSize.expanded, (child) {
            onBuild();
            return Opacity(opacity: 0.5, child: child);
          }),
      // expanded spans 840-1199, so 20 one-pixel steps from 1000 stay
      // inside one class.
      start: 1000,
    );

    expect(
      rebuilds,
      0,
      reason: 'a pixel of resize inside one class must not rebuild',
    );
  });

  testWidgets('onAtMost keeps the class-only dependency too', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) =>
          const Text('x').onAtMost(WindowSize.expanded, (child) {
            onBuild();
            return Opacity(opacity: 0.5, child: child);
          }),
      // expanded spans 840-1199, so 20 one-pixel steps from 1000 stay inside
      // one class and the transform stays active throughout.
      start: 1000,
    );

    expect(rebuilds, 0);
  });

  testWidgets('but crossing a class boundary does rebuild them', (
    tester,
  ) async {
    // The 0 above only means something if this is not 0. An extension that
    // depended on nothing at all would satisfy that assertion just as well,
    // and two assertions in this plan already turned out to be of exactly
    // that kind.
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) =>
          const Text('x').onAtLeast(WindowSize.expanded, (child) {
            onBuild();
            return Opacity(opacity: 0.5, child: child);
          }),
      // 835 is medium; ten one-pixel steps cross 840 into expanded exactly
      // once. The transform does not run at 835, so the baseline is 0.
      start: 835,
      frames: 10,
    );

    expect(rebuilds, 1, reason: 'one crossing, so exactly one build');
  });
}
