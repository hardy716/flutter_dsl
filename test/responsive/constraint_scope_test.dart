import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

void main() {
  testWidgets('resolves from the slot, not the window', (tester) async {
    late WindowSize fromWindow;
    late WindowSize fromSlot;

    await tester.pumpWidget(
      MediaQuery(
        // A wide window...
        data: const MediaQueryData(size: Size(1800, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: Builder(
              builder: (context) {
                fromWindow = context.windowSize;
                // ...containing a narrow slot.
                // Align loosens the constraint. Without it the SizedBox
                // cannot narrow: pumpWidget lays the tree out under
                // RenderView with tight constraints at the 800x600 test
                // surface, and RenderConstrainedBox clamps its requested
                // width by what it is given — so LayoutBuilder would see
                // 800 and this test would pass or fail for the wrong reason.
                return Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 320,
                    child: ConstraintScope(
                      builder: (context) {
                        fromSlot = context.windowSize;
                        return const SizedBox();
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(fromWindow, WindowSize.extraLarge);
    expect(
      fromSlot,
      WindowSize.compact,
      reason: 'a 320dp slot is compact however wide the window is',
    );
  });

  testWidgets('an unbounded slot falls back to the ambient width', (
    tester,
  ) async {
    late WindowSize seen;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1400, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              // Horizontally unbounded: constraints.maxWidth is infinity.
              child: ConstraintScope(
                builder: (context) {
                  seen = context.windowSize;
                  return const SizedBox(width: 10);
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      seen,
      WindowSize.large,
      reason:
          'an infinite constraint must defer to the enclosing width, '
          'not classify as compact',
    );
  });

  testWidgets('honours custom thresholds for the slot', (tester) async {
    late WindowSize seen;

    // The slot (950dp) exceeds the default 800x600 test surface, so Align
    // alone is not enough: Align loosens the *minimum*, but the *maximum*
    // is still whatever the test surface is, and a SizedBox cannot widen
    // past that. Resize the surface to match the declared MediaQueryData so
    // 950dp is actually available to lay out into.
    tester.view.physicalSize = const Size(1800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1800, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 950,
              child: ConstraintScope(
                breakpoints: const <double>[900, 1200, 1500, 1800],
                builder: (context) {
                  seen = context.windowSize;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      ),
    );

    // 950dp is `medium` under a 900dp first threshold, and would be `compact`
    // under the Material 3 default of 600 — so this fails if the custom
    // thresholds are ignored. It also fails at the 800dp the test surface
    // would impose without the Align above.
    expect(seen, WindowSize.medium);
  });

  testWidgets('nests: an inner slot shadows an outer one', (tester) async {
    late WindowSize outer;
    late WindowSize inner;

    // The outer slot (1000dp) exceeds the default 800x600 test surface, so
    // Align alone is not enough: it loosens the minimum, not the maximum.
    // Resize the surface to match the declared MediaQueryData.
    tester.view.physicalSize = const Size(1800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1800, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 1000,
              child: ConstraintScope(
                builder: (context) {
                  outer = context.windowSize;
                  return Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: 300,
                      child: ConstraintScope(
                        builder: (context) {
                          inner = context.windowSize;
                          return const SizedBox();
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(outer, WindowSize.expanded);
    expect(inner, WindowSize.compact);
  });

  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(await noDependencyRebuildCount(tester), 0);
  });

  testWidgets('a window resize does not rebuild a bounded slot', (
    tester,
  ) async {
    var scopeBuilds = 0;

    final rebuilds = await countRebuilds(
      tester,
      // A fixed 280dp slot: its own constraints never change, so neither it
      // nor its body has any reason to rebuild when the window is dragged.
      wrap: (child) => ResponsiveScope(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 280,
            child: ConstraintScope(
              builder: (context) {
                scopeBuilds++;
                return child;
              },
            ),
          ),
        ),
      ),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      start: 700,
    );

    expect(rebuilds, 0, reason: 'the slot class never changed');
    // One build for the initial pump and none for the 20 window frames. The
    // fallback width is read lazily, so a bounded slot registers no
    // dependency on the enclosing scope at all. Capturing it eagerly makes
    // this 21.
    expect(
      scopeBuilds,
      1,
      reason: 'a bounded slot must not depend on the window width',
    );
  });
}
