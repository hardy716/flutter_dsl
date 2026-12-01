// The padding / layout / tap wrappers carried forward from 0.1.x.
//
// These had 28% line coverage until this file existed — ten public members
// with no test at all, in a package at 85% overall. They are not new in 2.0,
// but they ship in it.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  Directionality(textDirection: TextDirection.ltr, child: child),
);

void main() {
  group('padding', () {
    testWidgets('paddingAll applies the value on every side', (tester) async {
      await _pump(tester, const Text('x').paddingAll(12));
      expect(
        tester.widget<Padding>(find.byType(Padding)).padding,
        const EdgeInsets.all(12),
      );
    });

    testWidgets('paddingSymmetric splits horizontal and vertical', (
      tester,
    ) async {
      await _pump(
        tester,
        const Text('x').paddingSymmetric(horizontal: 8, vertical: 4),
      );
      expect(
        tester.widget<Padding>(find.byType(Padding)).padding,
        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      );
    });

    testWidgets('paddingSymmetric defaults both to zero', (tester) async {
      await _pump(tester, const Text('x').paddingSymmetric());
      expect(
        tester.widget<Padding>(find.byType(Padding)).padding,
        EdgeInsets.zero,
      );
    });

    testWidgets('paddingOnly sets only the sides given', (tester) async {
      await _pump(
        tester,
        const Text('x').paddingOnly(left: 1, top: 2, right: 3, bottom: 4),
      );
      expect(
        tester.widget<Padding>(find.byType(Padding)).padding,
        const EdgeInsets.only(left: 1, top: 2, right: 3, bottom: 4),
      );
    });

    testWidgets('paddingOnly leaves unnamed sides at zero', (tester) async {
      await _pump(tester, const Text('x').paddingOnly(top: 8));
      expect(
        tester.widget<Padding>(find.byType(Padding)).padding,
        const EdgeInsets.only(top: 8),
      );
    });
  });

  group('layout', () {
    testWidgets('center wraps in Center', (tester) async {
      await _pump(tester, const Text('x').center());
      expect(find.byType(Center), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Center), matching: find.text('x')),
        findsOneWidget,
      );
    });

    testWidgets('align passes the alignment through', (tester) async {
      await _pump(tester, const Text('x').align(Alignment.bottomRight));
      expect(
        tester.widget<Align>(find.byType(Align)).alignment,
        Alignment.bottomRight,
      );
    });

    testWidgets('expanded wraps in Expanded with flex 1', (tester) async {
      await _pump(tester, Row(children: [const Text('x').expanded()]));
      expect(tester.widget<Expanded>(find.byType(Expanded)).flex, 1);
    });

    testWidgets('flex passes flex and fit through', (tester) async {
      await _pump(
        tester,
        Row(children: [const Text('x').flex(3, fit: FlexFit.tight)]),
      );
      final f = tester.widget<Flexible>(find.byType(Flexible));
      expect(f.flex, 3);
      expect(f.fit, FlexFit.tight);
    });

    testWidgets('flex defaults to loose', (tester) async {
      await _pump(tester, Row(children: [const Text('x').flex(2)]));
      expect(tester.widget<Flexible>(find.byType(Flexible)).fit, FlexFit.loose);
    });
  });

  group('decoration shorthands', () {
    testWidgets('rounded clips with a circular radius', (tester) async {
      await _pump(tester, const Text('x').rounded(10));
      expect(
        tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
        BorderRadius.circular(10),
      );
    });

    testWidgets('backgroundColor uses a ColoredBox', (tester) async {
      await _pump(
        tester,
        const Text('x').backgroundColor(const Color(0xFF123456)),
      );
      expect(
        tester.widget<ColoredBox>(find.byType(ColoredBox)).color,
        const Color(0xFF123456),
      );
    });
  });

  group('onTap', () {
    testWidgets('fires the callback on tap', (tester) async {
      var taps = 0;
      await _pump(tester, const Text('x').onTap(() => taps++));
      await tester.tap(find.text('x'));
      expect(taps, 1);
    });

    testWidgets('passes behavior through', (tester) async {
      await _pump(
        tester,
        const Text('x').onTap(() {}, behavior: HitTestBehavior.translucent),
      );
      expect(
        tester.widget<GestureDetector>(find.byType(GestureDetector)).behavior,
        HitTestBehavior.translucent,
      );
    });
  });

  group('chaining', () {
    testWidgets('wrappers nest outermost-last', (tester) async {
      // Reading a chain left to right is reading the tree inside out, which
      // is the trade-off the README warns about; pin the order so a
      // refactor cannot silently invert it.
      await _pump(tester, const Text('x').paddingAll(4).center());
      final centerToPadding = find.descendant(
        of: find.byType(Center),
        matching: find.byType(Padding),
      );
      expect(centerToPadding, findsOneWidget);
    });
  });
}
