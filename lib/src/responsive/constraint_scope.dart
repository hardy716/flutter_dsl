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
/// What rebuilds inside the slot is decided by what the subtree reads, not by
/// how often the slot is laid out: a builder that reads `context.windowSize`
/// runs again only when the slot's *class* changes, even if its width changes
/// every frame. Reading `context.windowWidth` opts into per-pixel rebuilds, as
/// it does under `ResponsiveScope`.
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
  Widget build(BuildContext context) {
    // Built **here**, outside the LayoutBuilder callback, so that every run of
    // that callback hands the same widget instance back as the model's child.
    //
    // Constructing it inside the callback instead — which is what this did
    // first — gives `Element.updateChild` a new widget every time the slot's
    // constraints change, so it force-rebuilds the subtree and the aspect
    // split never gets a say. Measured on a slot resized 20 times inside one
    // class: 20 subtree rebuilds against 0 now. It bypassed the dependency
    // system entirely, so a builder reading nothing rebuilt just as often as
    // one reading the raw width.
    //
    // With the instance held stable, what rebuilds is decided by what the
    // builder actually reads: nothing at all means it is invoked once, reading
    // `windowSize` means once per class change, reading `windowWidth` means
    // once per pixel. That is the same contract `ResponsiveScope` offers.
    final child = Builder(builder: builder);
    return LayoutBuilder(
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
          child: child,
        );
      },
    );
  }
}
