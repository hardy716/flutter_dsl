import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

/// Publishes [ResponsiveModel] directly so these tests exercise the
/// notification contract without depending on either publisher widget.
Widget _host({required double width, required WidgetBuilder builder}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: ResponsiveModel(
        windowSize: WindowSizeBreakpoints.resolve(width),
        width: width,
        breakpoints: WindowSizeBreakpoints.material3,
        child: Builder(builder: builder),
      ),
    );

/// Publishes a [ResponsiveModel] resolved from the ambient width.
Widget _publish(Widget child) => Builder(
  builder: (context) {
    final width = MediaQuery.widthOf(context);
    return ResponsiveModel(
      windowSize: WindowSizeBreakpoints.resolve(width),
      width: width,
      breakpoints: WindowSizeBreakpoints.material3,
      child: child,
    );
  },
);

void main() {
  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(
      await noDependencyRebuildCount(tester),
      0,
      reason:
          'if this is not 0, every rebuild count in this file is '
          'measuring tree reconciliation rather than notification',
    );
  });

  testWidgets('a width change within one class does not rebuild a class '
      'consumer', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: _publish,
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
      reason:
          'the class never changed across 20 frames inside `medium`; '
          'the old plain InheritedWidget rebuilt 20 times here',
    );
  });

  testWidgets('a width consumer still rebuilds on every width change', (
    tester,
  ) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: _publish,
      consumer: (onBuild) => Builder(
        builder: (context) {
          ResponsiveModel.widthOf(context);
          onBuild();
          return const SizedBox();
        },
      ),
      start: 700,
    );

    expect(
      rebuilds,
      20,
      reason: 'asking for the width must still mean what it says',
    );
  });

  testWidgets('crossing a threshold does rebuild a class consumer', (
    tester,
  ) async {
    var classBuilds = 0;
    late WindowSize seen;

    Widget app(double w) => _host(
      width: w,
      builder: (context) {
        seen = ResponsiveModel.windowSizeOf(context);
        classBuilds++;
        return const SizedBox();
      },
    );

    await tester.pumpWidget(app(820));
    final base = classBuilds;
    expect(seen, WindowSize.medium);

    await tester.pumpWidget(app(860));
    expect(classBuilds - base, 1);
    expect(seen, WindowSize.expanded);
  });

  testWidgets('a nested publisher shadows an outer one', (tester) async {
    late WindowSize outer;
    late WindowSize inner;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ResponsiveModel(
          windowSize: WindowSize.extraLarge,
          width: 1800,
          breakpoints: WindowSizeBreakpoints.material3,
          child: Builder(
            builder: (context) {
              outer = ResponsiveModel.windowSizeOf(context);
              return ResponsiveModel(
                windowSize: WindowSize.compact,
                width: 320,
                breakpoints: WindowSizeBreakpoints.material3,
                child: Builder(
                  builder: (context) {
                    inner = ResponsiveModel.windowSizeOf(context);
                    return const SizedBox();
                  },
                ),
              );
            },
          ),
        ),
      ),
    );

    expect(outer, WindowSize.extraLarge);
    expect(
      inner,
      WindowSize.compact,
      reason: 'the nearest publisher must win, so a slot can override',
    );
  });

  testWidgets('with no publisher, lookups fall back to MediaQuery', (
    tester,
  ) async {
    late WindowSize size;
    late double width;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1300, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(
            builder: (context) {
              size = ResponsiveModel.windowSizeOf(context);
              width = ResponsiveModel.widthOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(size, WindowSize.large);
    expect(width, 1300);
  });

  testWidgets('breakpointsOf reports the thresholds in force', (tester) async {
    late List<double> fromScope;
    late List<double> fromFallback;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ResponsiveModel(
          windowSize: WindowSize.compact,
          width: 320,
          breakpoints: const <double>[900, 1200, 1500, 1800],
          child: Builder(
            builder: (context) {
              fromScope = ResponsiveModel.breakpointsOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(400, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(
            builder: (context) {
              fromFallback = ResponsiveModel.breakpointsOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(fromScope, const <double>[900, 1200, 1500, 1800]);
    expect(fromFallback, WindowSizeBreakpoints.material3);
  });

  testWidgets('breakpointsOf sees a threshold change at a stable class', (
    tester,
  ) async {
    // 700dp is `medium` under both lists, so `windowSize` never changes.
    // While `breakpointsOf` subscribed to the windowSize aspect, that made
    // this consumer read the old thresholds forever: updateShouldNotify saw
    // the list differ and notified, but updateShouldNotifyDependent compared
    // only windowSize, found it equal, and withheld the rebuild. The
    // consumer is held as one widget instance so a rebuild can only come
    // from a notification.
    final key = GlobalKey<_ThresholdSwapState>();
    final seen = <List<double>>[];

    final consumer = Builder(
      builder: (context) {
        seen.add(ResponsiveModel.breakpointsOf(context));
        return const SizedBox();
      },
    );

    await tester.pumpWidget(_ThresholdSwap(key: key, child: consumer));
    expect(seen.last, const <double>[600, 840, 1200, 1600]);

    key.currentState!.swap();
    await tester.pump();

    expect(seen.last, const <double>[
      650,
      900,
      1300,
      1700,
    ], reason: 'a breakpointsOf consumer must not read a stale threshold list');
  });

  testWidgets('a windowSize consumer ignores a threshold-only change', (
    tester,
  ) async {
    // The other half of the contract: the fix must not make every class
    // consumer rebuild for a change none of them can observe. 700dp is
    // `medium` before and after, so there is nothing for this one to see.
    final key = GlobalKey<_ThresholdSwapState>();
    var builds = 0;

    final consumer = Builder(
      builder: (context) {
        context.windowSize;
        builds++;
        return const SizedBox();
      },
    );

    await tester.pumpWidget(_ThresholdSwap(key: key, child: consumer));
    final base = builds;

    key.currentState!.swap();
    await tester.pump();

    expect(builds - base, 0);
  });
}

/// Swaps the threshold list while holding [child] as one widget instance, so
/// any rebuild of it must have come from an inherited-model notification.
class _ThresholdSwap extends StatefulWidget {
  const _ThresholdSwap({super.key, required this.child});

  final Widget child;

  @override
  State<_ThresholdSwap> createState() => _ThresholdSwapState();
}

class _ThresholdSwapState extends State<_ThresholdSwap> {
  List<double> _breakpoints = const <double>[600, 840, 1200, 1600];

  /// Moves every threshold without moving 700dp out of `medium`.
  void swap() =>
      setState(() => _breakpoints = const <double>[650, 900, 1300, 1700]);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: const MediaQueryData(size: Size(700, 900)),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: ResponsiveScope(breakpoints: _breakpoints, child: widget.child),
    ),
  );
}
