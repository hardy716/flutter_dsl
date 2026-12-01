// What rebuilds inside a ConstraintScope, as a function of what the subtree
// reads. This is the contract ResponsiveScope already offered and that
// ConstraintScope did not: it built its child widget inside the LayoutBuilder
// callback, so every constraint change handed Element.updateChild a new
// instance and force-rebuilt the subtree regardless of any aspect dependency.
// Measured before the fix: 20 rebuilds across 20 within-class slot resizes,
// identical whether the builder read the class, the width, or nothing at all.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// Varies one slot's width while holding the subtree as one widget instance.
class _Slot extends StatefulWidget {
  const _Slot({super.key, required this.start, required this.child});

  final double start;
  final Widget child;

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  late double _width = widget.start;

  void setWidth(double value) => setState(() => _width = value);

  @override
  Widget build(BuildContext context) => MediaQuery(
    // A window far wider than any slot here, so nothing below follows it.
    data: const MediaQueryData(size: Size(1400, 900)),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: ResponsiveScope(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: _width, child: widget.child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a builder that reads nothing runs once', (tester) async {
    final key = GlobalKey<_SlotState>();
    var runs = 0;
    await tester.pumpWidget(
      _Slot(
        key: key,
        start: 320,
        child: ConstraintScope(
          builder: (_) {
            runs++;
            return const SizedBox();
          },
        ),
      ),
    );
    final base = runs;

    for (var i = 1; i <= 10; i++) {
      key.currentState!.setWidth(320 + i.toDouble());
      await tester.pump();
    }
    expect(
      runs - base,
      0,
      reason: 'it depends on nothing, so nothing wakes it',
    );

    // Not even a class change, since it never asked for the class.
    key.currentState!.setWidth(900);
    await tester.pump();
    expect(runs - base, 0);
  });

  testWidgets('a windowSize reader runs once per class change', (tester) async {
    final key = GlobalKey<_SlotState>();
    final seen = <String>[];
    await tester.pumpWidget(
      _Slot(
        key: key,
        start: 580,
        child: ConstraintScope(
          builder: (context) {
            seen.add(context.windowSize.name);
            return const SizedBox();
          },
        ),
      ),
    );

    // 580 -> 590 stays compact; 620 and 640 are both medium.
    for (final w in <double>[590, 620, 640]) {
      key.currentState!.setWidth(w);
      await tester.pump();
    }

    expect(seen, <String>[
      'compact',
      'medium',
    ], reason: 'one run for the initial class and one for the crossing');
  });

  testWidgets('a windowWidth reader runs on every change', (tester) async {
    final key = GlobalKey<_SlotState>();
    final seen = <int>[];
    await tester.pumpWidget(
      _Slot(
        key: key,
        start: 320,
        child: ConstraintScope(
          builder: (context) {
            seen.add(context.windowWidth.toInt());
            return const SizedBox();
          },
        ),
      ),
    );

    for (final w in <double>[330, 340, 350]) {
      key.currentState!.setWidth(w);
      await tester.pump();
    }

    expect(seen, <int>[320, 330, 340, 350]);
  });

  testWidgets('a new builder from the parent still takes effect', (
    tester,
  ) async {
    // The flip side of holding the child instance stable: when the parent
    // rebuilds with a different closure, ConstraintScope.build runs again and
    // must hand down the new one.
    late StateSetter setOuter;
    var label = 'first';
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          setOuter = setState;
          return MediaQuery(
            data: const MediaQueryData(size: Size(1400, 900)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ResponsiveScope(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 320,
                    child: ConstraintScope(builder: (_) => Text(label)),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    expect(find.text('first'), findsOneWidget);

    setOuter(() => label = 'second');
    await tester.pump();
    expect(find.text('second'), findsOneWidget);
  });
}
