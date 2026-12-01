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
/// `Responsive.widget` can build the same two arrangements by hand, but this
/// earns its place over that on three points. Both panes appear in both
/// arrangements, so the hand-rolled form repeats the same `Row` /
/// `Expanded` / gap plumbing in one branch and `Column` / gap plumbing in
/// the other, at every call site — the whole reason this exists is to write
/// that once. [from] is a value, a [WindowSize], and `Responsive.widget`'s
/// named-parameter classes cannot express "a row from this class upward"
/// without a hand-written `switch`. And neither pane is ever dropped:
/// stacking changes the axis and not the order, so there is no call site at
/// which a caller can make one disappear by accident.
///
/// That last point is also this widget's one real restriction: if what you
/// want is one pane *replacing* the other rather than stacking below it,
/// this is the wrong tool — that is what `Responsive.widget` is for.
/// Dropping a pane needs navigation state to get it back, which belongs to
/// the app, not to a layout widget.
///
/// The other honest limit: `crossAxisAlignment` is fixed in both branches —
/// `start` in the row, `stretch` when stacked — and is not a parameter. A
/// caller who needs `center`, or anything else, has to drop to
/// `Responsive.widget` and build the row or column directly.
///
/// Needs a bounded width above [from]: the row's cells are [Expanded], which
/// has nothing to divide inside a horizontal scroll view.
///
/// Depends on the window size class only, so it rebuilds once per crossing —
/// and inside a [ConstraintScope] that class is the slot's, so a pane layout
/// in a narrow panel stacks without being told to.
class TwoPane extends StatelessWidget {
  /// Creates a two-pane layout.
  ///
  /// [start] is the leading pane: first in the row, on top when stacked.
  /// [end] is the trailing pane: second in the row, on the bottom when
  /// stacked.
  ///
  /// [from] is the narrowest class that still gets a row; every class
  /// narrower than it stacks instead. Material 3 puts a two-pane layout at
  /// `expanded` and wider, which is the default here.
  ///
  /// [startFlex] and [endFlex] are each pane's share of the row. Ignored
  /// once stacked, where both panes take the full width regardless.
  ///
  /// [gap] is the space between the panes: horizontal in a row, vertical
  /// when stacked.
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
  // The public surface is the constructor's named parameters, documented
  // there — dartdoc does not publish docs attached to a private field, so
  // repeating that prose here would be dead text nobody reading the
  // generated API docs ever sees.

  final Widget _start;
  final Widget _end;
  final WindowSize _from;
  final int _startFlex;
  final int _endFlex;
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
          // min, not the default max: otherwise, inside a parent that hands
          // this widget more vertical room than its two panes need but
          // still bounds it — a fixed-height Card, say — the Column would
          // stretch to fill that height instead of sizing to its content.
          // Matches `_GridRows`' outer `Column` in responsive_grid.dart,
          // which carries the identical fix for the identical reason.
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _start,
            if (_gap > 0) SizedBox(height: _gap),
            _end,
          ],
        );
}
