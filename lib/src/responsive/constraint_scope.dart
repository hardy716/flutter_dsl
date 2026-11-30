import 'package:flutter/widgets.dart';

import 'responsive_model.dart';
import 'window_size_breakpoints.dart';

/// Resolves a window size class from the constraints **this widget** was
/// given, rather than from the app window.
///
/// Official guidance splits responsive decisions in two: the app window
/// decides the page skeleton, and the space a component is handed decides how
/// that component lays itself out. A card inside a 300dp sidebar should behave
/// like a narrow surface even on an 1800dp monitor; wrapping it here makes
/// that true without changing any of its code.
///
/// Publishes the same [ResponsiveModel] that `ResponsiveScope` does, so every
/// helper keeps working and simply re-resolves against the slot:
///
/// ```dart
/// SizedBox(
///   width: 280,
///   child: ConstraintScope(
///     builder: (context) => Responsive.widget(
///       context,
///       compact: () => const _Stacked(),
///       medium: () => const _SideBySide(),
///     ),
///   ),
/// )
/// ```
///
/// A horizontally unbounded slot — inside a horizontal `ListView`, say —
/// reports `double.infinity`, which no class can describe. In that case this
/// defers to the enclosing width instead of inventing an answer, and only
/// then does it depend on that width: a bounded slot registers no dependency
/// on the enclosing scope at all, so a window resize that leaves its own
/// constraints alone does not rebuild it.
class ConstraintScope extends StatelessWidget {
  /// Creates a slot-based scope. [breakpoints] must be four strictly
  /// ascending values.
  const ConstraintScope({
    super.key,
    this.breakpoints = WindowSizeBreakpoints.material3,
    required this.builder,
  });

  /// The thresholds used to classify the slot's width.
  final List<double> breakpoints;

  /// Builds the subtree. Its context reads the slot's class, not the window's.
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // The ambient width is read **lazily**, inside the ternary, so a
      // bounded slot never touches it and therefore never registers a width
      // dependency. Capturing it eagerly outside the LayoutBuilder makes
      // every ConstraintScope rebuild on every pixel of a window resize even
      // when its own slot is a fixed width: measured on a 280dp slot across
      // 20 window frames, 21 builds against 1. Consumers are unaffected
      // either way, so the cost was pure waste.
      final width = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : ResponsiveModel.widthOf(context);
      return ResponsiveModel(
        windowSize: WindowSizeBreakpoints.resolve(width, breakpoints),
        width: width,
        breakpoints: breakpoints,
        child: Builder(builder: builder),
      );
    },
  );
}
