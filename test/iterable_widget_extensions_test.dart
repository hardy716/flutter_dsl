// `Iterable<Widget>.row` / `.column`. These had 0% line coverage until this
// file existed — every parameter was untested, including the `spacing` that
// is the reason to use them over a plain Row or Column.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  Directionality(textDirection: TextDirection.ltr, child: child),
);

const _three = <Widget>[Text('a'), Text('b'), Text('c')];

void main() {
  group('row', () {
    testWidgets('builds a Row with the children in order', (tester) async {
      await _pump(tester, _three.row());
      final row = tester.widget<Row>(find.byType(Row));
      expect(row.children, hasLength(3));
      expect((row.children.first as Text).data, 'a');
      expect((row.children.last as Text).data, 'c');
    });

    testWidgets('passes spacing through', (tester) async {
      await _pump(tester, _three.row(spacing: 12));
      expect(tester.widget<Row>(find.byType(Row)).spacing, 12);
    });

    testWidgets('spacing actually separates the children', (tester) async {
      // The parameter existing is not the claim; the gap is.
      await _pump(tester, _three.row(spacing: 20));
      final a = tester.getTopLeft(find.text('a'));
      final b = tester.getTopLeft(find.text('b'));
      final aWidth = tester.getSize(find.text('a')).width;
      expect(b.dx - (a.dx + aWidth), 20);
    });

    testWidgets('defaults match the documented ones', (tester) async {
      await _pump(tester, _three.row());
      final row = tester.widget<Row>(find.byType(Row));
      expect(row.mainAxisAlignment, MainAxisAlignment.start);
      expect(row.crossAxisAlignment, CrossAxisAlignment.center);
      expect(row.mainAxisSize, MainAxisSize.max);
      expect(row.spacing, 0.0);
    });

    testWidgets('passes every alignment through', (tester) async {
      await _pump(
        tester,
        _three.row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
        ),
      );
      final row = tester.widget<Row>(find.byType(Row));
      expect(row.mainAxisAlignment, MainAxisAlignment.spaceBetween);
      expect(row.crossAxisAlignment, CrossAxisAlignment.end);
      expect(row.mainAxisSize, MainAxisSize.min);
    });

    testWidgets('an empty iterable is a Row with no children', (tester) async {
      await _pump(tester, const <Widget>[].row());
      expect(tester.widget<Row>(find.byType(Row)).children, isEmpty);
    });
  });

  group('column', () {
    testWidgets('builds a Column with the children in order', (tester) async {
      await _pump(tester, _three.column());
      final col = tester.widget<Column>(find.byType(Column));
      expect(col.children, hasLength(3));
      expect((col.children.first as Text).data, 'a');
    });

    testWidgets('spacing actually separates the children', (tester) async {
      await _pump(tester, _three.column(spacing: 16));
      final a = tester.getTopLeft(find.text('a'));
      final b = tester.getTopLeft(find.text('b'));
      final aHeight = tester.getSize(find.text('a')).height;
      expect(b.dy - (a.dy + aHeight), 16);
    });

    testWidgets('passes every alignment through', (tester) async {
      await _pump(
        tester,
        _three.column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
        ),
      );
      final col = tester.widget<Column>(find.byType(Column));
      expect(col.mainAxisAlignment, MainAxisAlignment.end);
      expect(col.crossAxisAlignment, CrossAxisAlignment.start);
      expect(col.mainAxisSize, MainAxisSize.min);
      expect(col.spacing, 4);
    });

    testWidgets('works on a lazy iterable, not just a list', (tester) async {
      await _pump(
        tester,
        Iterable<Widget>.generate(3, (i) => Text('$i')).column(),
      );
      expect(tester.widget<Column>(find.byType(Column)).children, hasLength(3));
    });
  });
}
