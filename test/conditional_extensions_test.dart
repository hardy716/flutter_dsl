// `.visible(cond)`, which had 0% line coverage. It is easy to confuse with
// `visibleFrom` / `visibleUpTo` — and a grep for "visible" in the test suite
// matched those, which is how this looked covered when it was not.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  Directionality(textDirection: TextDirection.ltr, child: child),
);

void main() {
  testWidgets('visible(true) returns the widget itself', (tester) async {
    const subject = Text('x');
    await _pump(tester, subject.visible(true));
    expect(find.text('x'), findsOneWidget);
    expect(find.byType(SizedBox), findsNothing);
  });

  testWidgets('visible(false) replaces it with a shrunk SizedBox', (
    tester,
  ) async {
    await _pump(tester, const Text('x').visible(false));
    expect(find.text('x'), findsNothing);
    // Asserted on the widget, not on its laid-out size: at the root of a test
    // tree, RenderView hands down tight 800x600 constraints and a
    // SizedBox.shrink() is forced to fill them. The size claim only means
    // anything where the parent leaves it a choice, which is the Row below.
    final box = tester.widget<SizedBox>(find.byType(SizedBox));
    expect((box.width, box.height), (0.0, 0.0));
  });

  testWidgets('it takes no space when hidden, inside a Row', (tester) async {
    await _pump(
      tester,
      const Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text('a'), Text('b')],
      ),
    );
    final visibleWidth = tester.getSize(find.byType(Row)).width;

    await _pump(
      tester,
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('a'),
          const Text('hidden').visible(false),
          const Text('b'),
        ],
      ),
    );
    expect(tester.getSize(find.byType(Row)).width, visibleWidth);
  });

  testWidgets('it composes with the styling chain either way', (tester) async {
    await _pump(tester, const Text('x').fontSize(24).visible(true));
    expect(tester.widget<Text>(find.text('x')).style?.fontSize, 24);

    await _pump(tester, const Text('x').fontSize(24).visible(false));
    expect(find.text('x'), findsNothing);
  });
}
