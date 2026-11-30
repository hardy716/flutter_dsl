import 'package:flutter/widgets.dart';

/// One call site for several decorations at once.
///
/// Each individual styling extension (`.paddingAll`, `.backgroundColor`,
/// `.rounded`, …) adds one wrapper widget, and chaining three or four trades
/// deep nesting for a long chain. [box] replaces the chain with a single
/// call, and is the only one of these extensions that can express a border, a
/// gradient or a shadow.
///
/// ```dart
/// // three calls:
/// Text('hi').paddingAll(12).backgroundColor(c).rounded(8);
///
/// // one call, same result:
/// Text('hi').box(padding: const EdgeInsets.all(12), color: c, radius: 8);
/// ```
///
/// **It is not shallower, despite what this doc used to say.** Measured
/// against a bare `Text`: the chain adds 3 widgets and 3 render objects; this
/// adds 4 of each. [Container] is itself a widget that builds a
/// [DecoratedBox], a [Padding] and, when a radius is set, a clip — so the
/// `Container` element is paid on top of the nodes it inflates to. Use [box]
/// because one call site holding one decoration reads better and changes more
/// safely; reach for a [DecoratedBox] directly if tree depth is what you are
/// optimising, since it covers all five decorations in 2 nodes.
extension WidgetDecorationExtensions on Widget {
  /// Wraps the widget in a single [Container] that applies any combination of
  /// [padding], [color] (or [gradient]), [border], corner radius
  /// ([radius] sugar for [BorderRadius.circular], or full [borderRadius]),
  /// and [boxShadow].
  ///
  /// When a corner radius is supplied the child is clipped using
  /// [clipBehavior]; otherwise no clip is applied. [gradient] takes precedence
  /// over [color] when both are given.
  Widget box({
    EdgeInsetsGeometry? padding,
    Color? color,
    Gradient? gradient,
    BoxBorder? border,
    double? radius,
    BorderRadiusGeometry? borderRadius,
    List<BoxShadow>? boxShadow,
    Clip clipBehavior = Clip.antiAlias,
  }) {
    final resolvedRadius =
        borderRadius ?? (radius != null ? BorderRadius.circular(radius) : null);
    final hasDecoration =
        color != null ||
        gradient != null ||
        border != null ||
        resolvedRadius != null ||
        boxShadow != null;
    return Container(
      padding: padding,
      clipBehavior: resolvedRadius != null ? clipBehavior : Clip.none,
      decoration: hasDecoration
          ? BoxDecoration(
              color: color,
              gradient: gradient,
              border: border,
              borderRadius: resolvedRadius,
              boxShadow: boxShadow,
            )
          : null,
      child: this,
    );
  }
}
