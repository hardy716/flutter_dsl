import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Varies one `MediaQuery` dimension via `setState` while keeping the consumer
/// subtree the **same widget instance** across frames.
///
/// This matters far more than it looks. Pumping a fresh tree with
/// `tester.pumpWidget` on every frame constructs new widget instances, so
/// `Element.updateChild`'s identity fast path never fires and
/// `ComponentElement.update` calls `rebuild(force: true)` — every consumer
/// rebuilds regardless of any `InheritedWidget` notification. A rebuild count
/// taken that way measures tree reconciliation, not notification, and cannot
/// tell a perfect `InheritedModel` from a plain `InheritedWidget`. Proven by
/// running that shape against `MediaQuery.sizeOf` itself with an unchanged
/// width: five pumps, five rebuilds.
///
/// Always include [noDependencyRebuildCount] as a sanity row in any suite that
/// uses this: if a consumer with no dependency at all rebuilds, the harness is
/// forcing rebuilds and every other number in the file is meaningless.
class RebuildHarness extends StatefulWidget {
  const RebuildHarness({
    super.key,
    required this.child,
    required this.wrap,
    required this.start,
    this.vary = RebuildAxis.width,
  });

  /// Must be constructed **once** by the caller, outside any build method.
  final Widget child;

  /// Wraps [child] in whatever publisher is under test.
  final Widget Function(Widget child) wrap;

  /// The initial value of the varied dimension.
  final double start;

  /// Which dimension changes.
  final RebuildAxis vary;

  @override
  State<RebuildHarness> createState() => RebuildHarnessState();
}

/// Which `MediaQuery` dimension a [RebuildHarness] varies.
enum RebuildAxis { width, height }

class RebuildHarnessState extends State<RebuildHarness> {
  late double _value = widget.start;

  /// Advances the varied dimension by one logical pixel.
  void bump() => setState(() => _value += 1);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQueryData(
      size: switch (widget.vary) {
        RebuildAxis.width => Size(_value, 900),
        RebuildAxis.height => Size(700, _value),
      },
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: widget.wrap(widget.child),
    ),
  );
}

/// Counts how many times a consumer rebuilds over [frames] one-pixel changes.
///
/// [consumer] is called **once** to build the subtree; it receives a callback
/// to invoke inside its own `build`.
Future<int> countRebuilds(
  WidgetTester tester, {
  required Widget Function(Widget child) wrap,
  required Widget Function(void Function() onBuild) consumer,
  required double start,
  RebuildAxis vary = RebuildAxis.width,
  int frames = 20,
}) async {
  var builds = 0;
  final key = GlobalKey<RebuildHarnessState>();
  final child = consumer(() => builds++);

  await tester.pumpWidget(
    RebuildHarness(
      key: key,
      wrap: wrap,
      start: start,
      vary: vary,
      child: child,
    ),
  );
  final base = builds;

  for (var i = 0; i < frames; i++) {
    key.currentState!.bump();
    await tester.pump();
  }
  return builds - base;
}

/// The sanity row: a consumer that depends on nothing must never rebuild.
Future<int> noDependencyRebuildCount(WidgetTester tester) => countRebuilds(
  tester,
  wrap: (child) => child,
  consumer: (onBuild) => Builder(
    builder: (context) {
      onBuild();
      return const SizedBox();
    },
  ),
  start: 700,
);
