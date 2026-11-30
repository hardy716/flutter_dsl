import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

void main() {
  testWidgets('context.windowSize and context.windowWidth read the scope', (
    tester,
  ) async {
    late WindowSize size;
    late double width;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1000, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: Builder(
              builder: (context) {
                size = context.windowSize;
                width = context.windowWidth;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );

    expect(size, WindowSize.expanded);
    expect(width, 1000);
  });

  testWidgets('both work with no scope at all', (tester) async {
    late WindowSize size;
    late double width;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1400, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(
            builder: (context) {
              size = context.windowSize;
              width = context.windowWidth;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(
      size,
      WindowSize.large,
      reason: 'the DSL must work before anyone adds a ResponsiveScope',
    );
    expect(width, 1400);
  });

  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(
      await noDependencyRebuildCount(tester),
      0,
      reason: 'if this is not 0, the counts below measure reconciliation',
    );
  });

  testWidgets('context.windowSize keeps the class-only dependency', (
    tester,
  ) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      start: 700,
    );

    expect(
      rebuilds,
      0,
      reason: 'the getter must not widen the dependency to the raw width',
    );
  });

  testWidgets('context.windowWidth does depend on the width', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowWidth;
          onBuild();
          return const SizedBox();
        },
      ),
      start: 700,
    );

    expect(
      rebuilds,
      20,
      reason: 'asking for the width must still mean what it says',
    );
  });

  testWidgets('switching on context.windowSize covers all five classes', (
    tester,
  ) async {
    final seen = <WindowSize, String>{};

    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(w, 900)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: Builder(
                builder: (context) {
                  // Dart's exhaustiveness check refuses to compile this
                  // switch until every class is covered.
                  seen[context.windowSize] = switch (context.windowSize) {
                    WindowSize.compact => 'c',
                    WindowSize.medium => 'm',
                    WindowSize.expanded => 'e',
                    WindowSize.large => 'l',
                    WindowSize.extraLarge => 'x',
                  };
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
    }

    expect(seen, <WindowSize, String>{
      WindowSize.compact: 'c',
      WindowSize.medium: 'm',
      WindowSize.expanded: 'e',
      WindowSize.large: 'l',
      WindowSize.extraLarge: 'x',
    });
  });
}
