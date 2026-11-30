import 'package:flutter/widgets.dart';

import 'responsive_model.dart';
import 'window_size_breakpoints.dart';

/// Publishes the app window's [ResponsiveModel] to a subtree.
///
/// Place this once, above the part of the app that branches on window size —
/// typically around the whole app. Official guidance calls this the page
/// skeleton decision; use `ConstraintScope` instead when a single component
/// should adapt to the space *it* was given.
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => ResponsiveScope(child: child!),
///   home: const HomeScreen(),
/// )
/// ```
///
/// Reads `MediaQuery.widthOf` rather than `sizeOf`, so a height change — the
/// soft keyboard opening, a vertical window drag — does not rebuild this
/// widget. That saves this widget's own build and nothing more: consumers
/// below are separately protected by the aspect split in [ResponsiveModel],
/// which already withholds a rebuild when the class has not changed.
class ResponsiveScope extends StatelessWidget {
  /// Creates a scope. [breakpoints] must be four strictly ascending values.
  const ResponsiveScope({
    super.key,
    this.breakpoints = WindowSizeBreakpoints.material3,
    required this.child,
  });

  /// The thresholds used to classify the window width.
  final List<double> breakpoints;

  /// The subtree that reads this scope.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.widthOf(context);
    return ResponsiveModel(
      windowSize: WindowSizeBreakpoints.resolve(width, breakpoints),
      width: width,
      breakpoints: breakpoints,
      child: child,
    );
  }
}
