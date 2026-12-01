import 'package:flutter/widgets.dart';

import 'responsive_context.dart';
import 'window_size.dart';

/// Show, hide, or wrap a widget according to the nearest window size class.
///
/// These replace the device-named `hideOnMobile` / `onDesktop` family. A range
/// over the Material 3 classes is what those were approximating, and it can
/// express the `medium` / `expanded` boundary that device names cannot.
///
/// Each of these inserts one `Builder`, which is what lets them take no
/// `BuildContext` argument. That builder depends on the class only, so it
/// rebuilds when the class changes and not on every pixel of a resize.
///
/// There is deliberately no `hiddenUpTo`. [visibleFrom] and [visibleUpTo]
/// already cover both directions, and [hiddenFrom] is sugar for
/// `visibleUpTo(theClassBelow)` — kept because "hidden from `large` up" is
/// how the requirement is usually phrased. A fourth spelling of the same
/// range would grow the surface without adding reach. [onAtLeast] and
/// [onAtMost] are a different case: before `onAtMost` existed, "transform at
/// this class and narrower" had no one-call form at all.
extension ResponsiveVisibility on Widget {
  /// Shows this widget when the class is [min] or wider, and nothing
  /// otherwise.
  Widget visibleFrom(WindowSize min) => Builder(
    builder: (context) =>
        context.windowSize.atLeast(min) ? this : const SizedBox.shrink(),
  );

  /// Hides this widget when the class is [min] or wider — the complement of
  /// [visibleFrom].
  Widget hiddenFrom(WindowSize min) => Builder(
    builder: (context) =>
        context.windowSize.atLeast(min) ? const SizedBox.shrink() : this,
  );

  /// Shows this widget when the class is [max] or narrower.
  Widget visibleUpTo(WindowSize max) => Builder(
    builder: (context) =>
        context.windowSize.atMost(max) ? this : const SizedBox.shrink(),
  );

  /// Applies [transform] when the class is [min] or wider, and leaves this
  /// widget untouched otherwise.
  ///
  /// ```dart
  /// const Text('Title').onAtLeast(
  ///   WindowSize.expanded,
  ///   (w) => Center(child: w),
  /// )
  /// ```
  Widget onAtLeast(WindowSize min, Widget Function(Widget child) transform) =>
      Builder(
        builder: (context) =>
            context.windowSize.atLeast(min) ? transform(this) : this,
      );

  /// Applies [transform] when the class is [max] or narrower, and leaves this
  /// widget untouched otherwise — the mirror of [onAtLeast].
  ///
  /// `onAtMost(WindowSize.compact, …)` is the one-call form of "only on the
  /// narrowest class", since nothing is narrower than `compact`; it is what
  /// 1.x's `onMobile` translates to.
  ///
  /// ```dart
  /// const Text('Title').onAtMost(
  ///   WindowSize.medium,
  ///   (w) => Center(child: w),
  /// )
  /// ```
  Widget onAtMost(WindowSize max, Widget Function(Widget child) transform) =>
      Builder(
        builder: (context) =>
            context.windowSize.atMost(max) ? transform(this) : this,
      );
}
