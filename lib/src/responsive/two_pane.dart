import 'package:flutter/widgets.dart';

import 'responsive_context.dart';
import 'window_size.dart';

/// Two panes side by side from [from] upwards, stacked below it.
///
/// ```dart
/// TwoPane(
///   start: const ConversationList(),
///   end: const MessageThread(),
///   startFlex: 2,
///   endFlex: 3,
///   gap: 16,
/// )
/// ```
///
/// Neither pane is ever hidden. Dropping one below the breakpoint would need
/// navigation state to get it back, which belongs to the app rather than to a
/// layout widget; if you want replacement rather than stacking, that is
/// `Responsive.widget`.
///
/// Depends on the window size class only, so it rebuilds once per crossing —
/// and inside a [ConstraintScope] that class is the slot's, so a pane layout
/// in a narrow panel stacks without being told to.
class TwoPane extends StatelessWidget {
  /// Creates a two-pane layout.
  const TwoPane({
    super.key,
    required this._start,
    required this._end,
    this._from = WindowSize.expanded,
    this._startFlex = 1,
    this._endFlex = 1,
    this._gap = 0,
  }) : assert(_startFlex >= 1, 'startFlex must be at least 1.'),
       assert(_endFlex >= 1, 'endFlex must be at least 1.'),
       assert(
         _gap >= 0 && _gap < double.infinity,
         'gap must be finite and non-negative.',
       );

  // Private, not merely undocumented: see ResponsiveGrid's identical note.
  // The public surface is the constructor's named parameters; these fields
  // are how `build` reaches them, not a second contract for callers to read.

  /// The leading pane: left in a row, top when stacked.
  final Widget _start;

  /// The trailing pane: right in a row, bottom when stacked.
  final Widget _end;

  /// The narrowest class that still gets a row. Material 3 puts a two-pane
  /// layout at `expanded` and wider, which is the default here.
  final WindowSize _from;

  /// The leading pane's share of the row.
  final int _startFlex;

  /// The trailing pane's share of the row.
  final int _endFlex;

  /// Space between the panes, horizontal in a row and vertical when stacked.
  final double _gap;

  @override
  Widget build(BuildContext context) => context.windowSize.atLeast(_from)
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(flex: _startFlex, child: _start),
            if (_gap > 0) SizedBox(width: _gap),
            Expanded(flex: _endFlex, child: _end),
          ],
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _start,
            if (_gap > 0) SizedBox(height: _gap),
            _end,
          ],
        );
}
