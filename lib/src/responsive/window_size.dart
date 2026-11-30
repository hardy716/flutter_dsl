/// A Material 3 window size class.
///
/// Named for the **window**, not the device. Official Flutter guidance is
/// explicit that the two are not connected: an app may be running in a
/// resizable window on ChromeOS, side by side in a tablet's multi-window
/// mode, or in picture-in-picture on a phone. There is deliberately no
/// `isMobile` / `isTablet` / `isDesktop` here — branching on device type is
/// the thing that guidance warns against, and the names invite it.
///
/// Use [atLeast] / [atMost] to express a range, or `switch` on the value when
/// every class needs its own answer — Dart's exhaustiveness check will then
/// refuse to compile until you have covered all five.
///
/// The dp ranges below are the Material 3 defaults
/// (`WindowSizeBreakpoints.material3`). They are what a scope uses unless the
/// app passes its own `breakpoints`, in which case the boundaries move but
/// the ordering — and everything [atLeast] and [atMost] mean — does not.
enum WindowSize {
  /// Narrower than the first threshold (600dp by default). Phones in
  /// portrait, small windows.
  compact,

  /// First to second threshold (600-839dp by default). Phones in landscape,
  /// small tablets, half-screen windows.
  medium,

  /// Second to third threshold (840-1199dp by default). Tablets, foldables
  /// unfolded.
  expanded,

  /// Third to fourth threshold (1200-1599dp by default). Desktop windows.
  large,

  /// The fourth threshold and wider (1600dp by default). Large desktop
  /// windows, external monitors.
  extraLarge;

  /// Whether this class is [min] or wider.
  bool atLeast(WindowSize min) => index >= min.index;

  /// Whether this class is [max] or narrower.
  bool atMost(WindowSize max) => index <= max.index;
}
