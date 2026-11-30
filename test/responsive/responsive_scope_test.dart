import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

Widget _app({
  required Size size,
  List<double>? breakpoints,
  required WidgetBuilder builder,
}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ResponsiveScope(
      breakpoints: breakpoints ?? WindowSizeBreakpoints.material3,
      child: Builder(builder: builder),
    ),
  ),
);

void main() {
  testWidgets('resolves the window size class from the window width', (
    tester,
  ) async {
    final seen = <double, WindowSize>{};
    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        _app(
          size: Size(w, 900),
          builder: (context) {
            seen[w] = ResponsiveModel.windowSizeOf(context);
            return const SizedBox();
          },
        ),
      );
    }

    expect(seen, <double, WindowSize>{
      400: WindowSize.compact,
      700: WindowSize.medium,
      1000: WindowSize.expanded,
      1400: WindowSize.large,
      1800: WindowSize.extraLarge,
    });
  });

  testWidgets('custom thresholds reach a deeply nested reader', (tester) async {
    late WindowSize deep;

    Widget leaf = Builder(
      builder: (context) {
        deep = ResponsiveModel.windowSizeOf(context);
        return const SizedBox();
      },
    );
    for (var i = 0; i < 40; i++) {
      leaf = Padding(padding: EdgeInsets.zero, child: leaf);
    }

    await tester.pumpWidget(
      _app(
        size: const Size(700, 900),
        breakpoints: const <double>[900, 1200, 1500, 1800],
        builder: (context) => leaf,
      ),
    );

    expect(
      deep,
      WindowSize.compact,
      reason: '700dp is compact under a 900dp first threshold',
    );
  });

  testWidgets('changing the thresholds re-resolves the class', (tester) async {
    late WindowSize seen;

    Widget app(List<double> breakpoints) => _app(
      size: const Size(700, 900),
      breakpoints: breakpoints,
      builder: (context) {
        seen = ResponsiveModel.windowSizeOf(context);
        return const SizedBox();
      },
    );

    await tester.pumpWidget(app(WindowSizeBreakpoints.material3));
    expect(seen, WindowSize.medium);

    await tester.pumpWidget(app(const <double>[900, 1200, 1500, 1800]));
    expect(seen, WindowSize.compact);
  });

  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(
      await noDependencyRebuildCount(tester),
      0,
      reason:
          'if this is not 0, the counts below are measuring tree '
          'reconciliation rather than notification',
    );
  });

  testWidgets('a width change within one class rebuilds no consumer', (
    tester,
  ) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          ResponsiveModel.windowSizeOf(context);
          onBuild();
          return const SizedBox();
        },
      ),
      start: 700,
    );

    expect(
      rebuilds,
      0,
      reason: '20 frames inside `medium`; the old scope rebuilt 20 times',
    );
  });

  testWidgets('a height change rebuilds no consumer', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          ResponsiveModel.windowSizeOf(context);
          onBuild();
          return const SizedBox();
        },
      ),
      start: 835,
      vary: RebuildAxis.height,
      frames: 10,
    );

    // What makes this pass: the width is fixed at 700 throughout, so
    // windowSize stays `medium` and updateShouldNotify returns false — the
    // per-aspect method is never even reached. It held before 2.0 for the
    // same reason, so this pins a property rather than proving a fix.
    //
    // Its discriminating power is against resolving the class from the wrong
    // dimension. The band deliberately straddles 840: classify the height
    // here and the class moves medium -> expanded mid-run and this test
    // fails. Verified by mutation. An earlier 900-904 band sat entirely
    // inside `expanded`, so the same bug changed nothing and the test could
    // not fail at all.
    //
    // Deliberately not pinned: that `ResponsiveScope.build` itself does not
    // rebuild on a height change, which is what reading MediaQuery.widthOf
    // rather than sizeOf buys. Observing a widget's own build count requires
    // a counter inside it — one placed in a wrapper reads 1 forever, since
    // the wrapper has no MediaQuery dependency and a child rebuilding does
    // not mark its parent dirty. One StatelessWidget build per height frame
    // is not worth subclassing a public widget to assert.
    expect(rebuilds, 0);
  });
}
