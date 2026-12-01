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
/// ### What a resize costs
///
/// This widget reads the window size class and nothing else — never a width
/// — so a resize that stays inside one class does not rebuild it at all, and
/// the frame that changes the class rebuilds it exactly once. All four
/// numbers are measured in `test/responsive/two_pane_test.dart`: **0** builds
/// across 20 one-pixel resizes inside one class and **1** across ten frames
/// that cross a boundary once, each counted twice over — against the
/// window's width, and against a slot's inside a [ConstraintScope].
///
/// None of the four is a pane's build count, which answers a different
/// question. They are taken on the [Row] or [Column] instance this widget
/// constructs, which is fresh on every run of `build`. A pane count is wrong
/// in both directions: within one class a pane held at the same widget
/// instance reads 0 however often the widget above it reran — the blind spot
/// that let an over-broad width dependency through `ResponsiveGrid`'s first
/// rebuild test — and across a crossing it reads 2, because switching the
/// axis moves both panes to a new parent and remounts them there. Build runs
/// are what this widget's own cost is counted in.
///
/// Inside a [ConstraintScope] the class it reads is the slot's rather than
/// the window's, so a pane layout in a narrow panel stacks without being
/// told to.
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
