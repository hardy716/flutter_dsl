import 'window_size.dart';

/// Classifies a width in logical pixels into a [WindowSize].
///
/// Pure functions — no widgets, no context. The thresholds are the lower
/// bounds of `medium`, `expanded`, `large` and `extraLarge`; anything below
/// the first is `compact`.
class WindowSizeBreakpoints {
  const WindowSizeBreakpoints._();

  /// The thresholds Material 3 recommends for window size classes.
  static const List<double> material3 = <double>[600, 840, 1200, 1600];

  /// Returns the [WindowSize] for [width], using [thresholds].
  ///
  /// A non-finite [width] resolves to [WindowSize.compact]. That case is
  /// reachable in practice: an unbounded `LayoutBuilder` constraint reports
  /// `double.infinity`, and crashing a build over it would be worse than
  /// treating the slot as the narrowest class.
  static WindowSize resolve(
    double width, [
    List<double> thresholds = material3,
  ]) {
    assert(
      thresholds.length == 4,
      'Expected exactly four ascending thresholds (the lower bounds of '
      'medium, expanded, large and extraLarge), got ${thresholds.length}.',
    );
    assert(
      thresholds[0] < thresholds[1] &&
          thresholds[1] < thresholds[2] &&
          thresholds[2] < thresholds[3],
      'Thresholds must ascend strictly, got $thresholds.',
    );

    if (!width.isFinite) {
      return WindowSize.compact;
    }
    if (width < thresholds[0]) {
      return WindowSize.compact;
    }
    if (width < thresholds[1]) {
      return WindowSize.medium;
    }
    if (width < thresholds[2]) {
      return WindowSize.expanded;
    }
    if (width < thresholds[3]) {
      return WindowSize.large;
    }
    return WindowSize.extraLarge;
  }
}
