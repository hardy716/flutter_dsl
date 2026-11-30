// A benchmark, not a test. It lives outside `test/` on purpose: `flutter test`
// only scans that directory, and a wall-clock assertion in CI is a flaky test
// waiting to happen. The *properties* this measures are pinned, without
// timing, in `test/responsive/rebuild_cost_test.dart`.
//
// Run it explicitly:
//
//     flutter test benchmark/responsive_rebuild_benchmark.dart
//
// What it compares, on a tree of 300 consumers:
//
//   - 2.0: each consumer reads `Responsive.value`, which depends on the
//     window size *class*.
//   - The 1.x shape: each consumer reads `MediaQuery.sizeOf(context).width`
//     and buckets it itself, so each depends on the raw dimensions.
//
// and in two regimes: frames that do not cross a threshold (the overwhelming
// majority of a window drag) and frames that do.
//
// Read the ratios, not the absolute microseconds. These are JIT, headless,
// build-and-notify numbers from the Dart VM on one machine — not release-mode
// AOT on a device, and they exclude raster entirely. Build work is what this
// change affects, which is why that is what is measured.
//
// ignore_for_file: avoid_print

import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many consumers read the window size in the tree under test.
const _consumers = 300;

/// Frames measured per regime, after discarding warm-up frames.
const _frames = 60;

/// A consumer subtree with a realistic *build* cost.
///
/// Build cost, not paint cost, is what a rebuild pays, so depth is what
/// matters here. Twenty-four nodes is a modest real row — an icon, two lines
/// of text and a trailing control reaches it easily.
Widget _deepLeaf(double pad) {
  Widget leaf = SizedBox(height: 2, width: pad * 2);
  for (var i = 0; i < 24; i++) {
    leaf = Padding(padding: EdgeInsets.all(pad / 24), child: leaf);
  }
  return DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFF112233),
      borderRadius: BorderRadius.circular(pad),
    ),
    child: leaf,
  );
}

Widget _shallowLeaf(double pad) => SizedBox(height: 1, width: pad);

/// A `Stack` rather than a `Column`: children get loose constraints and their
/// heights do not sum, so 300 deep leaves cannot overflow the test surface.
/// An overflow throws once per child per frame, and catching 300 exceptions a
/// frame swamps the thing being measured.
Widget _tree(Widget Function(double) leaf, {required bool viaDsl}) => Stack(
  children: List<Widget>.generate(
    _consumers,
    (_) => Builder(
      builder: (context) {
        if (viaDsl) {
          return leaf(
            Responsive.value<double>(
              context,
              compact: 8,
              medium: 16,
              expanded: 24,
              large: 32,
              extraLarge: 40,
            ),
          );
        }
        final width = MediaQuery.sizeOf(context).width;
        return leaf(
          width < 600
              ? 8
              : width < 840
              ? 16
              : width < 1200
              ? 24
              : width < 1600
              ? 32
              : 40,
        );
      },
    ),
  ),
);

Future<double> _usPerFrame(
  WidgetTester tester,
  GlobalKey<_DriverState> key, {
  required bool crossing,
}) async {
  for (var i = 0; i < 5; i++) {
    key.currentState!.setWidth(700);
    await tester.pump();
  }
  final sw = Stopwatch()..start();
  for (var i = 0; i < _frames; i++) {
    // 700 and 900 sit either side of the 840dp medium/expanded threshold;
    // bump() moves one pixel and never leaves `medium`.
    crossing
        ? key.currentState!.setWidth(i.isEven ? 900 : 700)
        : key.currentState!.bump();
    await tester.pump();
  }
  sw.stop();
  return sw.elapsedMicroseconds / _frames;
}

void main() {
  test('WindowSizeBreakpoints.resolve, per call', () {
    void run(int iterations) {
      for (var i = 0; i < iterations; i++) {
        WindowSizeBreakpoints.resolve(1000);
      }
    }

    run(500000);
    final sw = Stopwatch()..start();
    run(2000000);
    sw.stop();
    print(
      'classifier: ${(sw.elapsedMicroseconds * 1000 / 2000000).toStringAsFixed(1)} ns/call',
    );
  });

  for (final (name, leaf) in <(String, Widget Function(double))>[
    ('shallow leaf', _shallowLeaf),
    ('24-node leaf', _deepLeaf),
  ]) {
    for (final crossing in [false, true]) {
      final regime = crossing ? 'crossing  ' : 'within one class';

      testWidgets('$name / $regime / 2.0', (tester) async {
        final key = GlobalKey<_DriverState>();
        await tester.pumpWidget(
          _Driver(
            key: key,
            child: ResponsiveScope(child: _tree(leaf, viaDsl: true)),
          ),
        );
        final us = await _usPerFrame(tester, key, crossing: crossing);
        print('$name | $regime | 2.0      | ${us.toStringAsFixed(0)} us/frame');
      });

      testWidgets('$name / $regime / 1.x shape', (tester) async {
        final key = GlobalKey<_DriverState>();
        await tester.pumpWidget(
          _Driver(key: key, child: _tree(leaf, viaDsl: false)),
        );
        final us = await _usPerFrame(tester, key, crossing: crossing);
        print('$name | $regime | 1.x shape| ${us.toStringAsFixed(0)} us/frame');
      });
    }
  }

  testWidgets('floor: a scope with no consumers at all', (tester) async {
    final key = GlobalKey<_DriverState>();
    await tester.pumpWidget(
      _Driver(
        key: key,
        child: const ResponsiveScope(child: SizedBox()),
      ),
    );
    final us = await _usPerFrame(tester, key, crossing: false);
    print('floor (no consumers): ${us.toStringAsFixed(0)} us/frame');
  });
}

/// Drives one `MediaQuery` width while holding the subtree as a single widget
/// instance, so a rebuild below can only come from a notification.
class _Driver extends StatefulWidget {
  const _Driver({super.key, required this.child});

  final Widget child;

  @override
  State<_Driver> createState() => _DriverState();
}

class _DriverState extends State<_Driver> {
  double _width = 700;

  void bump() => setState(() => _width += 1);

  void setWidth(double width) => setState(() => _width = width);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQueryData(size: Size(_width, 4000)),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: widget.child,
    ),
  );
}
