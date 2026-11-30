import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

Widget _at(double width, WidgetBuilder builder) => MediaQuery(
  data: MediaQueryData(size: Size(width, 900)),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ResponsiveScope(child: Builder(builder: builder)),
  ),
);

void main() {
  testWidgets('value cascades down to the nearest supplied class', (
    tester,
  ) async {
    final seen = <WindowSize, String>{};

    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        _at(w, (context) {
          seen[context.windowSize] = Responsive.value<String>(
            context,
            compact: 'c',
            expanded: 'e',
          );
          return const SizedBox();
        }),
      );
    }

    expect(seen, <WindowSize, String>{
      WindowSize.compact: 'c',
      WindowSize.medium: 'c', // no medium -> falls back to compact
      WindowSize.expanded: 'e',
      WindowSize.large: 'e', // no large -> falls back to expanded
      WindowSize.extraLarge: 'e',
    });
  });

  testWidgets('value distinguishes all five classes', (tester) async {
    final seen = <WindowSize, int>{};

    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        _at(w, (context) {
          seen[context.windowSize] = Responsive.value<int>(
            context,
            compact: 0,
            medium: 1,
            expanded: 2,
            large: 3,
            extraLarge: 4,
          );
          return const SizedBox();
        }),
      );
    }

    // The old three-bucket API could not tell medium from expanded, nor
    // large from extraLarge. These four assertions are the ones it failed.
    expect(seen[WindowSize.medium], 1);
    expect(seen[WindowSize.expanded], 2);
    expect(seen[WindowSize.large], 3);
    expect(seen[WindowSize.extraLarge], 4);
  });

  testWidgets('widget builds only the selected branch', (tester) async {
    var compactBuilds = 0;
    var expandedBuilds = 0;

    await tester.pumpWidget(
      _at(
        400,
        (context) => Responsive.widget(
          context,
          compact: () {
            compactBuilds++;
            return const SizedBox(key: Key('c'));
          },
          expanded: () {
            expandedBuilds++;
            return const SizedBox(key: Key('e'));
          },
        ),
      ),
    );

    expect(find.byKey(const Key('c')), findsOneWidget);
    expect(compactBuilds, 1);
    expect(
      expandedBuilds,
      0,
      reason: 'the unselected branch must never be constructed',
    );
  });

  testWidgets('widget cascades like value', (tester) async {
    await tester.pumpWidget(
      _at(
        1800,
        (context) => Responsive.widget(
          context,
          compact: () => const SizedBox(key: Key('c')),
          expanded: () => const SizedBox(key: Key('e')),
        ),
      ),
    );

    expect(
      find.byKey(const Key('e')),
      findsOneWidget,
      reason: 'extraLarge with no entry falls back to expanded',
    );
  });

  testWidgets('bucket selects per class and runs exactly one thunk', (
    tester,
  ) async {
    final seen = <WindowSize, String>{};

    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      final built = <String>[];
      await tester.pumpWidget(
        _at(w, (context) {
          seen[context.windowSize] = Responsive.bucket<String>(
            context,
            compact: () {
              built.add('c');
              return 'c';
            },
            medium: () {
              built.add('m');
              return 'm';
            },
            expanded: () {
              built.add('e');
              return 'e';
            },
            large: () {
              built.add('l');
              return 'l';
            },
            extraLarge: () {
              built.add('x');
              return 'x';
            },
          );
          return const SizedBox();
        }),
      );
      expect(built, hasLength(1), reason: 'exactly one thunk may run');
    }

    expect(seen, <WindowSize, String>{
      WindowSize.compact: 'c',
      WindowSize.medium: 'm',
      WindowSize.expanded: 'e',
      WindowSize.large: 'l',
      WindowSize.extraLarge: 'x',
    });
  });

  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(await noDependencyRebuildCount(tester), 0);
  });

  testWidgets('reading a responsive value keeps the class-only dependency', (
    tester,
  ) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          Responsive.value<double>(context, compact: 8, expanded: 24);
          onBuild();
          return const SizedBox();
        },
      ),
      start: 700,
    );

    expect(
      rebuilds,
      0,
      reason: 'the facade must not widen the dependency to the raw width',
    );
  });

  testWidgets('all three resolve against a ConstraintScope slot', (
    tester,
  ) async {
    late String fromValue;
    late Key fromWidget;
    late String fromBucket;

    await tester.pumpWidget(
      MediaQuery(
        // A wide window containing a narrow slot.
        data: const MediaQueryData(size: Size(1800, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            // Align loosens the constraint: without it the SizedBox cannot
            // narrow, because pumpWidget lays the tree out under RenderView
            // with tight constraints at the 800x600 test surface.
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 320,
                child: ConstraintScope(
                  builder: (context) {
                    fromValue = Responsive.value<String>(
                      context,
                      compact: 'c',
                      extraLarge: 'x',
                    );
                    fromWidget = (Responsive.widget(
                      context,
                      compact: () => const SizedBox(key: Key('c')),
                      extraLarge: () => const SizedBox(key: Key('x')),
                    ) as SizedBox).key!;
                    fromBucket = Responsive.bucket<String>(
                      context,
                      compact: () => 'c',
                      medium: () => 'm',
                      expanded: () => 'e',
                      large: () => 'l',
                      extraLarge: () => 'x',
                    );
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // The window is extraLarge; the slot is compact. All three must follow
    // the slot, because ConstraintScope publishes the same inherited model
    // and InheritedModel resolves to the nearest one.
    expect(fromValue, 'c');
    expect(fromWidget, const Key('c'));
    expect(fromBucket, 'c');
  });
}
