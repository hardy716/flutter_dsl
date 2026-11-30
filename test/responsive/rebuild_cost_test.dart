import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

/// Whether the `ResponsiveModel` the scope publishes is still the *same
/// object* after [frames] changes along [vary].
///
/// A new instance means `ResponsiveScope.build` ran, and not rebuilding it is
/// the entire difference between `MediaQuery.widthOf(context)` and
/// `MediaQuery.of(context).size.width`. No rebuild count can observe that:
/// the scope's child is held fixed, so when the scope rebuilds,
/// `Element.updateChild` takes the identity fast path and nothing underneath
/// rebuilds — which is exactly why swapping the scope's read leaves every
/// count in this file at 0.
Future<bool> _scopeHeldStill(
  WidgetTester tester, {
  required RebuildAxis vary,
  required double start,
  int frames = 20,
}) async {
  final key = GlobalKey<RebuildHarnessState>();
  const tree = ResponsiveScope(child: SizedBox());

  await tester.pumpWidget(
    RebuildHarness(key: key, start: start, vary: vary, child: tree),
  );
  final before = tester.widget<ResponsiveModel>(find.byType(ResponsiveModel));

  for (var i = 0; i < frames; i++) {
    key.currentState!.bump();
    await tester.pump();
  }
  return identical(
    before,
    tester.widget<ResponsiveModel>(find.byType(ResponsiveModel)),
  );
}

/// The rebuild contract, measured through the public API only.
///
/// Before 2.0 a class consumer rebuilt 20/20 times across a resize that never
/// left its class. Converting a continuous width into a discrete class is
/// only worth something if that stays at zero.
///
/// The keyboard row is **not** a fix — the old code was already 0 there. It is
/// pinned anyway so a future change cannot quietly introduce the problem an
/// earlier draft of this plan mistakenly believed existed.
///
/// Note carefully what the keyboard and height *counts* do and do not guard.
/// They hold a composite property — "a change on that axis does not reach the
/// consumer" — which two independent mechanisms protect: `ResponsiveScope`
/// reads `MediaQuery.widthOf`, so it does not rebuild at all; and
/// `ResponsiveModel.updateShouldNotify` compares values, so even a rebuilt
/// scope publishing an equal model notifies nobody. Defeating either one alone
/// leaves these counts at 0. That is why the two `_scopeHeldStill` tests below
/// exist: they are the only assertions here that can see the scope's own read.
///
/// Every count goes through `rebuild_harness.dart`, which varies one
/// `MediaQuery` dimension by `setState` and holds the consumer as a single
/// widget instance. Measuring with a fresh `pumpWidget` tree per frame
/// reports tree reconciliation instead, and returns 20 even when the
/// implementation is perfect.
void main() {
  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(await noDependencyRebuildCount(tester), 0);
  });

  testWidgets('a resize within one class costs nothing', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          onBuild();
          return Padding(
            padding: EdgeInsets.all(
              Responsive.value<double>(context, compact: 8, expanded: 24),
            ),
            child: const SizedBox(),
          );
        },
      ),
      // medium spans 600-839, so 700 + 20 one-pixel steps never leaves it.
      start: 700,
    );

    expect(rebuilds, 0, reason: 'was 20/20 before 2.0');
  });

  testWidgets('without a ResponsiveScope the same read costs 20', (
    tester,
  ) async {
    // The honest other half of the claim above. `context.windowSize` works
    // with no publisher in the tree — it classifies `MediaQuery.widthOf`
    // against the Material 3 defaults — but that read depends on the width,
    // so the class consumer rebuilds on every frame of a resize and the
    // aspect split buys nothing. Asserted as 20 rather than 0 on purpose:
    // this is a documented limitation, and the number should fail loudly if
    // anyone ever makes the no-setup path cheap enough to claim otherwise.
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => child,
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      start: 700,
    );

    expect(
      rebuilds,
      20,
      reason: 'a ResponsiveScope is what buys the zero, not the enum',
    );
  });

  testWidgets('crossing a threshold costs exactly one rebuild', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      // 835 is medium; ten one-pixel steps cross 840 into expanded once.
      start: 835,
      frames: 10,
    );

    expect(
      rebuilds,
      1,
      reason: 'only the frame that changed the class may rebuild',
    );
  });

  testWidgets('the soft keyboard costs nothing', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      vary: RebuildAxis.keyboardInset,
      start: 0,
    );

    expect(
      rebuilds,
      0,
      reason:
          'viewInsets is a different MediaQuery aspect than width. This held '
          'before 2.0 too; it is pinned, not fixed.',
    );
  });

  testWidgets('a height change costs nothing', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      vary: RebuildAxis.height,
      start: 900,
    );

    expect(
      rebuilds,
      0,
      reason: 'the scope reads MediaQuery.widthOf, not sizeOf',
    );
  });

  testWidgets('the scope itself does not rebuild on a keyboard change', (
    tester,
  ) async {
    expect(
      await _scopeHeldStill(tester, vary: RebuildAxis.keyboardInset, start: 0),
      isTrue,
      reason: 'a new ResponsiveModel instance means ResponsiveScope rebuilt',
    );
  });

  testWidgets('the scope itself does not rebuild on a height change', (
    tester,
  ) async {
    expect(
      await _scopeHeldStill(tester, vary: RebuildAxis.height, start: 900),
      isTrue,
      reason: 'a new ResponsiveModel instance means ResponsiveScope rebuilt',
    );
  });

  testWidgets('an unselected widget branch is never constructed', (
    tester,
  ) async {
    var expensiveBuilds = 0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(400, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: Builder(
              builder: (context) => Responsive.widget(
                context,
                compact: () => const SizedBox(),
                expanded: () {
                  expensiveBuilds++;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(expensiveBuilds, 0);
  });
}
