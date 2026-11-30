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
enum WindowSize {
  /// Narrower than 600dp. Phones in portrait, small windows.
  compact,

  /// 600dp to 839dp. Phones in landscape, small tablets, half-screen windows.
  medium,

  /// 840dp to 1199dp. Tablets, foldables unfolded.
  expanded,

  /// 1200dp to 1599dp. Desktop windows.
  large,

  /// 1600dp and wider. Large desktop windows, external monitors.
  extraLarge;

  /// Whether this class is [min] or wider.
  bool atLeast(WindowSize min) => index >= min.index;

  /// Whether this class is [max] or narrower.
  bool atMost(WindowSize max) => index <= max.index;
}
