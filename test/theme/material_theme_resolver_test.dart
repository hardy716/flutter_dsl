import 'package:cupertino_ui/cupertino_ui.dart' as modern_cupertino;
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// Pumps [builder] under a `package:material_ui` app whose `titleLarge` is
/// marked with a recognizable font size.
Widget _modernApp(WidgetBuilder builder) => modern.MaterialApp(
  theme: modern.ThemeData(
    textTheme: const modern.TextTheme(titleLarge: TextStyle(fontSize: 11)),
  ),
  home: Builder(builder: builder),
);

/// A distinct font size per slot, so a transposed mapping cannot hide behind a
/// non-null assertion.
final _slotSizes = <TextThemeSlot, double>{
  for (final slot in TextThemeSlot.values) slot: (101 + slot.index).toDouble(),
};

const _modernDistinctTextTheme = modern.TextTheme(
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

Widget _themedApp(double titleSize) => modern.MaterialApp(
  theme: modern.ThemeData(
    textTheme: modern.TextTheme(titleLarge: TextStyle(fontSize: titleSize)),
  ),
  home: Builder(
    builder: (context) => Text(
      '${resolveTextThemeStyle(context, TextThemeSlot.titleLarge)?.fontSize}',
      textDirection: TextDirection.ltr,
    ),
  ),
);

void main() {
  testWidgets('resolves through material_ui when it supplies the theme', (
    tester,
  ) async {
    TextStyle? style;

    await tester.pumpWidget(
      _modernApp((context) {
        style = resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
        return const SizedBox();
      }),
    );

    expect(style?.fontSize, 11);
  });

  testWidgets('falls back to default typography without a Theme ancestor', (
    tester,
  ) async {
    TextStyle? style;

    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) {
          style = resolveTextThemeStyle(context, TextThemeSlot.bodyLarge);
          return const SizedBox();
        },
      ),
    );

    // `material_ui`'s `Theme.of` yields `ThemeData.fallback()` rather than
    // null with no Theme ancestor, which is what keeps this non-null.
    expect(style, isNotNull);
  });

  testWidgets('each slot resolves to its own material_ui style', (
    tester,
  ) async {
    final resolved = <TextThemeSlot, double?>{};

    await tester.pumpWidget(
      modern.MaterialApp(
        theme: modern.ThemeData(textTheme: _modernDistinctTextTheme),
        home: Builder(
          builder: (context) {
            for (final slot in TextThemeSlot.values) {
              resolved[slot] = resolveTextThemeStyle(context, slot)?.fontSize;
            }
            return const SizedBox();
          },
        ),
      ),
    );

    expect(resolved, _slotSizes);
  });

  testWidgets('a cupertino_ui CupertinoApp resolves through material_ui', (
    tester,
  ) async {
    TextStyle? resolvedStyle;
    TextStyle? modernStyle;

    await tester.pumpWidget(
      modern_cupertino.CupertinoApp(
        theme: const modern_cupertino.CupertinoThemeData(
          brightness: Brightness.dark,
        ),
        home: Builder(
          builder: (context) {
            resolvedStyle = resolveTextThemeStyle(
              context,
              TextThemeSlot.titleLarge,
            );
            modernStyle = modern.Theme.of(context).textTheme.titleLarge;
            return const SizedBox();
          },
        ),
      ),
    );

    // A bare cupertino_ui app carries no material_ui Theme, and needs no
    // branch of its own: `modern.Theme.of` derives a Material theme from the
    // ambient Cupertino theme itself.
    expect(resolvedStyle, modernStyle);
    // The assertion that earns this test: prove that derivation actually
    // happened, rather than quietly dropping to bare fallback typography —
    // which is the failure mode that cost a legacy CupertinoApp its text
    // colors during the 1.2.0 migration.
    expect(
      resolvedStyle?.color,
      isNot(modern.ThemeData.fallback().textTheme.titleLarge?.color),
    );
  });

  testWidgets('a theme data change rebuilds dependents', (tester) async {
    await tester.pumpWidget(_themedApp(10));
    expect(find.text('10.0'), findsOneWidget);

    await tester.pumpWidget(_themedApp(40));
    await tester.pumpAndSettle();
    expect(find.text('40.0'), findsOneWidget);
  });
}
