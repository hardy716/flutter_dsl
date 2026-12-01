import 'package:flutter/widgets.dart';

import 'responsive_context.dart';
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
///         _ => const _DualPane(),
///       };
/// }
/// ```
///
/// For a widget that keeps state, the override moves to the state object:
/// see [ResponsiveStatefulWidget] and [ResponsiveState].
abstract class ResponsiveStatelessWidget extends StatelessWidget {
  /// Creates a responsive widget.
  const ResponsiveStatelessWidget({super.key});

  /// Builds with the resolved [size].
  Widget buildResponsive(BuildContext context, WindowSize size);

  @override
  Widget build(BuildContext context) =>
      buildResponsive(context, context.windowSize);
}

/// A [StatefulWidget] whose [ResponsiveState] is handed the ambient
/// [WindowSize]. See [ResponsiveStatelessWidget] for the breakpoint rule.
///
/// This half of the pair carries no build method of any kind: there is
/// nothing to override here, and the widget looks like any other
/// [StatefulWidget]. [ResponsiveState.buildResponsive] lives there instead,
/// because that is where a [StatefulWidget]'s `build` lives — see
/// [ResponsiveState] for the whole shape.
abstract class ResponsiveStatefulWidget extends StatefulWidget {
  /// Creates a responsive stateful widget.
  const ResponsiveStatefulWidget({super.key});
}

/// The [State] for a [ResponsiveStatefulWidget], handed the ambient
/// [WindowSize].
///
/// Extend this instead of [State], and override [buildResponsive] instead of
/// `build`. Both halves are needed: a [ResponsiveStatefulWidget] whose state
/// extends plain [State] gets no [WindowSize], and a [ResponsiveState] can
/// only be the state of a [ResponsiveStatefulWidget] — the type parameter is
/// bound to it.
///
/// ```dart
/// class SalesChart extends ResponsiveStatefulWidget {
///   const SalesChart({super.key});
///
///   @override
///   State<SalesChart> createState() => _SalesChartState();
/// }
///
/// class _SalesChartState extends ResponsiveState<SalesChart> {
///   Range _range = Range.month;
///
///   @override
///   Widget buildResponsive(BuildContext context, WindowSize size) =>
///       size.atLeast(WindowSize.expanded)
///           ? _WithLegend(range: _range, onChange: _select)
///           : _Bare(range: _range, onChange: _select);
///
///   void _select(Range range) => setState(() => _range = range);
/// }
/// ```
abstract class ResponsiveState<T extends ResponsiveStatefulWidget>
    extends State<T> {
  /// Builds with the resolved [size].
  Widget buildResponsive(BuildContext context, WindowSize size);

  @override
  Widget build(BuildContext context) =>
      buildResponsive(context, context.windowSize);
}
