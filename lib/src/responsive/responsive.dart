import 'package:flutter/widgets.dart';

import 'responsive_context.dart';
import 'window_size.dart';

/// Picks a value, or builds a widget, per Material 3 window size class.
///
/// Every entry point names the classes. None names a device: official
/// guidance is explicit that device type and available space are unrelated,
/// and `mobile` / `tablet` / `desktop` parameters cannot express the
/// distinction between `medium` and `expanded` at all — which is the
/// distinction Material 3 windowing adds.
///
/// Resolves against the nearest scope, so inside a `ConstraintScope` these
/// answer for the component's own slot rather than the app window.
class Responsive {
  const Responsive._();

  /// Picks a plain value for the current class, falling back to the nearest
  /// smaller class that was supplied.
  ///
  /// Eager by design: for a `double` or a `Color` a thunk would allocate a
  /// closure to save nothing. Use [widget] when the branches are widgets.
  ///
  /// ```dart
  /// padding: EdgeInsets.all(
  ///   Responsive.value<double>(context, compact: 8, expanded: 24),
  /// )
  /// ```
  static T value<T extends Object>(
    BuildContext context, {
    required T compact,
    T? medium,
    T? expanded,
    T? large,
    T? extraLarge,
  }) => switch (context.windowSize) {
    WindowSize.compact => compact,
    WindowSize.medium => medium ?? compact,
    WindowSize.expanded => expanded ?? medium ?? compact,
    WindowSize.large => large ?? expanded ?? medium ?? compact,
    WindowSize.extraLarge =>
      extraLarge ?? large ?? expanded ?? medium ?? compact,
  };

  /// Builds the widget for the current class, falling back to the nearest
  /// smaller class that was supplied.
  ///
  /// Takes builders, not widgets, so only the selected branch is ever
  /// constructed — passing widgets directly would build every branch on every
  /// frame and throw all but one away, which is what the API this replaces
  /// did.
  ///
  /// ```dart
  /// Responsive.widget(
  ///   context,
  ///   compact: () => const _Stacked(),
  ///   expanded: () => const _SideBySide(),
  /// )
  /// ```
  static Widget widget(
    BuildContext context, {
    required Widget Function() compact,
    Widget Function()? medium,
    Widget Function()? expanded,
    Widget Function()? large,
    Widget Function()? extraLarge,
  }) => value<Widget Function()>(
    context,
    compact: compact,
    medium: medium,
    expanded: expanded,
    large: large,
    extraLarge: extraLarge,
  )();

  /// Builds a value for the current class, requiring an answer for **every**
  /// class.
  ///
  /// Use this when each class genuinely differs and you want the compiler to
  /// refuse a half-finished decision. A `switch` on
  /// [ResponsiveContext.windowSize] is equally exhaustive and equally valid;
  /// this form exists because named parameters read better inside a widget
  /// tree.
  static T bucket<T>(
    BuildContext context, {
    required T Function() compact,
    required T Function() medium,
    required T Function() expanded,
    required T Function() large,
    required T Function() extraLarge,
  }) => switch (context.windowSize) {
    WindowSize.compact => compact(),
    WindowSize.medium => medium(),
    WindowSize.expanded => expanded(),
    WindowSize.large => large(),
    WindowSize.extraLarge => extraLarge(),
  };
}
