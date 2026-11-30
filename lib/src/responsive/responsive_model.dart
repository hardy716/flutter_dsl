import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import 'window_size.dart';
import 'window_size_breakpoints.dart';

/// The parts of [ResponsiveModel] a dependent can subscribe to separately.
///
/// This split is the whole point of the widget. Converting a continuous width
/// into a discrete [WindowSize] is only worth something if consumers can
/// depend on the *class* — otherwise every frame of a window drag rebuilds
/// everything, and the abstraction has bought nothing over reading
/// `MediaQuery` directly.
enum ResponsiveAspect {
  /// The [WindowSize] class. Changes a handful of times in a session.
  windowSize,

  /// The raw width in logical pixels. Changes every frame of a resize.
  width,

  /// The threshold list itself. Changes only if the app reconfigures it.
  ///
  /// Separate from [windowSize] because the two are genuinely independent: a
  /// new threshold list can leave the resolved class untouched (700dp is
  /// `medium` under both `[600, 840, …]` and `[650, 900, …]`). Folding this
  /// into [windowSize] made [ResponsiveModel.breakpointsOf] read a stale
  /// list in exactly that case, and widening the [windowSize] arm instead
  /// would rebuild every class consumer for a change none of them can see.
  breakpoints,
}

/// Publishes a resolved [WindowSize] and the width it came from.
///
/// An [InheritedModel] rather than a plain [InheritedWidget], so that
/// [windowSizeOf] and [widthOf] create *different* dependencies —
/// mirroring how `MediaQuery` itself is built. Two widgets publish this:
/// `ResponsiveScope` (from the app window) and `ConstraintScope` (from the
/// parent's constraints). Because [InheritedModel] resolves to the nearest
/// supporting model, a nested publisher shadows an outer one, which is what
/// lets a component resolve against its own slot.
class ResponsiveModel extends InheritedModel<ResponsiveAspect> {
  /// Creates a publisher. Prefer `ResponsiveScope` or `ConstraintScope`;
  /// construct this directly only when supplying a size from elsewhere, such
  /// as in a test or a golden.
  const ResponsiveModel({
    super.key,
    required this.windowSize,
    required this.width,
    required this.breakpoints,
    required super.child,
  });

  /// The resolved window size class for this subtree.
  final WindowSize windowSize;

  /// The width, in logical pixels, that [windowSize] was resolved from.
  final double width;

  /// The thresholds used to resolve [windowSize].
  final List<double> breakpoints;

  /// The nearest [WindowSize], depending only on the class.
  ///
  /// The caller rebuilds when the class changes and **not** when the width
  /// changes within a class.
  ///
  /// Falls back to `MediaQuery` with the Material 3 thresholds when no
  /// publisher is present, so the DSL works with no setup — but **that
  /// fallback costs the optimization**. `MediaQuery.widthOf` depends on the
  /// width, so without a `ResponsiveScope` above it the caller rebuilds on
  /// every frame of a resize: measured, 20 rebuilds across 20 one-pixel
  /// frames against 0 with a scope. The scope is what buys the zero; the
  /// enum alone does not.
  static WindowSize windowSizeOf(BuildContext context) {
    final data = InheritedModel.inheritFrom<ResponsiveModel>(
      context,
      aspect: ResponsiveAspect.windowSize,
    );
    if (data != null) {
      return data.windowSize;
    }
    return WindowSizeBreakpoints.resolve(MediaQuery.widthOf(context));
  }

  /// The nearest width in logical pixels, depending only on the width.
  ///
  /// Rebuilds the caller on every change. Use [windowSizeOf] unless the exact
  /// width genuinely matters.
  static double widthOf(BuildContext context) {
    final data = InheritedModel.inheritFrom<ResponsiveModel>(
      context,
      aspect: ResponsiveAspect.width,
    );
    return data?.width ?? MediaQuery.widthOf(context);
  }

  /// The thresholds in force for this subtree.
  static List<double> breakpointsOf(BuildContext context) {
    final data = InheritedModel.inheritFrom<ResponsiveModel>(
      context,
      aspect: ResponsiveAspect.breakpoints,
    );
    return data?.breakpoints ?? WindowSizeBreakpoints.material3;
  }

  @override
  bool updateShouldNotify(ResponsiveModel oldWidget) =>
      windowSize != oldWidget.windowSize ||
      width != oldWidget.width ||
      !listEquals(breakpoints, oldWidget.breakpoints);

  @override
  bool updateShouldNotifyDependent(
    ResponsiveModel oldWidget,
    Set<ResponsiveAspect> dependencies,
  ) => dependencies.any(
    (dependency) => switch (dependency) {
      ResponsiveAspect.windowSize => windowSize != oldWidget.windowSize,
      ResponsiveAspect.width => width != oldWidget.width,
      ResponsiveAspect.breakpoints => !listEquals(
        breakpoints,
        oldWidget.breakpoints,
      ),
    },
  );
}
