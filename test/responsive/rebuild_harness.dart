import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// Varies one `MediaQuery` dimension via `setState` while keeping [child] the
/// **same widget instance** across frames.
///
/// This matters far more than it looks, and it bit this helper twice.
///
/// Pumping a fresh tree with `tester.pumpWidget` on every frame constructs new
/// widget instances, so `Element.updateChild`'s identity fast path never fires
/// and `ComponentElement.update` calls `rebuild(force: true)` — every consumer
/// rebuilds regardless of any `InheritedWidget` notification. A rebuild count
/// taken that way measures tree reconciliation, not notification, and cannot
/// tell a perfect `InheritedModel` from a plain `InheritedWidget`. Proven by
/// running that shape against `MediaQuery.sizeOf` itself with an unchanged
/// width: five pumps, five rebuilds.
///
/// The second instance of the same mistake: an earlier version of this helper
/// took a `wrap` callback and invoked it inside `build`, so the *wrapper* was
/// reconstructed every frame and force-rebuilt for the same reason, even
/// though the consumer beneath it was held fixed. That made a wrapper's own
/// build count unobservable — it read 4 whether it depended on the width or
/// the whole size. Everything the count is meant to observe must therefore be
/// constructed **once**, outside any `build` method, which is why this widget
/// now takes a single finished [child].
///
/// Always include [noDependencyRebuildCount] as a sanity row in any suite that
/// uses this: if a consumer with no dependency at all rebuilds, the harness is
/// forcing rebuilds and every other number in the file is meaningless.
class RebuildHarness extends StatefulWidget {
  const RebuildHarness({
    super.key,
    required this.start,
    this.vary = RebuildAxis.width,
    required this.child,
  });

  /// The initial value of the varied dimension.
  final double start;

  /// Which dimension changes.
  final RebuildAxis vary;

  /// The whole subtree under test, publishers included. Must be constructed
  /// **once** by the caller, outside any build method.
  final Widget child;

  @override
  State<RebuildHarness> createState() => RebuildHarnessState();
}

/// Which `MediaQuery` dimension a [RebuildHarness] varies.
enum RebuildAxis {
  /// `size.width`.
  width,

  /// `size.height`.
  height,

  /// `viewInsets.bottom`, the way a soft keyboard does. The size is held at
  /// 700x900, so anything that rebuilds along this axis is depending on more
  /// of `MediaQuery` than it needs.
  keyboardInset,
}

class RebuildHarnessState extends State<RebuildHarness> {
  late double _value = widget.start;

  /// Advances the varied dimension by one logical pixel.
  void bump() => setState(() => _value += 1);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: switch (widget.vary) {
      RebuildAxis.width => MediaQueryData(size: Size(_value, 900)),
      RebuildAxis.height => MediaQueryData(size: Size(700, _value)),
      RebuildAxis.keyboardInset => MediaQueryData(
        size: const Size(700, 900),
        viewInsets: EdgeInsets.only(bottom: _value),
      ),
    },
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: widget.child,
    ),
  );
}

/// Counts how many times a consumer rebuilds over [frames] one-pixel changes.
///
/// Both [wrap] and [consumer] are invoked **once**, before the first pump, so
/// every widget whose builds are being counted is the same instance on every
/// frame. See [RebuildHarness] for why that is the whole ballgame.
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
  final tree = wrap(consumer(() => builds++));

  await tester.pumpWidget(
    RebuildHarness(key: key, start: start, vary: vary, child: tree),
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

/// Varies one slot's **width** via `setState` while holding [child] the same
/// widget instance across frames.
///
/// Distinct from [RebuildHarness]: that one varies a dimension of
/// `MediaQuery`, for a consumer that reads `MediaQuery` or
/// `context.windowSize` through `ResponsiveScope`. This one changes an
/// actual `SizedBox` width, so the render tree's own constraints change —
/// the shape a slot-based consumer such as `ConstraintScope` or
/// `ResponsiveGrid.extent`'s `LayoutBuilder` needs in order to see anything
/// happen at all. The window behind the slot is still published through
/// `MediaQuery`/`ResponsiveScope`, held far wider than any slot used with
/// this harness so nothing below ever follows the window instead of the
/// slot.
///
/// Shared by `constraint_scope_rebuild_test.dart` and
/// `responsive_grid_rebuild_test.dart`, which independently reinvented an
/// identical private `_Slot` before this harness absorbed it.
class SlotHarness extends StatefulWidget {
  const SlotHarness({super.key, required this.start, required this.child});

  /// The slot's initial width.
  final double start;

  /// The whole subtree under test. Must be constructed **once** by the
  /// caller, outside any build method — see [RebuildHarness].
  final Widget child;

  @override
  State<SlotHarness> createState() => SlotHarnessState();
}

class SlotHarnessState extends State<SlotHarness> {
  late double _width = widget.start;

  /// Sets the slot's width directly. Callers of this harness need to land on
  /// specific class boundaries, not just advance by one pixel.
  void setWidth(double value) => setState(() => _width = value);

  @override
  Widget build(BuildContext context) => MediaQuery(
    // A window far wider than any slot used with this harness, so nothing
    // below ever follows the window instead of the slot.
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

/// Pumps [child] with the **view** resized to [width], inside a scope.
///
/// Resizing the view rather than only overriding `MediaQuery` is the whole
/// point: an override changes what widgets *read* while the render tree
/// stays at the default 800x600, so any slot wider than 800 is silently
/// clamped and a width assertion measures something other than what it
/// says. Verified twice, independently, before this helper was shared: a
/// `ResponsiveGrid.extent` test written the other way reported three rows
/// where two were expected, because its 900dp slot was really 800; and a
/// `TwoPane` flex test's 900dp pane was actually 800dp, which turned a
/// clean 1:2 split into a one-ULP-off pair of halves that got blamed on
/// `RenderFlex` before the fixture was found to be the one at fault.
Future<void> pumpAt(WidgetTester tester, double width, Widget child) async {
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

/// A [width]-constrained [child], with the constraint actually loosened.
///
/// At the root of a test tree the constraints are tight, so a bare
/// `SizedBox(width: ...)` is forced to the full test-view width and every
/// width measured below it is measured against the wrong number — verified
/// once by a single-child test that asserted 600 and got 800. Wrapping in
/// [Align] loosens the incoming constraints so the [SizedBox] actually gets
/// to pick its own width.
Widget looseWidth(double width, Widget child) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(width: width, child: child),
);
