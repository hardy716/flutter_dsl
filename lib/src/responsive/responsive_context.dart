import 'package:flutter/widgets.dart';

import 'responsive_model.dart';
import 'window_size.dart';

/// Terse reads of the nearest responsive scope.
extension ResponsiveContext on BuildContext {
  /// The nearest [WindowSize] class.
  ///
  /// Depends on the class only: the caller rebuilds when the class changes
  /// and not on every pixel of a resize. `switch` on this when each class
  /// needs its own answer — Dart will not compile the switch until all five
  /// are covered.
  ///
  /// Works with no `ResponsiveScope` in the tree, falling back to
  /// `MediaQuery` and the Material 3 thresholds, so the DSL is useful before
  /// anyone configures anything — but the fallback reads the width, so it
  /// rebuilds on every frame of a resize. Add a `ResponsiveScope` once, near
  /// the root, to get the class-only dependency this doc describes. Measured:
  /// 0 rebuilds across a 20-frame resize with a scope, 20 without one.
  WindowSize get windowSize => ResponsiveModel.windowSizeOf(this);

  /// The nearest width in logical pixels.
  ///
  /// Depends on the width, so the caller rebuilds on every change. Prefer
  /// [windowSize] unless the exact number genuinely matters — that is the
  /// difference between rebuilding a handful of times in a session and
  /// rebuilding on every frame of a window drag.
  double get windowWidth => ResponsiveModel.widthOf(this);
}
