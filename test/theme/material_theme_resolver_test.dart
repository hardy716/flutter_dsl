import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as legacy_cupertino;
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as modern_cupertino;
import 'package:material_ui/material_ui.dart' as modern;

/// Pumps [builder] under a `package:material_ui` app whose `titleLarge` is
/// marked with a recognizable font size.
Widget _modernApp(WidgetBuilder builder) => modern.MaterialApp(
  theme: modern.ThemeData(
    textTheme: const modern.TextTheme(titleLarge: TextStyle(fontSize: 11)),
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

// ignore: deprecated_member_use
const _legacyDistinctTextTheme = legacy.TextTheme(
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

/// Same as [_themedApp], but under the legacy in-framework Material app —
/// pins that rebuilds flow through `Theme.of` on this branch too, not just
/// the material_ui one.
Widget _legacyThemedApp(double titleSize) =>
    // ignore: deprecated_member_use
    legacy.MaterialApp(
      // ignore: deprecated_member_use
      theme: legacy.ThemeData(
        // ignore: deprecated_member_use
        textTheme: legacy.TextTheme(titleLarge: TextStyle(fontSize: titleSize)),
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
    expect(style?.fontSize, 11);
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

  testWidgets('each slot resolves to its own legacy Material style', (
    tester,
  ) async {
    final resolved = <TextThemeSlot, double?>{};

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        // ignore: deprecated_member_use
        theme: legacy.ThemeData(textTheme: _legacyDistinctTextTheme),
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

  testWidgets('a nested legacy theme wins over an outer material_ui app', (
    tester,
  ) async {
    MaterialThemeSource? source;
    double? titleLargeSize;

    await tester.pumpWidget(
      modern.MaterialApp(
        theme: modern.ThemeData(textTheme: _modernDistinctTextTheme),
        home:
            // ignore: deprecated_member_use
            legacy.Theme(
              // ignore: deprecated_member_use
              data: legacy.ThemeData(
                // ignore: deprecated_member_use
                textTheme: const legacy.TextTheme(
                  titleLarge: TextStyle(fontSize: 999),
                ),
              ),
              child: Builder(
                builder: (context) {
                  source = detectMaterialThemeSource(context);
                  titleLargeSize = resolveTextThemeStyle(
                    context,
                    TextThemeSlot.titleLarge,
                  )?.fontSize;
                  return const SizedBox();
                },
              ),
            ),
      ),
    );

    expect(source, MaterialThemeSource.legacyFramework);
    expect(titleLargeSize, 999);
  });

  testWidgets('a nested material_ui theme wins over an outer legacy app', (
    tester,
  ) async {
    MaterialThemeSource? source;
    double? titleLargeSize;

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        // ignore: deprecated_member_use
        theme: legacy.ThemeData(textTheme: _legacyDistinctTextTheme),
        home: modern.Theme(
          data: modern.ThemeData(
            textTheme: const modern.TextTheme(
              titleLarge: TextStyle(fontSize: 888),
            ),
          ),
          child: Builder(
            builder: (context) {
              source = detectMaterialThemeSource(context);
              titleLargeSize = resolveTextThemeStyle(
                context,
                TextThemeSlot.titleLarge,
              )?.fontSize;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(source, MaterialThemeSource.materialUi);
    expect(titleLargeSize, 888);
  });

  testWidgets('a legacy CupertinoApp keeps its Cupertino-derived text color', (
    tester,
  ) async {
    MaterialThemeSource? source;
    Color? resolvedColor;
    Color? legacyColor;

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy_cupertino.CupertinoApp(
        // ignore: deprecated_member_use
        theme: const legacy_cupertino.CupertinoThemeData(
          brightness: Brightness.dark,
        ),
        home: Builder(
          builder: (context) {
            source = detectMaterialThemeSource(context);
            resolvedColor = resolveTextThemeStyle(
              context,
              TextThemeSlot.titleLarge,
            )?.color;
            // ignore: deprecated_member_use
            legacyColor = legacy.Theme.of(context).textTheme.titleLarge?.color;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(source, MaterialThemeSource.legacyFramework);
    expect(resolvedColor, legacyColor);
    expect(
      resolvedColor,
      isNot(modern.ThemeData.fallback().textTheme.titleLarge?.color),
    );
  });

  testWidgets(
    'an outer material_ui theme outranks a nested legacy CupertinoTheme',
    (tester) async {
      MaterialThemeSource? source;
      double? titleLargeSize;

      await tester.pumpWidget(
        modern.MaterialApp(
          theme: modern.ThemeData(
            textTheme: const modern.TextTheme(
              titleLarge: TextStyle(fontSize: 77),
            ),
          ),
          home:
              // ignore: deprecated_member_use
              legacy_cupertino.CupertinoTheme(
                // ignore: deprecated_member_use
                data: const legacy_cupertino.CupertinoThemeData(
                  brightness: Brightness.dark,
                ),
                child: Builder(
                  builder: (context) {
                    source = detectMaterialThemeSource(context);
                    titleLargeSize = resolveTextThemeStyle(
                      context,
                      TextThemeSlot.titleLarge,
                    )?.fontSize;
                    return const SizedBox();
                  },
                ),
              ),
        ),
      );

      // The legacy `Theme.of` only consults an ambient CupertinoTheme as a
      // *fallback*, after finding no Material theme above -- it never lets a
      // nested CupertinoTheme outrank a real ThemeData. The resolver must
      // reproduce that precedence rather than treating the CupertinoTheme
      // sighting as a nearest-wins stop.
      expect(source, MaterialThemeSource.materialUi);
      expect(titleLargeSize, 77);
    },
  );

  testWidgets('a cupertino_ui CupertinoApp resolves through material_ui', (
    tester,
  ) async {
    MaterialThemeSource? source;
    TextStyle? resolvedStyle;
    TextStyle? modernStyle;

    await tester.pumpWidget(
      modern_cupertino.CupertinoApp(
        theme: const modern_cupertino.CupertinoThemeData(
          brightness: Brightness.dark,
        ),
        home: Builder(
          builder: (context) {
            source = detectMaterialThemeSource(context);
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

    // A bare cupertino_ui app has no material_ui Theme, so detection reports
    // `none` rather than `materialUi`. That is correct: `none` still routes
    // through `modern.Theme.of`, and that call derives a Material theme from
    // the ambient cupertino_ui Cupertino theme, so no dedicated branch is
    // needed for this case.
    expect(source, MaterialThemeSource.none);
    expect(resolvedStyle, modernStyle);
    // The assertion that earns this test: prove the modern path actually
    // picked up the Cupertino-derived theme rather than quietly dropping to
    // bare fallback typography -- the failure mode C2 was on the legacy side.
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

  testWidgets(
    'a theme data change rebuilds dependents through the legacy library',
    (tester) async {
      await tester.pumpWidget(_legacyThemedApp(10));
      expect(find.text('10.0'), findsOneWidget);

      await tester.pumpWidget(_legacyThemedApp(40));
      await tester.pumpAndSettle();
      expect(find.text('40.0'), findsOneWidget);
    },
  );

  test(
    'legacy and modern fallback TextThemes agree on size, weight and color',
    () {
      // ignore: deprecated_member_use
      final legacyTheme = legacy.ThemeData.fallback().textTheme;
      final modernTheme = modern.ThemeData.fallback().textTheme;

      final pairs = <String, (TextStyle?, TextStyle?)>{
        'headlineLarge': (legacyTheme.headlineLarge, modernTheme.headlineLarge),
        'headlineMedium': (
          legacyTheme.headlineMedium,
          modernTheme.headlineMedium,
        ),
        'headlineSmall': (legacyTheme.headlineSmall, modernTheme.headlineSmall),
        'titleLarge': (legacyTheme.titleLarge, modernTheme.titleLarge),
        'titleMedium': (legacyTheme.titleMedium, modernTheme.titleMedium),
        'titleSmall': (legacyTheme.titleSmall, modernTheme.titleSmall),
        'bodyLarge': (legacyTheme.bodyLarge, modernTheme.bodyLarge),
        'bodyMedium': (legacyTheme.bodyMedium, modernTheme.bodyMedium),
        'bodySmall': (legacyTheme.bodySmall, modernTheme.bodySmall),
        'labelLarge': (legacyTheme.labelLarge, modernTheme.labelLarge),
        'labelMedium': (legacyTheme.labelMedium, modernTheme.labelMedium),
        'labelSmall': (legacyTheme.labelSmall, modernTheme.labelSmall),
      };

      for (final MapEntry(key: slotName, value: (legacyStyle, modernStyle))
          in pairs.entries) {
        expect(
          modernStyle?.fontSize,
          legacyStyle?.fontSize,
          reason: '$slotName fontSize mismatch',
        );
        expect(
          modernStyle?.fontWeight,
          legacyStyle?.fontWeight,
          reason: '$slotName fontWeight mismatch',
        );
        expect(
          modernStyle?.color,
          legacyStyle?.color,
          reason: '$slotName color mismatch',
        );
      }
    },
  );
}
