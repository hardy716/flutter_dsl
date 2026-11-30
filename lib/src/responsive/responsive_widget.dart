import 'package:flutter/widgets.dart';

import 'responsive_model.dart';
import 'window_size.dart';

/// A [StatelessWidget] handed the ambient [WindowSize].
///
/// Breakpoints are configured once on the enclosing `ResponsiveScope` — there
/// is deliberately no per-widget override, because two sources of truth for
/// the same thresholds is how layouts start disagreeing with each other.
///
/// ```dart
/// class HomeScreen extends ResponsiveStatelessWidget {
///   const HomeScreen({super.key});
///
///   @override
///   Widget buildResponsive(BuildContext context, WindowSize size) =>
///       switch (size) {
///         WindowSize.compact || WindowSize.medium => const _OnePane(),
///         _ => const _TwoPane(),
///       };
/// }
/// ```
abstract class ResponsiveStatelessWidget extends StatelessWidget {
  /// Creates a responsive widget.
  const ResponsiveStatelessWidget({super.key});

  /// Builds with the resolved [size].
  Widget buildResponsive(BuildContext context, WindowSize size);

  @override
  Widget build(BuildContext context) =>
      buildResponsive(context, ResponsiveModel.windowSizeOf(context));
}

/// A [StatefulWidget] whose [ResponsiveState] is handed the ambient
/// [WindowSize]. See [ResponsiveStatelessWidget] for the breakpoint rule.
abstract class ResponsiveStatefulWidget extends StatefulWidget {
  /// Creates a responsive stateful widget.
  const ResponsiveStatefulWidget({super.key});
}

/// The [State] for a [ResponsiveStatefulWidget].
abstract class ResponsiveState<T extends ResponsiveStatefulWidget>
    extends State<T> {
  /// Builds with the resolved [size].
  Widget buildResponsive(BuildContext context, WindowSize size);

  @override
  Widget build(BuildContext context) =>
      buildResponsive(context, ResponsiveModel.windowSizeOf(context));
}
