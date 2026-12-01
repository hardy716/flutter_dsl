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
  /// A non-finite [width] resolves to [WindowSize.compact], as a safety net
  /// for direct callers. Nothing inside this package can reach it: both
  /// publishers feed this a finite number — `ResponsiveScope` from
  /// `MediaQuery.widthOf`, and `ConstraintScope` only after checking
  /// `constraints.maxWidth.isFinite` and deferring to the enclosing width
  /// otherwise. Returning the narrowest class rather than throwing is the
  /// lesser evil for a caller who does reach it; `compact` over
  /// `extraLarge` is arbitrary, since neither describes an unbounded space.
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
    // Strict ascent alone admits two shapes that silently make a class
    // unreachable: a negative first threshold (no width is below it, so
    // `compact` can never be returned) and an infinite last one (no width is
    // above it, so `extraLarge` can never be). Both pass the check above.
    // NaN is caught by it only as a side effect of every NaN comparison being
    // false, which is too incidental to rely on.
    assert(
      thresholds.every((t) => t.isFinite && !t.isNegative),
      'Thresholds must be finite and non-negative, got $thresholds. A '
      'negative first threshold makes WindowSize.compact unreachable; an '
      'infinite last one makes WindowSize.extraLarge unreachable.',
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
