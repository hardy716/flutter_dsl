import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// Pumps [builder] under a `package:material_ui` app whose `titleLarge` is
/// marked with a recognizable font size.
Widget _modernApp(WidgetBuilder builder) => modern.MaterialApp(
  theme: modern.ThemeData(
    textTheme: const modern.TextTheme(titleLarge: TextStyle(fontSize: 111)),
  ),
  home: Builder(builder: builder),
);

/// Same, under the deprecated in-framework Material app.
Widget _legacyApp(WidgetBuilder builder) =>
    // ignore: deprecated_member_use
    legacy.MaterialApp(
      // ignore: deprecated_member_use
      theme: legacy.ThemeData(
        // ignore: deprecated_member_use
        textTheme: const legacy.TextTheme(titleLarge: TextStyle(fontSize: 222)),
      ),
      home: Builder(builder: builder),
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
    MaterialThemeSource? source;
    TextStyle? style;

    await tester.pumpWidget(
      _modernApp((context) {
        source = detectMaterialThemeSource(context);
        style = resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
        return const SizedBox();
      }),
    );

    expect(source, MaterialThemeSource.materialUi);
    expect(style?.fontSize, 111);
  });

  testWidgets(
    'resolves through the legacy library when it supplies the theme',
    (tester) async {
      MaterialThemeSource? source;
      TextStyle? style;

      await tester.pumpWidget(
        _legacyApp((context) {
          source = detectMaterialThemeSource(context);
          style = resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
          return const SizedBox();
        }),
      );

      expect(source, MaterialThemeSource.legacyFramework);
      expect(style?.fontSize, 222);
    },
  );

  testWidgets('falls back to default typography without a Theme ancestor', (
    tester,
  ) async {
    MaterialThemeSource? source;
    TextStyle? style;

    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) {
          source = detectMaterialThemeSource(context);
          style = resolveTextThemeStyle(context, TextThemeSlot.bodyLarge);
          return const SizedBox();
        },
      ),
    );

    expect(source, MaterialThemeSource.none);
    // Matches the pre-migration behavior, where Theme.of returned
    // ThemeData.fallback() rather than null.
    expect(style, isNotNull);
  });

  testWidgets('every slot resolves to a style', (tester) async {
    final resolved = <TextThemeSlot, TextStyle?>{};

    await tester.pumpWidget(
      _modernApp((context) {
        for (final slot in TextThemeSlot.values) {
          resolved[slot] = resolveTextThemeStyle(context, slot);
        }
        return const SizedBox();
      }),
    );

    expect(resolved.keys, hasLength(TextThemeSlot.values.length));
    expect(resolved.values.whereType<TextStyle>(), hasLength(12));
  });

  testWidgets('a theme data change rebuilds dependents', (tester) async {
    await tester.pumpWidget(_themedApp(10));
    expect(find.text('10.0'), findsOneWidget);

    await tester.pumpWidget(_themedApp(40));
    await tester.pumpAndSettle();
    expect(find.text('40.0'), findsOneWidget);
  });
}
