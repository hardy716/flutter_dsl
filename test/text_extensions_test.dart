import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// A `TextTheme` whose every slot carries a distinct, recognizable font size.
const _sizes = <String, double>{
  'headlineLarge': 101,
  'headlineMedium': 102,
  'headlineSmall': 103,
  'titleLarge': 104,
  'titleMedium': 105,
  'titleSmall': 106,
  'bodyLarge': 107,
  'bodyMedium': 108,
  'bodySmall': 109,
  'labelLarge': 110,
  'labelMedium': 111,
  'labelSmall': 112,
};

const _modernTextTheme = modern.TextTheme(
  headlineLarge: TextStyle(fontSize: 101),
  headlineMedium: TextStyle(fontSize: 102),
  headlineSmall: TextStyle(fontSize: 103),
  titleLarge: TextStyle(fontSize: 104),
  titleMedium: TextStyle(fontSize: 105),
  titleSmall: TextStyle(fontSize: 106),
  bodyLarge: TextStyle(fontSize: 107),
  bodyMedium: TextStyle(fontSize: 108),
  bodySmall: TextStyle(fontSize: 109),
  labelLarge: TextStyle(fontSize: 110),
  labelMedium: TextStyle(fontSize: 111),
  labelSmall: TextStyle(fontSize: 112),
);

// ignore: deprecated_member_use
const _legacyTextTheme = legacy.TextTheme(
  headlineLarge: TextStyle(fontSize: 101),
  headlineMedium: TextStyle(fontSize: 102),
  headlineSmall: TextStyle(fontSize: 103),
  titleLarge: TextStyle(fontSize: 104),
  titleMedium: TextStyle(fontSize: 105),
  titleSmall: TextStyle(fontSize: 106),
  bodyLarge: TextStyle(fontSize: 107),
  bodyMedium: TextStyle(fontSize: 108),
  bodySmall: TextStyle(fontSize: 109),
  labelLarge: TextStyle(fontSize: 110),
  labelMedium: TextStyle(fontSize: 111),
  labelSmall: TextStyle(fontSize: 112),
);

/// Every extension on `String`, keyed by the slot name it should read.
final _extensions = <String, Text Function(BuildContext)>{
  'headlineLarge': (c) => 'x'.headlineLarge(c),
  'headlineMedium': (c) => 'x'.headlineMedium(c),
  'headlineSmall': (c) => 'x'.headlineSmall(c),
  'titleLarge': (c) => 'x'.titleLarge(c),
  'titleMedium': (c) => 'x'.titleMedium(c),
  'titleSmall': (c) => 'x'.titleSmall(c),
  'bodyLarge': (c) => 'x'.bodyLarge(c),
  'bodyMedium': (c) => 'x'.bodyMedium(c),
  'bodySmall': (c) => 'x'.bodySmall(c),
  'labelLarge': (c) => 'x'.labelLarge(c),
  'labelMedium': (c) => 'x'.labelMedium(c),
  'labelSmall': (c) => 'x'.labelSmall(c),
};

void main() {
  testWidgets('every extension reads its slot from a material_ui theme', (
    tester,
  ) async {
    final seen = <String, double?>{};

    await tester.pumpWidget(
      modern.MaterialApp(
        theme: modern.ThemeData(textTheme: _modernTextTheme),
        home: Builder(
          builder: (context) {
            _extensions.forEach((name, build) {
              seen[name] = build(context).style?.fontSize;
            });
            return const SizedBox();
          },
        ),
      ),
    );

    expect(seen, _sizes);
  });

  testWidgets('every extension reads its slot from a legacy Material theme', (
    tester,
  ) async {
    final seen = <String, double?>{};

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        // ignore: deprecated_member_use
        theme: legacy.ThemeData(textTheme: _legacyTextTheme),
        home: Builder(
          builder: (context) {
            _extensions.forEach((name, build) {
              seen[name] = build(context).style?.fontSize;
            });
            return const SizedBox();
          },
        ),
      ),
    );

    expect(seen, _sizes);
  });

  testWidgets('carries the receiver string through as the Text data', (
    tester,
  ) async {
    Text? built;

    await tester.pumpWidget(
      modern.MaterialApp(
        home: Builder(
          builder: (context) {
            built = 'Heading'.titleLarge(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(built?.data, 'Heading');
  });

  testWidgets('composes with the chainable styling overrides', (tester) async {
    Text? built;

    await tester.pumpWidget(
      modern.MaterialApp(
        theme: modern.ThemeData(textTheme: _modernTextTheme),
        home: Builder(
          builder: (context) {
            built = 'Heading'.titleLarge(context).fontSize(28).italic();
            return const SizedBox();
          },
        ),
      ),
    );

    // The override wins over the theme's 104, and the merge keeps both deltas.
    expect(built?.style?.fontSize, 28);
    expect(built?.style?.fontStyle, FontStyle.italic);
  });
}
