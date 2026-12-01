// The `Spacing` widget and its four factories, which had 14% line coverage —
// every factory was untested.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Size> _size(WidgetTester tester, Widget spacing) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Row(children: [const Text('x'), spacing]),
    ),
  );
  return tester.getSize(find.byType(Spacing));
}

void main() {
  testWidgets('the default constructor sizes to w x h', (tester) async {
    expect(await _size(tester, const Spacing(w: 12, h: 4)), const Size(12, 4));
  });

  testWidgets('w and h default to zero', (tester) async {
    expect(await _size(tester, const Spacing()), Size.zero);
  });

  testWidgets('square is equal on both axes', (tester) async {
    expect(await _size(tester, Spacing.square(24)), const Size(24, 24));
  });

  testWidgets('horizontal has width only', (tester) async {
    expect(await _size(tester, Spacing.horizontal(16)), const Size(16, 0));
  });

  testWidgets('vertical has height only', (tester) async {
    expect(await _size(tester, Spacing.vertical(16)), const Size(0, 16));
  });

  testWidgets('none is zero on both axes', (tester) async {
    expect(await _size(tester, Spacing.none()), Size.zero);
  });

  testWidgets('it separates siblings by exactly its width', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [Text('a'), Spacing(w: 20), Text('b')]),
      ),
    );
    final a = tester.getTopLeft(find.text('a'));
    final b = tester.getTopLeft(find.text('b'));
    expect(b.dx - (a.dx + tester.getSize(find.text('a')).width), 20);
  });
}
