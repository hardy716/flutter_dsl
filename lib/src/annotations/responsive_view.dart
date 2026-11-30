import 'package:meta/meta.dart';
import 'package:meta/meta_meta.dart';

/// Marks a widget as having a window-size-dependent layout.
///
/// A documentation marker, for readers, IDE search and inventory tooling. It
/// has no runtime effect — by design the package uses no `build_runner` and no
/// `dart:mirrors`. Pair it with `extends ResponsiveStatelessWidget` for the
/// runtime behaviour, and configure breakpoints once on the app-level
/// `ResponsiveScope`.
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => ResponsiveScope(child: child!),
///   home: const Dashboard(),
/// );
///
/// @ResponsiveView()
/// class Dashboard extends ResponsiveStatelessWidget {
///   const Dashboard({super.key});
///
///   @override
///   Widget buildResponsive(BuildContext context, WindowSize size) { ... }
/// }
/// ```
@immutable
@Target({TargetKind.classType})
class ResponsiveView {
  /// Creates the marker.
  const ResponsiveView();
}
